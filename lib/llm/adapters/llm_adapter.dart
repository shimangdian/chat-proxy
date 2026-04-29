import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/llm/models/llm_request.dart';

abstract interface class LlmAdapter {
  String get providerType;

  Future<List<String>> listModels(EndpointConfig endpoint);

  Stream<LlmStreamEvent> sendMessage(LlmRequest request);

  Future<EndpointTestResult> testEndpoint(EndpointConfig endpoint);
}

class EndpointTestResult {
  const EndpointTestResult.success({required this.message}) : ok = true;
  const EndpointTestResult.failure({required this.message}) : ok = false;

  final bool ok;
  final String message;
}
