import 'dart:async';
import 'dart:convert';

import 'package:chat_proxy/core/services/voice_playback_service.dart';
import 'package:chat_proxy/data/secure/api_key_store.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/features/endpoints/domain/newapi_channel_import.dart';
import 'package:chat_proxy/features/endpoints/presentation/endpoints_controller.dart';
import 'package:chat_proxy/features/voice/domain/voice_settings.dart';
import 'package:chat_proxy/features/voice/presentation/voice_settings_controller.dart';
import 'package:chat_proxy/llm/adapters/llm_adapter_registry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EndpointFormDraft {
  const EndpointFormDraft({
    required this.name,
    required this.baseUrl,
    required this.apiKey,
    this.defaultModel = '',
  });

  final String name;
  final Uri baseUrl;
  final String apiKey;
  final String defaultModel;
}

class EndpointSettingsPage extends ConsumerWidget {
  const EndpointSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(endpointsControllerProvider);
    final enabledGlobalSkills = state.globalSkills
        .where((skill) => skill.enabled)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: SafeArea(
        child: ListView(
          key: const Key('endpoint_settings_list'),
          padding: _pagePadding(context),
          children: [
            _SettingsMenuTile(
              icon: Icons.hub_outlined,
              title: '端点与模型',
              subtitle:
                  '${state.endpoints.length} 个端点，当前使用 ${state.activeEndpoint.name}',
              onTap: () => context.pushNamed('endpointList'),
            ),
            const SizedBox(height: 8),
            _SettingsMenuTile(
              icon: Icons.auto_awesome_outlined,
              title: '全局提示词与 Skills',
              subtitle: state.globalPresetPrompt == null
                  ? '$enabledGlobalSkills 个全局 skill'
                  : '$enabledGlobalSkills 个全局 skill，已设置全局提示词',
              onTap: () => context.pushNamed('globalPromptSettings'),
            ),
            const SizedBox(height: 8),
            _SettingsMenuTile(
              icon: Icons.file_download_done_outlined,
              title: '导入 New API 连接',
              subtitle: '从连接 JSON 创建新的 OpenAI Compatible 端点',
              onTap: () => context.pushNamed('endpointImport'),
            ),
            const SizedBox(height: 8),
            _SettingsMenuTile(
              key: const Key('open_request_logs_button'),
              icon: Icons.receipt_long_outlined,
              title: '调试与诊断',
              subtitle: '查看本地请求日志、响应状态和错误信息',
              onTap: () => context.pushNamed('requestLogs'),
            ),
            const SizedBox(height: 8),
            _SettingsMenuTile(
              icon: Icons.record_voice_over_outlined,
              title: '语音插件',
              subtitle: '配置语音识别、朗读音色和自动朗读',
              onTap: () => context.pushNamed('voiceSettings'),
            ),
          ],
        ),
      ),
    );
  }
}

class GlobalPromptSettingsPage extends ConsumerStatefulWidget {
  const GlobalPromptSettingsPage({super.key});

  @override
  ConsumerState<GlobalPromptSettingsPage> createState() =>
      _GlobalPromptSettingsPageState();
}

class _GlobalPromptSettingsPageState
    extends ConsumerState<GlobalPromptSettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _presetPromptController = TextEditingController();
  final _skillsController = TextEditingController();
  String? _lastPresetPrompt;
  String? _lastSkillsJson;

  @override
  void dispose() {
    _presetPromptController.dispose();
    _skillsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(endpointsControllerProvider);
    _syncEditors(state);

    return Scaffold(
      appBar: AppBar(title: const Text('全局提示词与 Skills')),
      body: SafeArea(
        child: ListView(
          key: const Key('endpoint_settings_list'),
          padding: _pagePadding(context),
          children: [
            _SettingsSection(
              title: '全局行为',
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _presetPromptController,
                      minLines: 4,
                      maxLines: 8,
                      decoration: const InputDecoration(
                        labelText: '全局预埋提示词',
                        hintText: '会作为 system prompt 应用于所有端点。',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _skillsController,
                      minLines: 8,
                      maxLines: 14,
                      decoration: const InputDecoration(
                        labelText: '全局 Skills JSON',
                        hintText:
                            '[{"id":"planner","name":"Planner","description":"拆解复杂任务","prompt":"先列计划再回答","enabled":true}]',
                        helperText: '适用于所有端点；每项至少需要 id、name、prompt。',
                        alignLabelWithHint: true,
                      ),
                      validator: _validateSkillsJson,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('保存全局设置'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _syncEditors(EndpointState state) {
    final prompt = state.globalPresetPrompt ?? '';
    final skillsJson = _formatSkillsJson(state.globalSkills);
    if (_lastPresetPrompt == prompt && _lastSkillsJson == skillsJson) {
      return;
    }
    _lastPresetPrompt = prompt;
    _lastSkillsJson = skillsJson;
    _presetPromptController.text = prompt;
    _skillsController.text = skillsJson;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    ref
        .read(endpointsControllerProvider.notifier)
        .updateGlobalPromptSettings(
          presetPrompt: _presetPromptController.text,
          skills: _parseSkillsJson(_skillsController.text),
        );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('全局设置已保存')));
  }
}

class EndpointListPage extends ConsumerWidget {
  const EndpointListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(endpointsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('端点与模型'),
        actions: [
          IconButton(
            tooltip: '新增端点',
            onPressed: () => context.pushNamed('endpointNew'),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          key: const Key('endpoint_settings_list'),
          padding: _pagePadding(context),
          children: [
            for (final endpoint in state.endpoints) ...[
              _EndpointTile(
                endpoint: endpoint,
                selected: endpoint.id == state.activeEndpointId,
                onSelect: () {
                  ref
                      .read(endpointsControllerProvider.notifier)
                      .setActiveEndpoint(endpoint.id);
                },
                onEdit: () {
                  context.pushNamed(
                    'endpointEdit',
                    pathParameters: {'endpointId': endpoint.id},
                  );
                },
                onTest: () => _testEndpoint(context, ref, endpoint),
              ),
              if (endpoint != state.endpoints.last) const SizedBox(height: 8),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.pushNamed('endpointNew'),
              icon: const Icon(Icons.add),
              label: const Text('新增端点'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => context.pushNamed('endpointImport'),
              icon: const Icon(Icons.file_download_done_outlined),
              label: const Text('导入 New API 连接'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _testEndpoint(
    BuildContext context,
    WidgetRef ref,
    EndpointConfig endpoint,
  ) async {
    final adapter = ref
        .read(llmAdapterRegistryProvider)
        .adapterFor(endpoint.providerType);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text('正在测试 ${endpoint.name}...')));
    final result = await adapter.testEndpoint(endpoint);
    if (!context.mounted) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.ok
            ? Theme.of(context).colorScheme.tertiary
            : Theme.of(context).colorScheme.error,
      ),
    );
  }
}

class EndpointImportPage extends StatefulWidget {
  const EndpointImportPage({super.key});

  @override
  State<EndpointImportPage> createState() => _EndpointImportPageState();
}

class _EndpointImportPageState extends State<EndpointImportPage> {
  final _importController = TextEditingController();

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('导入 New API 连接')),
      body: SafeArea(
        child: ListView(
          key: const Key('endpoint_settings_list'),
          padding: _pagePadding(context),
          children: [
            _SettingsSection(
              title: '连接 JSON',
              child: Column(
                children: [
                  TextField(
                    key: const Key('endpoint_import_json'),
                    controller: _importController,
                    minLines: 8,
                    maxLines: 14,
                    decoration: const InputDecoration(
                      labelText: '连接 JSON',
                      hintText:
                          '{"_type":"newapi_channel_conn","key":"sk-...","url":"https://api.example.com"}',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('endpoint_import_parse_button'),
                      onPressed: _importConnection,
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('解析并继续编辑'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _importConnection() {
    final messenger = ScaffoldMessenger.of(context);
    final rawJson = _importController.text.trim();
    if (rawJson.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('请先粘贴要导入的连接 JSON。')));
      return;
    }

    late final NewApiChannelImport imported;
    try {
      imported = NewApiChannelImport.parse(rawJson);
    } on FormatException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
      return;
    } on Object catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('导入失败：$error')));
      return;
    }

    context.pushNamed(
      'endpointNew',
      extra: EndpointFormDraft(
        name: imported.endpointName,
        baseUrl: imported.endpointBaseUrl,
        apiKey: imported.apiKey,
      ),
    );
  }
}

class EndpointEditorPage extends ConsumerStatefulWidget {
  const EndpointEditorPage({super.key, this.endpointId, this.draft});

  final String? endpointId;
  final EndpointFormDraft? draft;

  @override
  ConsumerState<EndpointEditorPage> createState() => _EndpointEditorPageState();
}

class _EndpointEditorPageState extends ConsumerState<EndpointEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _baseUrlController = TextEditingController();
  final _modelController = TextEditingController();
  final _apiKeyController = TextEditingController();
  final _presetPromptController = TextEditingController();
  final _skillsController = TextEditingController();
  bool _obscureKey = true;
  bool _didLoadEndpoint = false;

  bool get _isEditing => widget.endpointId != null;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    if (draft != null) {
      _nameController.text = draft.name;
      _baseUrlController.text = draft.baseUrl.toString();
      _modelController.text = draft.defaultModel;
      _apiKeyController.text = draft.apiKey;
    }
    if (_isEditing) {
      unawaited(_loadEndpoint());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _baseUrlController.dispose();
    _modelController.dispose();
    _apiKeyController.dispose();
    _presetPromptController.dispose();
    _skillsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final endpoints = ref.watch(endpointsControllerProvider).endpoints;
    final endpoint = _editingEndpoint(endpoints);

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? '编辑端点' : '新增端点')),
      body: SafeArea(
        child: ListView(
          key: const Key('endpoint_settings_list'),
          padding: _pagePadding(context),
          children: [
            if (_isEditing && endpoint == null)
              const _SettingsSection(
                title: '端点不存在',
                child: Text('这个端点可能已经被删除。'),
              )
            else
              _SettingsSection(
                title: _isEditing ? endpoint!.name : 'OpenAI Compatible',
                trailing: _isEditing
                    ? IconButton.outlined(
                        tooltip: '连接测试',
                        onPressed: endpoint == null
                            ? null
                            : () => _testEndpoint(endpoint),
                        icon: const Icon(Icons.network_check),
                      )
                    : null,
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        key: const Key('endpoint_name_field'),
                        controller: _nameController,
                        decoration: const InputDecoration(labelText: '端点名称'),
                        validator: _required,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('endpoint_base_url_field'),
                        controller: _baseUrlController,
                        decoration: const InputDecoration(
                          labelText: 'Base URL',
                          hintText: 'https://api.example.com/v1',
                        ),
                        keyboardType: TextInputType.url,
                        validator: (value) {
                          final requiredError = _required(value);
                          if (requiredError != null) {
                            return requiredError;
                          }
                          final uri = Uri.tryParse(value!.trim());
                          if (uri == null || !uri.hasScheme) {
                            return '请输入有效 URL';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('endpoint_model_field'),
                        controller: _modelController,
                        decoration: const InputDecoration(labelText: '默认模型'),
                        validator: _required,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('endpoint_api_key_field'),
                        controller: _apiKeyController,
                        obscureText: _obscureKey,
                        decoration: InputDecoration(
                          labelText: 'API Key',
                          helperText: _isEditing
                              ? '留空则保留原 API Key；填写后会覆盖旧密钥。'
                              : 'API Key 会写入系统安全存储，不进入普通数据库。',
                          suffixIcon: IconButton(
                            tooltip: _obscureKey ? '显示 API Key' : '隐藏 API Key',
                            onPressed: () =>
                                setState(() => _obscureKey = !_obscureKey),
                            icon: Icon(
                              _obscureKey
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _presetPromptController,
                        minLines: 3,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          labelText: '端点预埋提示词',
                          hintText: '仅在使用这个端点时附加到每次请求前。',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _skillsController,
                        minLines: 6,
                        maxLines: 12,
                        decoration: const InputDecoration(
                          labelText: '端点 Skills JSON',
                          hintText:
                              '[{"id":"planner","name":"Planner","description":"拆解复杂任务","prompt":"先列计划再回答","enabled":true}]',
                          helperText: '仅在使用这个端点时生效；每项至少需要 id、name、prompt。',
                          alignLabelWithHint: true,
                        ),
                        validator: _validateSkillsJson,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _submit,
                          icon: Icon(
                            _isEditing ? Icons.save_outlined : Icons.add,
                          ),
                          label: Text(_isEditing ? '保存修改' : '保存端点'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '此项必填';
    }
    return null;
  }

  EndpointConfig? _editingEndpoint([List<EndpointConfig>? endpoints]) {
    final endpointId = widget.endpointId;
    if (endpointId == null) {
      return null;
    }
    final endpointList =
        endpoints ?? ref.read(endpointsControllerProvider).endpoints;
    for (final endpoint in endpointList) {
      if (endpoint.id == endpointId) {
        return endpoint;
      }
    }
    return null;
  }

  Future<void> _loadEndpoint() async {
    final endpoint = _editingEndpoint();
    if (endpoint == null || _didLoadEndpoint) {
      return;
    }
    _didLoadEndpoint = true;
    final apiKey = await ref.read(apiKeyStoreProvider).readApiKey(endpoint.id);
    if (!mounted) {
      return;
    }
    setState(() {
      _nameController.text = endpoint.name;
      _baseUrlController.text = endpoint.baseUrl.toString();
      _modelController.text = endpoint.defaultModel;
      _apiKeyController.text = apiKey ?? '';
      _presetPromptController.text = endpoint.presetPrompt ?? '';
      _skillsController.text = _formatSkillsJson(endpoint.skills);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final endpointId =
        widget.endpointId ?? DateTime.now().microsecondsSinceEpoch.toString();
    final existingEndpoint = _isEditing ? _editingEndpoint() : null;
    await _persistEndpoint(
      endpointId: endpointId,
      name: _nameController.text.trim(),
      baseUrl: Uri.parse(_baseUrlController.text.trim()),
      defaultModel: _modelController.text.trim(),
      apiKey: _apiKeyController.text.trim().isEmpty
          ? null
          : _apiKeyController.text.trim(),
      presetPrompt: _presetPromptController.text.trim(),
      skills: _parseSkillsJson(_skillsController.text),
      existingEndpoint: existingEndpoint,
    );
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(existingEndpoint == null ? '端点已保存' : '端点已更新')),
    );
    context.goNamed('endpointList');
  }

  Future<void> _persistEndpoint({
    required String endpointId,
    required String name,
    required Uri baseUrl,
    required String defaultModel,
    required String presetPrompt,
    required List<SkillDefinition> skills,
    String? apiKey,
    EndpointConfig? existingEndpoint,
  }) async {
    final apiKeyStore = ref.read(apiKeyStoreProvider);
    final trimmedApiKey = apiKey?.trim();
    if (trimmedApiKey != null && trimmedApiKey.isNotEmpty) {
      await apiKeyStore.writeApiKey(endpointId, trimmedApiKey);
    }
    if (!mounted) {
      return;
    }

    final apiKeyRef = trimmedApiKey == null || trimmedApiKey.isEmpty
        ? existingEndpoint?.apiKeyRef
        : apiKeyStore.keyForEndpoint(endpointId);

    if (existingEndpoint == null) {
      ref
          .read(endpointsControllerProvider.notifier)
          .addOpenAICompatibleEndpoint(
            id: endpointId,
            name: name,
            baseUrl: baseUrl,
            defaultModel: defaultModel,
            apiKeyRef: apiKeyRef,
            presetPrompt: presetPrompt.isEmpty ? null : presetPrompt,
            skills: skills,
          );
      return;
    }

    ref
        .read(endpointsControllerProvider.notifier)
        .updateEndpoint(
          EndpointConfig(
            id: existingEndpoint.id,
            name: name,
            providerType: existingEndpoint.providerType,
            baseUrl: baseUrl,
            defaultModel: defaultModel,
            capabilities: existingEndpoint.capabilities,
            enabled: existingEndpoint.enabled,
            apiKeyRef: apiKeyRef,
            presetPrompt: presetPrompt.isEmpty ? null : presetPrompt,
            skills: skills,
          ),
        );
  }

  Future<void> _testEndpoint(EndpointConfig endpoint) async {
    final adapter = ref
        .read(llmAdapterRegistryProvider)
        .adapterFor(endpoint.providerType);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text('正在测试 ${endpoint.name}...')));
    final result = await adapter.testEndpoint(endpoint);
    if (!mounted) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.ok
            ? Theme.of(context).colorScheme.tertiary
            : Theme.of(context).colorScheme.error,
      ),
    );
  }
}

class VoiceSettingsPage extends StatelessWidget {
  const VoiceSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('语音插件')),
      body: SafeArea(
        child: ListView(
          padding: _pagePadding(context),
          children: const [
            _SettingsSection(title: '语音插件', child: _VoiceSettingsEditor()),
          ],
        ),
      ),
    );
  }
}

class _VoiceSettingsEditor extends ConsumerStatefulWidget {
  const _VoiceSettingsEditor();

  @override
  ConsumerState<_VoiceSettingsEditor> createState() =>
      _VoiceSettingsEditorState();
}

class _VoiceSettingsEditorState extends ConsumerState<_VoiceSettingsEditor> {
  final _speechLocaleController = TextEditingController();
  final _ttsLanguageController = TextEditingController();
  final _ttsVoiceNameController = TextEditingController();
  final _ttsVoiceLocaleController = TextEditingController();
  VoiceSettings? _lastSettings;
  double _speechRate = 0.5;
  double _pitch = 1.0;
  bool _autoSpeakAssistant = false;

  @override
  void dispose() {
    _speechLocaleController.dispose();
    _ttsLanguageController.dispose();
    _ttsVoiceNameController.dispose();
    _ttsVoiceLocaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(voiceSettingsControllerProvider);
    if (_lastSettings != settings) {
      _lastSettings = settings;
      _speechLocaleController.text = settings.speechLocaleId;
      _ttsLanguageController.text = settings.ttsLanguage;
      _ttsVoiceNameController.text = settings.ttsVoiceName;
      _ttsVoiceLocaleController.text = settings.ttsVoiceLocale;
      _speechRate = settings.speechRate;
      _pitch = settings.pitch;
      _autoSpeakAssistant = settings.autoSpeakAssistant;
    }

    return Column(
      children: [
        TextField(
          controller: _speechLocaleController,
          decoration: const InputDecoration(
            labelText: '语音识别 Locale',
            hintText: 'zh_CN',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ttsLanguageController,
          decoration: const InputDecoration(
            labelText: '朗读语言',
            hintText: 'zh-CN',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ttsVoiceNameController,
          decoration: const InputDecoration(
            labelText: '声纹 / 音色标识',
            hintText: '留空使用系统默认音色',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ttsVoiceLocaleController,
          decoration: const InputDecoration(
            labelText: '音色 Locale',
            hintText: 'zh-CN',
          ),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('自动朗读模型回复'),
          value: _autoSpeakAssistant,
          onChanged: (value) {
            setState(() => _autoSpeakAssistant = value);
          },
        ),
        _SliderRow(
          label: '语速',
          value: _speechRate,
          min: 0.1,
          max: 1.0,
          onChanged: (value) {
            setState(() => _speechRate = value);
          },
        ),
        _SliderRow(
          label: '音调',
          value: _pitch,
          min: 0.5,
          max: 2.0,
          onChanged: (value) {
            setState(() => _pitch = value);
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _saveSettings,
                icon: const Icon(Icons.save_outlined),
                label: const Text('保存语音设置'),
              ),
            ),
            const SizedBox(width: 12),
            IconButton.outlined(
              tooltip: '试听',
              onPressed: _testSpeak,
              icon: const Icon(Icons.volume_up_outlined),
            ),
          ],
        ),
      ],
    );
  }

  VoiceSettings _draftSettings() {
    return VoiceSettings(
      speechLocaleId: _speechLocaleController.text.trim().isEmpty
          ? 'zh_CN'
          : _speechLocaleController.text.trim(),
      ttsLanguage: _ttsLanguageController.text.trim().isEmpty
          ? 'zh-CN'
          : _ttsLanguageController.text.trim(),
      ttsVoiceName: _ttsVoiceNameController.text.trim(),
      ttsVoiceLocale: _ttsVoiceLocaleController.text.trim().isEmpty
          ? 'zh-CN'
          : _ttsVoiceLocaleController.text.trim(),
      speechRate: _speechRate,
      pitch: _pitch,
      autoSpeakAssistant: _autoSpeakAssistant,
    );
  }

  void _saveSettings() {
    final settings = _draftSettings();
    ref.read(voiceSettingsControllerProvider.notifier).update(settings);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('语音设置已保存')));
  }

  Future<void> _testSpeak() async {
    await ref
        .read(voicePlaybackServiceProvider)
        .speak('这是一段 Chat Proxy 语音插件试听。', _draftSettings());
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 44, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: 9,
            label: value.toStringAsFixed(2),
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(value.toStringAsFixed(2), textAlign: TextAlign.end),
        ),
      ],
    );
  }
}

class _SettingsMenuTile extends StatelessWidget {
  const _SettingsMenuTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    final headerChildren = <Widget>[
      Expanded(
        child: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    ];
    if (trailing != null) {
      headerChildren.add(trailing);
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: headerChildren),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _EndpointTile extends StatelessWidget {
  const _EndpointTile({
    required this.endpoint,
    required this.selected,
    required this.onSelect,
    required this.onEdit,
    required this.onTest,
  });

  final EndpointConfig endpoint;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onEdit;
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: selected
          ? Theme.of(context).colorScheme.primaryContainer
          : Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        onTap: onSelect,
        leading: Icon(selected ? Icons.check_circle : Icons.hub_outlined),
        title: Text(endpoint.name),
        subtitle: Text('${endpoint.providerLabel}\n${endpoint.baseUrl}'),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 116),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    endpoint.defaultModel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    endpoint.enabled ? '启用' : '停用',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: '连接测试',
              onPressed: onTest,
              icon: const Icon(Icons.network_check),
            ),
            IconButton(
              key: ValueKey('endpoint_edit_${endpoint.id}'),
              tooltip: '编辑端点',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

EdgeInsets _pagePadding(BuildContext context) {
  final isWide = MediaQuery.sizeOf(context).width >= 840;
  return EdgeInsets.symmetric(horizontal: isWide ? 32 : 16, vertical: 16);
}

String? _validateSkillsJson(String? value) {
  final raw = value?.trim();
  if (raw == null || raw.isEmpty) {
    return null;
  }

  try {
    _parseSkillsJson(raw);
    return null;
  } on FormatException catch (error) {
    return error.message;
  } on Object catch (error) {
    return 'Skills JSON 无法解析：$error';
  }
}

List<SkillDefinition> _parseSkillsJson(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return const [];
  }

  final decoded = jsonDecode(trimmed);
  if (decoded is! List) {
    throw const FormatException('Skills JSON 必须是数组。');
  }

  return decoded.map((item) {
    if (item is! Map<String, dynamic>) {
      throw const FormatException('Skills JSON 中的每一项都必须是对象。');
    }
    return SkillDefinition.fromJson(item);
  }).toList();
}

String _formatSkillsJson(List<SkillDefinition> skills) {
  if (skills.isEmpty) {
    return '';
  }
  return const JsonEncoder.withIndent(
    '  ',
  ).convert(skills.map((skill) => skill.toJson()).toList());
}
