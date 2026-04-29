import 'dart:async';

import 'package:chat_proxy/data/secure/api_key_store.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/features/endpoints/domain/newapi_channel_import.dart';
import 'package:chat_proxy/features/endpoints/presentation/endpoints_controller.dart';
import 'package:chat_proxy/llm/adapters/llm_adapter_registry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EndpointSettingsPage extends ConsumerStatefulWidget {
  const EndpointSettingsPage({super.key});

  @override
  ConsumerState<EndpointSettingsPage> createState() =>
      _EndpointSettingsPageState();
}

class _EndpointSettingsPageState extends ConsumerState<EndpointSettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _baseUrlController = TextEditingController();
  final _modelController = TextEditingController();
  final _apiKeyController = TextEditingController();
  final _importController = TextEditingController();
  String? _editingEndpointId;
  bool _obscureKey = true;

  @override
  void dispose() {
    _nameController.dispose();
    _baseUrlController.dispose();
    _modelController.dispose();
    _apiKeyController.dispose();
    _importController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(endpointsControllerProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 840;

    return Scaffold(
      appBar: AppBar(title: const Text('端点与模型')),
      body: SafeArea(
        child: ListView(
          key: const Key('endpoint_settings_list'),
          padding: EdgeInsets.symmetric(
            horizontal: isWide ? 32 : 16,
            vertical: 16,
          ),
          children: [
            _SettingsSection(
              title: '调试与诊断',
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('open_request_logs_button'),
                      onPressed: () => context.pushNamed('requestLogs'),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('查看请求日志'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '请求和响应都会写入本地 SQLite，便于定位鉴权、限流和接口兼容性问题。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _SettingsSection(
              title: '已配置端点',
              child: Column(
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
                      onEdit: () => _editEndpoint(endpoint),
                    ),
                    if (endpoint != state.endpoints.last)
                      const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: '导入 New API 连接',
              child: Column(
                children: [
                  TextField(
                    key: const Key('endpoint_import_json'),
                    controller: _importController,
                    minLines: 4,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: '连接 JSON',
                      hintText:
                          '{"_type":"newapi_channel_conn","key":"sk-...","url":"https://api.example.com"}',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('endpoint_import_parse_button'),
                      onPressed: _importConnection,
                      icon: const Icon(Icons.file_download_done_outlined),
                      label: const Text('解析到下方表单'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: _editingEndpointId == null ? '新增端点' : '编辑端点',
              trailing: _editingEndpointId == null
                  ? null
                  : TextButton.icon(
                      onPressed: _clearForm,
                      icon: const Icon(Icons.close),
                      label: const Text('取消编辑'),
                    ),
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
                        helperText: _editingEndpointId == null
                            ? 'API Key 会写入系统安全存储，不进入普通数据库。'
                            : '留空则保留原 API Key；填写后会覆盖旧密钥。',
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
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _submit,
                            icon: Icon(
                              _editingEndpointId == null
                                  ? Icons.add
                                  : Icons.save_outlined,
                            ),
                            label: Text(
                              _editingEndpointId == null ? '保存端点' : '保存修改',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton.outlined(
                          tooltip: '连接测试',
                          onPressed: _testActiveEndpoint,
                          icon: const Icon(Icons.network_check),
                        ),
                      ],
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final endpointId =
        _editingEndpointId ?? DateTime.now().microsecondsSinceEpoch.toString();
    final apiKey = _apiKeyController.text.trim();
    final editingEndpoint = _editingEndpointFor(endpointId);
    await _persistEndpoint(
      endpointId: endpointId,
      name: _nameController.text.trim(),
      baseUrl: Uri.parse(_baseUrlController.text.trim()),
      defaultModel: _modelController.text.trim(),
      apiKey: apiKey.isEmpty ? null : apiKey,
      existingEndpoint: editingEndpoint,
    );
    if (!mounted) {
      return;
    }

    _clearForm();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(editingEndpoint == null ? '端点已保存' : '端点已更新')),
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

    setState(() {
      _editingEndpointId = null;
      _nameController.text = imported.endpointName;
      _baseUrlController.text = imported.endpointBaseUrl.toString();
      _modelController.clear();
      _apiKeyController.text = imported.apiKey;
    });
    _importController.clear();
    messenger.showSnackBar(
      SnackBar(content: Text('已解析 ${imported.endpointName}，请补充默认模型后保存。')),
    );
  }

  Future<void> _testActiveEndpoint() async {
    final endpoint = ref.read(endpointsControllerProvider).activeEndpoint;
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

  Future<void> _persistEndpoint({
    required String endpointId,
    required String name,
    required Uri baseUrl,
    required String defaultModel,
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
          ),
        );
  }

  EndpointConfig? _editingEndpointFor(String endpointId) {
    if (_editingEndpointId == null) {
      return null;
    }
    final endpoints = ref.read(endpointsControllerProvider).endpoints;
    for (final endpoint in endpoints) {
      if (endpoint.id == endpointId) {
        return endpoint;
      }
    }
    return null;
  }

  Future<void> _editEndpoint(EndpointConfig endpoint) async {
    final apiKey = await ref.read(apiKeyStoreProvider).readApiKey(endpoint.id);
    if (!mounted) {
      return;
    }
    setState(() {
      _editingEndpointId = endpoint.id;
      _nameController.text = endpoint.name;
      _baseUrlController.text = endpoint.baseUrl.toString();
      _modelController.text = endpoint.defaultModel;
      _apiKeyController.text = apiKey ?? '';
    });
  }

  void _clearForm() {
    setState(() {
      _editingEndpointId = null;
      _nameController.clear();
      _baseUrlController.clear();
      _modelController.clear();
      _apiKeyController.clear();
    });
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
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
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
  });

  final EndpointConfig endpoint;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onEdit;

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
