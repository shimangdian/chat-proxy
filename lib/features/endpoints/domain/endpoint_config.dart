enum EndpointProviderType {
  openAICompatible,
  anthropic,
  gemini,
  ollama,
  customProxy,
}

class SkillDefinition {
  const SkillDefinition({
    required this.id,
    required this.name,
    required this.prompt,
    this.description,
    this.enabled = true,
  });

  final String id;
  final String name;
  final String prompt;
  final String? description;
  final bool enabled;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'prompt': prompt,
      'description': description,
      'enabled': enabled,
    };
  }

  factory SkillDefinition.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final prompt = json['prompt'];
    final description = json['description'];
    final enabled = json['enabled'];

    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Skill id is missing.');
    }
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Skill name is missing.');
    }
    if (prompt is! String || prompt.trim().isEmpty) {
      throw const FormatException('Skill prompt is missing.');
    }

    return SkillDefinition(
      id: id,
      name: name,
      prompt: prompt,
      description: description is String ? description : null,
      enabled: enabled is bool ? enabled : true,
    );
  }
}

class EndpointConfig {
  const EndpointConfig({
    required this.id,
    required this.name,
    required this.providerType,
    required this.baseUrl,
    required this.defaultModel,
    required this.capabilities,
    this.enabled = true,
    this.apiKeyRef,
    this.presetPrompt,
    this.skills = const [],
  });

  final String id;
  final String name;
  final EndpointProviderType providerType;
  final Uri baseUrl;
  final String defaultModel;
  final Set<ModelCapability> capabilities;
  final bool enabled;
  final String? apiKeyRef;
  final String? presetPrompt;
  final List<SkillDefinition> skills;

  String get providerLabel {
    return switch (providerType) {
      EndpointProviderType.openAICompatible => 'OpenAI Compatible',
      EndpointProviderType.anthropic => 'Anthropic',
      EndpointProviderType.gemini => 'Gemini',
      EndpointProviderType.ollama => 'Ollama',
      EndpointProviderType.customProxy => 'Custom Proxy',
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'providerType': providerType.name,
      'baseUrl': baseUrl.toString(),
      'defaultModel': defaultModel,
      'capabilities': capabilities.map((item) => item.name).toList(),
      'enabled': enabled,
      'apiKeyRef': apiKeyRef,
      'presetPrompt': presetPrompt,
      'skills': skills.map((item) => item.toJson()).toList(),
    };
  }

  factory EndpointConfig.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final providerTypeName = json['providerType'];
    final baseUrlValue = json['baseUrl'];
    final defaultModel = json['defaultModel'];
    final capabilitiesValue = json['capabilities'];
    final enabled = json['enabled'];
    final apiKeyRef = json['apiKeyRef'];
    final presetPrompt = json['presetPrompt'];
    final skillsValue = json['skills'];

    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Endpoint id is missing.');
    }
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Endpoint name is missing.');
    }
    if (providerTypeName is! String) {
      throw const FormatException('Endpoint providerType is missing.');
    }
    final providerType = EndpointProviderType.values.byName(providerTypeName);
    if (baseUrlValue is! String || baseUrlValue.trim().isEmpty) {
      throw const FormatException('Endpoint baseUrl is missing.');
    }
    final baseUrl = Uri.tryParse(baseUrlValue);
    if (baseUrl == null || !baseUrl.hasScheme) {
      throw const FormatException('Endpoint baseUrl is invalid.');
    }
    if (defaultModel is! String || defaultModel.trim().isEmpty) {
      throw const FormatException('Endpoint defaultModel is missing.');
    }
    if (capabilitiesValue is! List) {
      throw const FormatException('Endpoint capabilities are missing.');
    }

    return EndpointConfig(
      id: id,
      name: name,
      providerType: providerType,
      baseUrl: baseUrl,
      defaultModel: defaultModel,
      capabilities: capabilitiesValue
          .whereType<String>()
          .map(ModelCapability.values.byName)
          .toSet(),
      enabled: enabled is bool ? enabled : true,
      apiKeyRef: apiKeyRef is String ? apiKeyRef : null,
      presetPrompt: presetPrompt is String && presetPrompt.trim().isNotEmpty
          ? presetPrompt
          : null,
      skills: skillsValue is List
          ? skillsValue
                .whereType<Map<String, dynamic>>()
                .map(SkillDefinition.fromJson)
                .toList()
          : const [],
    );
  }

  EndpointConfig copyWith({
    String? name,
    EndpointProviderType? providerType,
    Uri? baseUrl,
    String? defaultModel,
    Set<ModelCapability>? capabilities,
    bool? enabled,
    String? apiKeyRef,
    String? presetPrompt,
    List<SkillDefinition>? skills,
  }) {
    return EndpointConfig(
      id: id,
      name: name ?? this.name,
      providerType: providerType ?? this.providerType,
      baseUrl: baseUrl ?? this.baseUrl,
      defaultModel: defaultModel ?? this.defaultModel,
      capabilities: capabilities ?? this.capabilities,
      enabled: enabled ?? this.enabled,
      apiKeyRef: apiKeyRef ?? this.apiKeyRef,
      presetPrompt: presetPrompt ?? this.presetPrompt,
      skills: skills ?? this.skills,
    );
  }
}

enum ModelCapability {
  text,
  vision,
  imageOutput,
  streaming,
  tools,
  local,
  audioInput,
  videoInput,
  location,
  skills,
}

extension ModelCapabilityLabel on ModelCapability {
  String get label {
    return switch (this) {
      ModelCapability.text => 'text',
      ModelCapability.vision => 'vision',
      ModelCapability.imageOutput => 'image',
      ModelCapability.streaming => 'stream',
      ModelCapability.tools => 'tools',
      ModelCapability.local => 'local',
      ModelCapability.audioInput => 'audio',
      ModelCapability.videoInput => 'video',
      ModelCapability.location => 'location',
      ModelCapability.skills => 'skills',
    };
  }
}
