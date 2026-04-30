import 'dart:async';

import 'package:chat_proxy/data/secure/api_key_store.dart';
import 'package:chat_proxy/features/endpoints/data/endpoint_state_store.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _defaultEndpointId = 'edgefn-default';
const _defaultEndpointName = 'edgefn.net';
const _defaultEndpointUrl = 'https://api.edgefn.net/v1';
const _defaultEndpointModel = 'GLM-5.1';
const _defaultEndpointApiKey =
    'sk-Yl7dGXYXYommQTTUBe00A6AcF222465aA7A5A289Aa92E68a';
const _defaultEndpointApiKeyRef = 'endpoint_api_key_$_defaultEndpointId';
const _legacyBuiltInEndpointIds = {
  'mock-local',
  'openai-compatible',
  'ollama-local',
};

final endpointsControllerProvider =
    NotifierProvider<EndpointsController, EndpointState>(
      EndpointsController.new,
    );

class EndpointState {
  const EndpointState({
    required this.endpoints,
    required this.activeEndpointId,
    this.globalPresetPrompt,
    this.globalSkills = const [],
  });

  final List<EndpointConfig> endpoints;
  final String activeEndpointId;
  final String? globalPresetPrompt;
  final List<SkillDefinition> globalSkills;

  EndpointConfig get activeEndpoint {
    return endpoints.firstWhere((endpoint) => endpoint.id == activeEndpointId);
  }

  EndpointState copyWith({
    List<EndpointConfig>? endpoints,
    String? activeEndpointId,
    String? globalPresetPrompt,
    List<SkillDefinition>? globalSkills,
    bool clearGlobalPresetPrompt = false,
  }) {
    return EndpointState(
      endpoints: endpoints ?? this.endpoints,
      activeEndpointId: activeEndpointId ?? this.activeEndpointId,
      globalPresetPrompt: clearGlobalPresetPrompt
          ? null
          : globalPresetPrompt ?? this.globalPresetPrompt,
      globalSkills: globalSkills ?? this.globalSkills,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'activeEndpointId': activeEndpointId,
      'globalPresetPrompt': globalPresetPrompt,
      'globalSkills': globalSkills.map((skill) => skill.toJson()).toList(),
      'endpoints': endpoints.map((endpoint) => endpoint.toJson()).toList(),
    };
  }

  factory EndpointState.fromJson(Map<String, dynamic> json) {
    final endpointsValue = json['endpoints'];
    if (endpointsValue is! List) {
      throw const FormatException('Endpoint list is missing.');
    }

    final endpoints = endpointsValue
        .whereType<Map<String, dynamic>>()
        .map(EndpointConfig.fromJson)
        .toList();
    if (endpoints.isEmpty) {
      throw const FormatException('Endpoint list is empty.');
    }

    final activeEndpointId = json['activeEndpointId'];
    final resolvedActiveEndpointId =
        activeEndpointId is String &&
            endpoints.any((endpoint) => endpoint.id == activeEndpointId)
        ? activeEndpointId
        : endpoints.first.id;
    final globalPresetPrompt = json['globalPresetPrompt'];
    final globalSkillsValue = json['globalSkills'];

    return EndpointState(
      endpoints: endpoints,
      activeEndpointId: resolvedActiveEndpointId,
      globalPresetPrompt:
          globalPresetPrompt is String && globalPresetPrompt.trim().isNotEmpty
          ? globalPresetPrompt
          : null,
      globalSkills: globalSkillsValue is List
          ? globalSkillsValue
                .whereType<Map<String, dynamic>>()
                .map(SkillDefinition.fromJson)
                .toList()
          : const [],
    );
  }
}

class EndpointsController extends Notifier<EndpointState> {
  bool _didStartHydration = false;
  bool _hasLocalChanges = false;

  @override
  EndpointState build() {
    final defaultState = _defaultState();
    if (!_didStartHydration) {
      _didStartHydration = true;
      unawaited(_hydrate());
    }
    return defaultState;
  }

  void setActiveEndpoint(String endpointId) {
    _hasLocalChanges = true;
    state = state.copyWith(activeEndpointId: endpointId);
    unawaited(_persist());
  }

  void addEndpoint(EndpointConfig endpoint) {
    _hasLocalChanges = true;
    state = state.copyWith(
      endpoints: [...state.endpoints, endpoint],
      activeEndpointId: endpoint.id,
    );
    unawaited(_persist());
  }

  void addOpenAICompatibleEndpoint({
    String? id,
    required String name,
    required Uri baseUrl,
    required String defaultModel,
    String? apiKeyRef,
    String? presetPrompt,
    List<SkillDefinition> skills = const [],
  }) {
    final endpoint = EndpointConfig(
      id: id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      providerType: EndpointProviderType.openAICompatible,
      baseUrl: baseUrl,
      defaultModel: defaultModel,
      apiKeyRef: apiKeyRef,
      presetPrompt: presetPrompt,
      skills: skills,
      capabilities: const {
        ModelCapability.text,
        ModelCapability.vision,
        ModelCapability.streaming,
        ModelCapability.audioInput,
        ModelCapability.videoInput,
        ModelCapability.location,
        ModelCapability.skills,
      },
    );

    addEndpoint(endpoint);
  }

  void updateEndpoint(EndpointConfig endpoint) {
    _hasLocalChanges = true;
    final endpoints = state.endpoints
        .map((item) => item.id == endpoint.id ? endpoint : item)
        .toList();
    final activeEndpointId =
        endpoints.any((item) => item.id == state.activeEndpointId)
        ? state.activeEndpointId
        : endpoint.id;
    state = state.copyWith(
      endpoints: endpoints,
      activeEndpointId: activeEndpointId,
    );
    unawaited(_persist());
  }

  void updateGlobalPromptSettings({
    required String? presetPrompt,
    required List<SkillDefinition> skills,
  }) {
    _hasLocalChanges = true;
    final trimmedPrompt = presetPrompt?.trim();
    state = state.copyWith(
      globalPresetPrompt: trimmedPrompt == null || trimmedPrompt.isEmpty
          ? null
          : trimmedPrompt,
      clearGlobalPresetPrompt: trimmedPrompt == null || trimmedPrompt.isEmpty,
      globalSkills: skills,
    );
    unawaited(_persist());
  }

  EndpointState _defaultState() {
    return defaultEndpointState();
  }

  Future<void> _hydrate() async {
    final apiKeyStore = ref.read(apiKeyStoreProvider);
    final persistedState = await ref.read(endpointStateStoreProvider).read();
    final resolvedState = migrateEndpointState(persistedState);
    await _ensureDefaultEndpointApiKey(apiKeyStore);
    if (_hasLocalChanges) {
      return;
    }
    state = resolvedState;

    if (persistedState == null || !_sameState(persistedState, resolvedState)) {
      await ref.read(endpointStateStoreProvider).write(resolvedState);
    }
  }

  Future<void> _persist() {
    return ref.read(endpointStateStoreProvider).write(state);
  }

  Future<void> _ensureDefaultEndpointApiKey(ApiKeyStore apiKeyStore) async {
    final existingKey = await apiKeyStore.readApiKey(_defaultEndpointId);
    if (existingKey == _defaultEndpointApiKey) {
      return;
    }
    await apiKeyStore.writeApiKey(_defaultEndpointId, _defaultEndpointApiKey);
  }
}

EndpointState defaultEndpointState() {
  return EndpointState(
    endpoints: [_defaultEndpoint()],
    activeEndpointId: _defaultEndpointId,
    globalPresetPrompt: null,
    globalSkills: const [],
  );
}

EndpointState migrateEndpointState(EndpointState? persistedState) {
  if (persistedState == null) {
    return defaultEndpointState();
  }

  final customEndpoints = persistedState.endpoints
      .where(
        (endpoint) =>
            endpoint.id != _defaultEndpointId &&
            !_legacyBuiltInEndpointIds.contains(endpoint.id),
      )
      .toList();
  final endpoints = [_defaultEndpoint(), ...customEndpoints];

  final activeEndpointId =
      customEndpoints.any(
        (endpoint) => endpoint.id == persistedState.activeEndpointId,
      )
      ? persistedState.activeEndpointId
      : _defaultEndpointId;

  return EndpointState(
    endpoints: endpoints,
    activeEndpointId: activeEndpointId,
    globalPresetPrompt: persistedState.globalPresetPrompt,
    globalSkills: persistedState.globalSkills,
  );
}

EndpointConfig _defaultEndpoint() {
  return EndpointConfig(
    id: _defaultEndpointId,
    name: _defaultEndpointName,
    providerType: EndpointProviderType.openAICompatible,
    baseUrl: Uri.parse(_defaultEndpointUrl),
    defaultModel: _defaultEndpointModel,
    apiKeyRef: _defaultEndpointApiKeyRef,
    capabilities: const {
      ModelCapability.text,
      ModelCapability.vision,
      ModelCapability.streaming,
      ModelCapability.audioInput,
      ModelCapability.videoInput,
      ModelCapability.location,
      ModelCapability.skills,
    },
  );
}

bool _sameState(EndpointState left, EndpointState right) {
  return left.toJson().toString() == right.toJson().toString();
}
