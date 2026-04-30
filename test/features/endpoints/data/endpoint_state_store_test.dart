import 'dart:io';

import 'package:chat_proxy/features/endpoints/data/endpoint_state_store.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/features/endpoints/presentation/endpoints_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('writes and reads endpoint state from local storage', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'endpoint_state_store_test_',
    );
    addTearDown(() => tempDir.delete(recursive: true));
    final store = EndpointStateStore(
      getApplicationDocumentsDirectory: () async => tempDir,
    );

    final endpoint = EndpointConfig(
      id: 'imported-apibox',
      name: 'apibox.cc',
      providerType: EndpointProviderType.openAICompatible,
      baseUrl: Uri.parse('https://api.apibox.cc/v1'),
      defaultModel: 'gpt-4.1-mini',
      capabilities: {
        ModelCapability.text,
        ModelCapability.vision,
        ModelCapability.streaming,
      },
      apiKeyRef: 'endpoint_api_key_imported-apibox',
      presetPrompt: 'Always answer in Chinese.',
      skills: const [
        SkillDefinition(
          id: 'planner',
          name: 'Planner',
          description: '拆解复杂任务',
          prompt: '先列计划再回答。',
        ),
      ],
    );
    final state = EndpointState(
      endpoints: [endpoint],
      activeEndpointId: endpoint.id,
      globalPresetPrompt: 'Always be concise.',
      globalSkills: const [
        SkillDefinition(
          id: 'translator',
          name: 'Translator',
          prompt: '必要时先翻译上下文。',
        ),
      ],
    );

    await store.write(state);
    final restored = await store.read();

    expect(restored, isNotNull);
    expect(restored!.activeEndpointId, endpoint.id);
    expect(restored.endpoints.single.name, 'apibox.cc');
    expect(
      restored.endpoints.single.baseUrl.toString(),
      'https://api.apibox.cc/v1',
    );
    expect(restored.endpoints.single.apiKeyRef, endpoint.apiKeyRef);
    expect(restored.globalPresetPrompt, 'Always be concise.');
    expect(restored.globalSkills.single.id, 'translator');
    expect(restored.endpoints.single.presetPrompt, endpoint.presetPrompt);
    expect(restored.endpoints.single.skills.single.id, 'planner');
    expect(restored.endpoints.single.skills.single.prompt, '先列计划再回答。');
  });

  test('returns null when the stored file is invalid', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'endpoint_state_store_test_',
    );
    addTearDown(() => tempDir.delete(recursive: true));
    final file = File('${tempDir.path}/endpoint_state.json');
    await file.writeAsString('{not-json');

    final store = EndpointStateStore(
      getApplicationDocumentsDirectory: () async => tempDir,
    );

    final restored = await store.read();

    expect(restored, isNull);
  });
}
