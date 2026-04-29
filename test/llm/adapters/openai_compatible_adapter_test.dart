import 'package:chat_proxy/llm/adapters/openai_compatible_adapter.dart';
import 'package:chat_proxy/data/secure/api_key_store.dart';
import 'package:chat_proxy/features/logs/data/request_log_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses non-streaming completion response', () {
    final result = parseOpenAICompatibleCompletion({
      'choices': [
        {
          'message': {
            'content': 'final answer',
            'reasoning_content': 'internal reasoning',
          },
        },
      ],
    });

    expect(result.text, 'final answer');
    expect(result.reasoningText, 'internal reasoning');
  });

  test('includes refusal text when content is absent', () {
    final result = parseOpenAICompatibleCompletion({
      'choices': [
        {
          'message': {'refusal': 'cannot comply'},
        },
      ],
    });

    expect(result.text, 'cannot comply');
    expect(result.reasoningText, isEmpty);
  });

  test('formats 503 errors with server message', () {
    final adapter = OpenAICompatibleAdapter(
      apiKeyStore: ApiKeyStore(),
      requestLogStore: RequestLogStore(),
    );
    final error = DioException(
      requestOptions: RequestOptions(path: '/chat/completions'),
      response: Response(
        requestOptions: RequestOptions(path: '/chat/completions'),
        statusCode: 503,
        data: {'message': 'upstream overloaded'},
      ),
      type: DioExceptionType.badResponse,
    );

    expect(
      adapter.debugFriendlyError(error),
      '服务暂时不可用（503）：upstream overloaded',
    );
  });
}
