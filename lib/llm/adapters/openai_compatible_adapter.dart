import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:chat_proxy/data/secure/api_key_store.dart';
import 'package:chat_proxy/features/chat/domain/chat_message.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/features/logs/data/request_log_store.dart';
import 'package:chat_proxy/features/logs/domain/request_log_entry.dart';
import 'package:chat_proxy/llm/adapters/llm_adapter.dart';
import 'package:chat_proxy/llm/models/llm_request.dart';
import 'package:dio/dio.dart';

class OpenAICompatibleAdapter implements LlmAdapter {
  OpenAICompatibleAdapter({
    required ApiKeyStore apiKeyStore,
    required RequestLogStore requestLogStore,
    Dio? dio,
  }) : _apiKeyStore = apiKeyStore,
       _requestLogStore = requestLogStore,
       _dio = dio ?? Dio();

  final ApiKeyStore _apiKeyStore;
  final RequestLogStore _requestLogStore;
  final Dio _dio;

  @override
  String get providerType => 'openai_compatible';

  @override
  Future<List<String>> listModels(EndpointConfig endpoint) async {
    final apiKey = await _readApiKey(endpoint);
    final uri = _endpointUri(endpoint, '/models');
    final requestHeaders = _headers(apiKey, accept: 'application/json');
    final stopwatch = Stopwatch()..start();

    try {
      final response = await _dio.getUri<Map<String, dynamic>>(
        uri,
        options: Options(headers: requestHeaders),
      );
      await _logRequest(
        RequestLogDraft(
          createdAt: DateTime.now(),
          endpointName: endpoint.name,
          method: 'GET',
          url: uri.toString(),
          requestHeaders: _encodeJson(_sanitizeHeaders(requestHeaders)),
          requestBody: '',
          responseStatusCode: response.statusCode,
          responseHeaders: _encodeJson(response.headers.map),
          responseBody: _encodeJson(response.data),
          errorMessage: null,
          durationMs: stopwatch.elapsedMilliseconds,
          transport: 'models',
        ),
      );
      final data = response.data?['data'];
      if (data is! List) {
        return const [];
      }
      return data
          .map((item) => item is Map<String, dynamic> ? item['id'] : null)
          .whereType<String>()
          .toList();
    } on DioException catch (error) {
      await _logRequest(
        _errorDraft(
          endpoint: endpoint,
          method: 'GET',
          url: uri,
          requestHeaders: requestHeaders,
          requestBody: '',
          error: error,
          durationMs: stopwatch.elapsedMilliseconds,
          transport: 'models',
        ),
      );
      rethrow;
    }
  }

  @override
  Stream<LlmStreamEvent> sendMessage(LlmRequest request) async* {
    try {
      final apiKey = await _readApiKey(request.endpoint);
      final messages = await _messagesJson(
        request.messages,
        systemPrompt: request.systemPrompt,
      );
      final streamPayload = _completionPayload(
        request: request,
        messages: messages,
        stream: true,
      );

      try {
        yield* _streamCompletion(request.endpoint, apiKey, streamPayload);
        return;
      } on DioException catch (error) {
        if (!_shouldRetryWithoutStreaming(error)) {
          rethrow;
        }
      } on SocketException {
        // Some Android devices/providers abort SSE connections mid-flight.
      } on HttpException {
        // Retry once without SSE when the underlying HTTP stack closes the stream.
      }

      yield* _completeWithoutStreaming(
        request.endpoint,
        apiKey,
        _completionPayload(request: request, messages: messages, stream: false),
      );
    } on LlmException {
      rethrow;
    } on DioException catch (error) {
      throw LlmException(_friendlyError(error));
    } on SocketException {
      throw const LlmException('网络连接失败，请检查设备网络或 API 端点。');
    } on HttpException {
      throw const LlmException('连接被服务端中断，请稍后重试。');
    } on Object catch (error) {
      throw LlmException('请求失败：$error');
    }
  }

  @override
  Future<EndpointTestResult> testEndpoint(EndpointConfig endpoint) async {
    try {
      final models = await listModels(endpoint);
      if (models.isEmpty) {
        return const EndpointTestResult.success(message: '连接成功，但模型列表为空');
      }
      return EndpointTestResult.success(
        message: '连接成功，发现 ${models.length} 个模型',
      );
    } on Object catch (error) {
      return EndpointTestResult.failure(message: _friendlyError(error));
    }
  }

  Future<String> _readApiKey(EndpointConfig endpoint) async {
    final apiKey = await _apiKeyStore.readApiKey(endpoint.id);
    if (apiKey == null || apiKey.trim().isEmpty) {
      throw const LlmException('此端点还没有配置 API Key，请先到端点设置中保存密钥。');
    }
    return apiKey;
  }

  Uri _endpointUri(EndpointConfig endpoint, String path) {
    final base = endpoint.baseUrl.toString().replaceFirst(RegExp(r'/$'), '');
    return Uri.parse('$base$path');
  }

  Map<String, dynamic> _completionPayload({
    required LlmRequest request,
    required List<Map<String, dynamic>> messages,
    required bool stream,
  }) {
    return <String, dynamic>{
      'model': request.model,
      'stream': stream,
      'messages': messages,
      if (request.options.webSearchEnabled)
        'web_search_options': <String, dynamic>{},
      if (request.options.reasoningEffort.apiValue != null)
        'reasoning_effort': request.options.reasoningEffort.apiValue,
    };
  }

  Stream<LlmStreamEvent> _streamCompletion(
    EndpointConfig endpoint,
    String apiKey,
    Map<String, dynamic> payload,
  ) async* {
    final uri = _endpointUri(endpoint, '/chat/completions');
    final requestHeaders = _headers(apiKey);
    final stopwatch = Stopwatch()..start();
    final rawResponseBuffer = StringBuffer();
    Response<ResponseBody>? response;

    try {
      response = await _dio.postUri<ResponseBody>(
        uri,
        data: payload,
        options: Options(
          responseType: ResponseType.stream,
          headers: requestHeaders,
        ),
      );

      final lines = response.data!.stream
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      await for (final rawLine in lines) {
        rawResponseBuffer.writeln(rawLine);
        final line = rawLine.trim();
        if (line.isEmpty || !line.startsWith('data:')) {
          continue;
        }

        final eventPayload = line.substring(5).trim();
        if (eventPayload == '[DONE]') {
          await _logRequest(
            RequestLogDraft(
              createdAt: DateTime.now(),
              endpointName: endpoint.name,
              method: 'POST',
              url: uri.toString(),
              requestHeaders: _encodeJson(_sanitizeHeaders(requestHeaders)),
              requestBody: _encodeJson(payload),
              responseStatusCode: response.statusCode,
              responseHeaders: _encodeJson(response.headers.map),
              responseBody: rawResponseBuffer.toString(),
              errorMessage: null,
              durationMs: stopwatch.elapsedMilliseconds,
              transport: 'chat.completions.stream',
            ),
          );
          yield const LlmCompleted();
          return;
        }

        final event = jsonDecode(eventPayload);
        if (event is! Map<String, dynamic>) {
          continue;
        }

        yield* _eventsFromStreamChunk(event);
      }

      await _logRequest(
        RequestLogDraft(
          createdAt: DateTime.now(),
          endpointName: endpoint.name,
          method: 'POST',
          url: uri.toString(),
          requestHeaders: _encodeJson(_sanitizeHeaders(requestHeaders)),
          requestBody: _encodeJson(payload),
          responseStatusCode: response.statusCode,
          responseHeaders: _encodeJson(response.headers.map),
          responseBody: rawResponseBuffer.toString(),
          errorMessage: null,
          durationMs: stopwatch.elapsedMilliseconds,
          transport: 'chat.completions.stream',
        ),
      );
      yield const LlmCompleted();
    } on DioException catch (error) {
      await _logRequest(
        _errorDraft(
          endpoint: endpoint,
          method: 'POST',
          url: uri,
          requestHeaders: requestHeaders,
          requestBody: _encodeJson(payload),
          error: error,
          durationMs: stopwatch.elapsedMilliseconds,
          transport: 'chat.completions.stream',
          responseBody: rawResponseBuffer.length == 0
              ? null
              : rawResponseBuffer.toString(),
        ),
      );
      rethrow;
    } on Object catch (error) {
      await _logRequest(
        RequestLogDraft(
          createdAt: DateTime.now(),
          endpointName: endpoint.name,
          method: 'POST',
          url: uri.toString(),
          requestHeaders: _encodeJson(_sanitizeHeaders(requestHeaders)),
          requestBody: _encodeJson(payload),
          responseStatusCode: response?.statusCode,
          responseHeaders: response == null
              ? null
              : _encodeJson(response.headers.map),
          responseBody: rawResponseBuffer.length == 0
              ? null
              : rawResponseBuffer.toString(),
          errorMessage: error.toString(),
          durationMs: stopwatch.elapsedMilliseconds,
          transport: 'chat.completions.stream',
        ),
      );
      rethrow;
    }
  }

  Stream<LlmStreamEvent> _completeWithoutStreaming(
    EndpointConfig endpoint,
    String apiKey,
    Map<String, dynamic> payload,
  ) async* {
    final uri = _endpointUri(endpoint, '/chat/completions');
    final requestHeaders = _headers(apiKey, accept: 'application/json');
    final stopwatch = Stopwatch()..start();

    try {
      final response = await _dio.postUri<Map<String, dynamic>>(
        uri,
        data: payload,
        options: Options(
          responseType: ResponseType.json,
          headers: requestHeaders,
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const LlmException('服务端返回为空，请稍后重试。');
      }

      await _logRequest(
        RequestLogDraft(
          createdAt: DateTime.now(),
          endpointName: endpoint.name,
          method: 'POST',
          url: uri.toString(),
          requestHeaders: _encodeJson(_sanitizeHeaders(requestHeaders)),
          requestBody: _encodeJson(payload),
          responseStatusCode: response.statusCode,
          responseHeaders: _encodeJson(response.headers.map),
          responseBody: _encodeJson(data),
          errorMessage: null,
          durationMs: stopwatch.elapsedMilliseconds,
          transport: 'chat.completions.json',
        ),
      );

      final completion = parseOpenAICompatibleCompletion(data);
      if (completion.reasoningText.isNotEmpty) {
        yield LlmReasoningDelta(completion.reasoningText);
      }
      if (completion.text.isNotEmpty) {
        yield LlmTextDelta(completion.text);
      }
      yield const LlmCompleted();
    } on DioException catch (error) {
      await _logRequest(
        _errorDraft(
          endpoint: endpoint,
          method: 'POST',
          url: uri,
          requestHeaders: requestHeaders,
          requestBody: _encodeJson(payload),
          error: error,
          durationMs: stopwatch.elapsedMilliseconds,
          transport: 'chat.completions.json',
        ),
      );
      rethrow;
    }
  }

  Stream<LlmStreamEvent> _eventsFromStreamChunk(
    Map<String, dynamic> event,
  ) async* {
    final choices = event['choices'];
    if (choices is! List || choices.isEmpty) {
      return;
    }

    final firstChoice = choices.first;
    if (firstChoice is! Map<String, dynamic>) {
      return;
    }

    final delta = firstChoice['delta'];
    if (delta is! Map<String, dynamic>) {
      return;
    }

    final content = delta['content'];
    if (content is String && content.isNotEmpty) {
      yield LlmTextDelta(content);
    }

    final reasoningContent =
        delta['reasoning_content'] ?? delta['reasoning'] ?? delta['thinking'];
    if (reasoningContent is String && reasoningContent.isNotEmpty) {
      yield LlmReasoningDelta(reasoningContent);
    }

    final refusal = delta['refusal'];
    if (refusal is String && refusal.isNotEmpty) {
      yield LlmTextDelta(refusal);
    }
  }

  Map<String, String> _headers(
    String apiKey, {
    String accept = 'text/event-stream',
  }) {
    return {
      'Authorization': 'Bearer $apiKey',
      'Content-Type': 'application/json',
      'Accept': accept,
    };
  }

  Future<void> _logRequest(RequestLogDraft draft) {
    return _requestLogStore.insert(draft);
  }

  Future<List<Map<String, dynamic>>> _messagesJson(
    List<ChatMessage> messages, {
    String? systemPrompt,
  }) async {
    final result = <Map<String, dynamic>>[];
    final prompt = systemPrompt?.trim();
    if (prompt != null && prompt.isNotEmpty) {
      result.add({'role': 'system', 'content': prompt});
    }
    for (final message in messages) {
      if (message.id.startsWith('welcome')) {
        continue;
      }

      final role = switch (message.role) {
        ChatRole.user => 'user',
        ChatRole.assistant => 'assistant',
        ChatRole.system => 'system',
      };

      if (message.role == ChatRole.user) {
        result.add({
          'role': role,
          'content': await _userContentParts(
            message.parts,
            quotedMessage: message.quotedMessage,
          ),
        });
      } else {
        final text = _assistantVisibleText(message.parts).trim();
        if (text.isNotEmpty) {
          result.add({'role': role, 'content': text});
        }
      }
    }
    return result;
  }

  Future<List<Map<String, dynamic>>> _userContentParts(
    List<MessagePart> parts, {
    QuotedMessage? quotedMessage,
  }) async {
    final content = <Map<String, dynamic>>[];
    if (quotedMessage != null) {
      content.add({
        'type': 'text',
        'text': '引用消息（${quotedMessage.role.name}）：${quotedMessage.previewText}',
      });
    }
    for (final part in parts) {
      switch (part.type) {
        case MessagePartType.text:
        case MessagePartType.markdown:
        case MessagePartType.reasoning:
          final text = part.text?.trim();
          if (text != null && text.isNotEmpty) {
            content.add({'type': 'text', 'text': text});
          }
        case MessagePartType.imageFile:
          final uri = part.uri;
          if (uri != null) {
            final bytes = await File(uri.toFilePath()).readAsBytes();
            final mimeType = part.mimeType ?? _mimeTypeFromPath(uri.path);
            content.add({
              'type': 'image_url',
              'image_url': {
                'url': 'data:$mimeType;base64,${base64Encode(bytes)}',
              },
            });
          }
        case MessagePartType.imageUrl:
          final uri = part.uri;
          if (uri != null) {
            content.add({
              'type': 'image_url',
              'image_url': {'url': uri.toString()},
            });
          }
        case MessagePartType.imageBase64:
          final text = part.text;
          if (text != null && text.isNotEmpty) {
            content.add({
              'type': 'image_url',
              'image_url': {'url': text},
            });
          }
        case MessagePartType.videoFile:
          content.add({
            'type': 'text',
            'text':
                '用户附加了本地视频文件：${part.fileName ?? '未命名视频'}。当前客户端会保留该视频，但此请求仅发送说明文本。',
          });
        case MessagePartType.location:
          content.add({
            'type': 'text',
            'text': [
              '用户共享了位置信息。',
              if (part.text != null && part.text!.trim().isNotEmpty)
                '位置描述：${part.text!.trim()}',
              if (part.latitude != null && part.longitude != null)
                '坐标：${part.latitude}, ${part.longitude}',
            ].join('\n'),
          });
      }
    }
    return content;
  }

  String _assistantVisibleText(List<MessagePart> parts) {
    return parts
        .where(
          (part) =>
              part.type == MessagePartType.text ||
              part.type == MessagePartType.markdown,
        )
        .where((part) => part.text != null)
        .map((part) => part.text!)
        .join('\n\n');
  }

  String _mimeTypeFromPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) {
      return 'image/png';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }

  String _friendlyError(Object error) {
    if (error is LlmException) {
      return error.message;
    }
    if (error is DioException) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        return '鉴权失败，请检查 API Key 和端点权限。';
      }
      if (status == 404) {
        return '端点路径不可用，请确认 Base URL 是否包含 /v1。';
      }
      if (status == 429) {
        return '请求过于频繁或额度不足，请稍后重试。';
      }
      if (status == 500 || status == 502 || status == 503 || status == 504) {
        final serverMessage = _extractServerMessage(error.response?.data);
        final suffix = serverMessage == null ? '' : '：$serverMessage';
        return '服务暂时不可用（$status）$suffix';
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return '连接超时，请检查网络或 API 端点。';
      }
      final serverMessage = _extractServerMessage(error.response?.data);
      if (status != null && serverMessage != null) {
        return '请求失败（$status）：$serverMessage';
      }
      return '请求失败：${error.message ?? '未知网络错误'}';
    }
    return '请求失败：$error';
  }

  String debugFriendlyError(Object error) => _friendlyError(error);

  RequestLogDraft _errorDraft({
    required EndpointConfig endpoint,
    required String method,
    required Uri url,
    required Map<String, String> requestHeaders,
    required String requestBody,
    required DioException error,
    required int durationMs,
    required String transport,
    String? responseBody,
  }) {
    return RequestLogDraft(
      createdAt: DateTime.now(),
      endpointName: endpoint.name,
      method: method,
      url: url.toString(),
      requestHeaders: _encodeJson(_sanitizeHeaders(requestHeaders)),
      requestBody: requestBody,
      responseStatusCode: error.response?.statusCode,
      responseHeaders: error.response == null
          ? null
          : _encodeJson(error.response!.headers.map),
      responseBody: responseBody ?? _encodeJson(error.response?.data),
      errorMessage: _friendlyError(error),
      durationMs: durationMs,
      transport: transport,
    );
  }

  Map<String, String> _sanitizeHeaders(Map<String, String> headers) {
    return headers.map((key, value) {
      if (key.toLowerCase() == 'authorization' && value.startsWith('Bearer ')) {
        final token = value.substring('Bearer '.length);
        final visiblePrefix = token.length > 8 ? token.substring(0, 8) : token;
        return MapEntry(key, 'Bearer $visiblePrefix***');
      }
      return MapEntry(key, value);
    });
  }

  String _encodeJson(Object? value) {
    if (value == null) {
      return '';
    }
    if (value is String) {
      return value;
    }
    try {
      return const JsonEncoder.withIndent('  ').convert(value);
    } on Object {
      return value.toString();
    }
  }

  String? _extractServerMessage(Object? data) {
    if (data == null) {
      return null;
    }
    if (data is String) {
      final text = data.trim();
      return text.isEmpty ? null : text;
    }
    if (data is Map<String, dynamic>) {
      final directMessage = data['message'];
      if (directMessage is String && directMessage.trim().isNotEmpty) {
        return directMessage.trim();
      }
      final reason = data['reason'];
      if (reason is String && reason.trim().isNotEmpty) {
        return reason.trim();
      }
      final error = data['error'];
      if (error is String && error.trim().isNotEmpty) {
        return error.trim();
      }
      if (error is Map<String, dynamic>) {
        final nestedMessage = error['message'];
        if (nestedMessage is String && nestedMessage.trim().isNotEmpty) {
          return nestedMessage.trim();
        }
      }
    }
    return null;
  }

  bool _shouldRetryWithoutStreaming(DioException error) {
    if (error.response?.statusCode != null) {
      return false;
    }
    return error.type == DioExceptionType.unknown ||
        error.type == DioExceptionType.connectionError ||
        error.error is SocketException ||
        error.error is HttpException;
  }
}

OpenAICompatibleCompletion parseOpenAICompatibleCompletion(
  Map<String, dynamic> data,
) {
  final choices = data['choices'];
  if (choices is! List || choices.isEmpty) {
    return const OpenAICompatibleCompletion(text: '', reasoningText: '');
  }

  final firstChoice = choices.first;
  if (firstChoice is! Map<String, dynamic>) {
    return const OpenAICompatibleCompletion(text: '', reasoningText: '');
  }

  final message = firstChoice['message'];
  if (message is! Map<String, dynamic>) {
    return const OpenAICompatibleCompletion(text: '', reasoningText: '');
  }

  final content = message['content'];
  final refusal = message['refusal'];
  final reasoning =
      message['reasoning_content'] ??
      message['reasoning'] ??
      message['thinking'];

  return OpenAICompatibleCompletion(
    text: [
      if (content is String && content.isNotEmpty) content,
      if (refusal is String && refusal.isNotEmpty) refusal,
    ].join(),
    reasoningText: reasoning is String ? reasoning : '',
  );
}

class OpenAICompatibleCompletion {
  const OpenAICompatibleCompletion({
    required this.text,
    required this.reasoningText,
  });

  final String text;
  final String reasoningText;
}

class LlmException implements Exception {
  const LlmException(this.message);

  final String message;

  @override
  String toString() => message;
}
