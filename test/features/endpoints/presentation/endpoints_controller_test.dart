import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/features/endpoints/presentation/endpoints_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('default endpoint state contains only edgefn endpoint', () {
    final state = defaultEndpointState();

    expect(state.endpoints, hasLength(1));
    expect(state.activeEndpointId, 'edgefn-default');
    expect(state.activeEndpoint.name, 'edgefn.net');
    expect(state.activeEndpoint.defaultModel, 'GLM-5.1');
    expect(
      state.activeEndpoint.baseUrl.toString(),
      'https://api.edgefn.net/v1',
    );
  });

  test('migration removes legacy built-ins and preserves custom endpoints', () {
    final persistedState = EndpointState(
      endpoints: [
        EndpointConfig(
          id: 'mock-local',
          name: '本地模拟端点',
          providerType: EndpointProviderType.customProxy,
          baseUrl: Uri.parse('local://mock'),
          defaultModel: 'mock-chat',
          capabilities: const {ModelCapability.text},
        ),
        EndpointConfig(
          id: 'custom-apibox',
          name: 'apibox.cc',
          providerType: EndpointProviderType.openAICompatible,
          baseUrl: Uri.parse('https://api.apibox.cc/v1'),
          defaultModel: 'gpt-4.1-mini',
          capabilities: const {
            ModelCapability.text,
            ModelCapability.vision,
            ModelCapability.streaming,
          },
        ),
      ],
      activeEndpointId: 'custom-apibox',
    );

    final migrated = migrateEndpointState(persistedState);

    expect(migrated.endpoints, hasLength(2));
    expect(migrated.endpoints.first.id, 'edgefn-default');
    expect(migrated.endpoints.last.id, 'custom-apibox');
    expect(migrated.activeEndpointId, 'custom-apibox');
  });

  test('migration falls back to edgefn when active endpoint was legacy', () {
    final persistedState = EndpointState(
      endpoints: [
        EndpointConfig(
          id: 'ollama-local',
          name: '本地 Ollama',
          providerType: EndpointProviderType.ollama,
          baseUrl: Uri.parse('http://localhost:11434'),
          defaultModel: 'llava',
          capabilities: const {ModelCapability.local},
        ),
      ],
      activeEndpointId: 'ollama-local',
    );

    final migrated = migrateEndpointState(persistedState);

    expect(migrated.endpoints, hasLength(1));
    expect(migrated.activeEndpointId, 'edgefn-default');
    expect(migrated.activeEndpoint.id, 'edgefn-default');
  });
}
