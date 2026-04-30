import 'dart:io';

import 'package:chat_proxy/app/chat_proxy_app.dart';
import 'package:chat_proxy/data/secure/api_key_store.dart';
import 'package:chat_proxy/features/endpoints/data/endpoint_state_store.dart';
import 'package:chat_proxy/features/logs/data/request_log_store.dart';
import 'package:chat_proxy/features/logs/domain/request_log_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows chat workspace and endpoint settings', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('chat_proxy_test_');
    addTearDown(() => tempDir.delete(recursive: true));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiKeyStoreProvider.overrideWithValue(_MemoryApiKeyStore()),
          endpointStateStoreProvider.overrideWithValue(
            EndpointStateStore(
              getApplicationDocumentsDirectory: () async => tempDir,
            ),
          ),
          requestLogStoreProvider.overrideWithValue(_MemoryRequestLogStore()),
        ],
        child: const ChatProxyApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('本地开发预览'), findsOneWidget);
    expect(find.textContaining('GLM-5.1'), findsOneWidget);
    expect(find.byTooltip('端点设置'), findsOneWidget);

    await tester.tap(find.byTooltip('端点设置'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('设置'), findsOneWidget);
    expect(find.text('端点与模型'), findsOneWidget);
    expect(find.text('全局提示词与 Skills'), findsOneWidget);
    expect(find.text('调试与诊断'), findsOneWidget);
    expect(find.text('导入 New API 连接'), findsOneWidget);
  });

  testWidgets('opens request logs page from settings', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('chat_proxy_test_');
    addTearDown(() => tempDir.delete(recursive: true));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiKeyStoreProvider.overrideWithValue(_MemoryApiKeyStore()),
          endpointStateStoreProvider.overrideWithValue(
            EndpointStateStore(
              getApplicationDocumentsDirectory: () async => tempDir,
            ),
          ),
          requestLogStoreProvider.overrideWithValue(
            _MemoryRequestLogStore(
              initialEntries: [
                RequestLogEntry(
                  id: 1,
                  createdAt: DateTime(2026, 4, 29, 20),
                  endpointName: 'edgefn.net',
                  method: 'POST',
                  url: 'https://api.edgefn.net/v1/chat/completions',
                  requestHeaders: '{}',
                  requestBody: '{}',
                  responseStatusCode: 200,
                  responseHeaders: '{}',
                  responseBody: '{"ok":true}',
                  errorMessage: null,
                  durationMs: 120,
                  transport: 'chat.completions.json',
                ),
              ],
            ),
          ),
        ],
        child: const ChatProxyApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byTooltip('端点设置'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byKey(const Key('open_request_logs_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('请求日志'), findsOneWidget);
    expect(find.text('POST edgefn.net'), findsOneWidget);
  });

  testWidgets('imports connection into form without creating endpoint', (
    tester,
  ) async {
    final tempDir = Directory.systemTemp.createTempSync('chat_proxy_test_');
    addTearDown(() => tempDir.delete(recursive: true));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiKeyStoreProvider.overrideWithValue(_MemoryApiKeyStore()),
          endpointStateStoreProvider.overrideWithValue(
            EndpointStateStore(
              getApplicationDocumentsDirectory: () async => tempDir,
            ),
          ),
          requestLogStoreProvider.overrideWithValue(_MemoryRequestLogStore()),
        ],
        child: const ChatProxyApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byTooltip('端点设置'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('导入 New API 连接'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.scrollUntilVisible(
      find.byKey(const Key('endpoint_import_json')),
      160,
      scrollable: _endpointSettingsScrollable.first,
    );
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('endpoint_import_json')),
      '{"_type":"newapi_channel_conn","key":"sk-test","url":"https://api.imported.example"}',
    );
    final parseButton = find.byKey(const Key('endpoint_import_parse_button'));
    await tester.scrollUntilVisible(
      parseButton,
      160,
      scrollable: _endpointSettingsScrollable.first,
    );
    await tester.pump();
    await tester.tap(parseButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.scrollUntilVisible(
      find.byKey(const Key('endpoint_name_field')),
      160,
      scrollable: _endpointSettingsScrollable.first,
    );
    await tester.pump();

    expect(
      _textFormFieldValue(tester, const Key('endpoint_name_field')),
      'imported.example',
    );
    expect(
      _textFormFieldValue(tester, const Key('endpoint_base_url_field')),
      'https://api.imported.example/v1',
    );
  });

  testWidgets('loads endpoint into shared edit form', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('chat_proxy_test_');
    addTearDown(() => tempDir.delete(recursive: true));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiKeyStoreProvider.overrideWithValue(_MemoryApiKeyStore()),
          endpointStateStoreProvider.overrideWithValue(
            EndpointStateStore(
              getApplicationDocumentsDirectory: () async => tempDir,
            ),
          ),
          requestLogStoreProvider.overrideWithValue(_MemoryRequestLogStore()),
        ],
        child: const ChatProxyApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byTooltip('端点设置'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('端点与模型'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.scrollUntilVisible(
      find.byTooltip('编辑端点'),
      160,
      scrollable: _endpointSettingsScrollable.first,
    );
    await tester.pump();
    await tester.tap(find.byTooltip('编辑端点').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      _textFormFieldValue(tester, const Key('endpoint_name_field')),
      'edgefn.net',
    );
    expect(
      _textFormFieldValue(tester, const Key('endpoint_model_field')),
      'GLM-5.1',
    );
  });

  testWidgets('shows composer with the default endpoint', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('chat_proxy_test_');
    addTearDown(() => tempDir.delete(recursive: true));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiKeyStoreProvider.overrideWithValue(_MemoryApiKeyStore()),
          endpointStateStoreProvider.overrideWithValue(
            EndpointStateStore(
              getApplicationDocumentsDirectory: () async => tempDir,
            ),
          ),
          requestLogStoreProvider.overrideWithValue(_MemoryRequestLogStore()),
        ],
        child: const ChatProxyApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('GLM-5.1'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    expect(find.byType(TextField).last, findsOneWidget);
  });
}

String _textFormFieldValue(WidgetTester tester, Key key) {
  final field = tester.widget<TextFormField>(find.byKey(key));
  return field.controller?.text ?? '';
}

class _MemoryApiKeyStore extends ApiKeyStore {
  _MemoryApiKeyStore();

  final Map<String, String> _values = {};

  @override
  Future<void> writeApiKey(String endpointId, String value) async {
    _values[keyForEndpoint(endpointId)] = value;
  }

  @override
  Future<String?> readApiKey(String endpointId) async {
    return _values[keyForEndpoint(endpointId)];
  }

  @override
  Future<void> deleteApiKey(String endpointId) async {
    _values.remove(keyForEndpoint(endpointId));
  }
}

class _MemoryRequestLogStore extends RequestLogStore {
  _MemoryRequestLogStore({List<RequestLogEntry>? initialEntries})
    : _entries = [...?initialEntries];

  final List<RequestLogEntry> _entries;

  @override
  Future<void> clear() async {
    _entries.clear();
  }

  @override
  Future<void> insert(RequestLogDraft draft) async {
    _entries.insert(
      0,
      RequestLogEntry(
        id: _entries.length + 1,
        createdAt: draft.createdAt,
        endpointName: draft.endpointName,
        method: draft.method,
        url: draft.url,
        requestHeaders: draft.requestHeaders,
        requestBody: draft.requestBody,
        responseStatusCode: draft.responseStatusCode,
        responseHeaders: draft.responseHeaders,
        responseBody: draft.responseBody,
        errorMessage: draft.errorMessage,
        durationMs: draft.durationMs,
        transport: draft.transport,
      ),
    );
  }

  @override
  Future<List<RequestLogEntry>> listLogs({int limit = 200}) async {
    return _entries.take(limit).toList();
  }
}

Finder get _endpointSettingsScrollable {
  return find.descendant(
    of: find.byKey(const Key('endpoint_settings_list')),
    matching: find.byType(Scrollable),
  );
}
