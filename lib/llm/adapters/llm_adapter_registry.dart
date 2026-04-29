import 'package:chat_proxy/data/secure/api_key_store.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/features/logs/data/request_log_store.dart';
import 'package:chat_proxy/llm/adapters/llm_adapter.dart';
import 'package:chat_proxy/llm/adapters/mock_llm_adapter.dart';
import 'package:chat_proxy/llm/adapters/openai_compatible_adapter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final llmAdapterRegistryProvider = Provider<LlmAdapterRegistry>((ref) {
  return LlmAdapterRegistry(
    apiKeyStore: ref.watch(apiKeyStoreProvider),
    requestLogStore: ref.watch(requestLogStoreProvider),
  );
});

class LlmAdapterRegistry {
  LlmAdapterRegistry({
    required ApiKeyStore apiKeyStore,
    required RequestLogStore requestLogStore,
  }) : _openAICompatible = OpenAICompatibleAdapter(
         apiKeyStore: apiKeyStore,
         requestLogStore: requestLogStore,
       );

  final OpenAICompatibleAdapter _openAICompatible;
  final MockLlmAdapter _mock = const MockLlmAdapter();

  LlmAdapter adapterFor(EndpointProviderType providerType) {
    return switch (providerType) {
      EndpointProviderType.openAICompatible => _openAICompatible,
      EndpointProviderType.anthropic => _mock,
      EndpointProviderType.gemini => _mock,
      EndpointProviderType.ollama => _mock,
      EndpointProviderType.customProxy => _mock,
    };
  }
}
