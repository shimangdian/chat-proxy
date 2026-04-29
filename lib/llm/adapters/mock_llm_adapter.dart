import 'dart:async';

import 'package:chat_proxy/features/chat/domain/chat_message.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/llm/adapters/llm_adapter.dart';
import 'package:chat_proxy/llm/models/llm_request.dart';

class MockLlmAdapter implements LlmAdapter {
  const MockLlmAdapter();

  @override
  String get providerType => 'custom_proxy';

  @override
  Future<List<String>> listModels(EndpointConfig endpoint) async {
    return [endpoint.defaultModel];
  }

  @override
  Stream<LlmStreamEvent> sendMessage(LlmRequest request) async* {
    final latestUser = request.messages.lastWhere(
      (message) => message.role == ChatRole.user,
    );
    final prompt = latestUser.plainText.trim();
    final hasImage = latestUser.parts.any(
      (part) => part.type == MessagePartType.imageFile,
    );
    final promptPreview = prompt.isEmpty ? '图片消息' : prompt;
    if (request.options.reasoningEnabled && request.options.showReasoning) {
      yield const LlmReasoningDelta('识别用户输入与附件状态。\n');
      yield LlmReasoningDelta(
        request.options.webSearchEnabled ? '已开启联网搜索配置。\n' : '未开启联网搜索。\n',
      );
      yield LlmReasoningDelta(
        '按 ${request.options.reasoningEffort.label} 思考模式组织回答。\n',
      );
    }
    final response =
        '''
已使用 **${request.endpoint.name}** / `${request.model}` 收到你的消息：$promptPreview

${hasImage ? '> 这条消息包含图片附件。真实 OpenAI Compatible 端点会把它转换为 vision 请求。' : '> 当前是本地模拟回复；配置真实 OpenAI Compatible 端点后会走流式 API。'}

${request.options.webSearchEnabled ? '> 已请求联网搜索。真实端点需支持 web search / search plugin 参数才会生效。' : ''}

| 能力 | 当前状态 |
| --- | --- |
| Markdown | 已接入 |
| 图片输入 | 已接入预览 |
| API 端点 | 可配置真实发送 |
| 联网搜索 | ${request.options.webSearchEnabled ? '已开启' : '未开启'} |
| 深度思考 | ${request.options.reasoningEffort.label} |

下一步：在端点设置里填写 Base URL、模型和 API Key。
''';

    const chunkSize = 16;
    for (var index = 0; index < response.length; index += chunkSize) {
      final end = (index + chunkSize).clamp(0, response.length);
      yield LlmTextDelta(response.substring(index, end));
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    yield const LlmCompleted();
  }

  @override
  Future<EndpointTestResult> testEndpoint(EndpointConfig endpoint) async {
    return const EndpointTestResult.success(message: '模拟端点可用');
  }
}
