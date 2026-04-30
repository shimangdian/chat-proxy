import 'package:chat_proxy/features/chat/presentation/chat_home_page.dart';
import 'package:chat_proxy/features/endpoints/presentation/endpoint_settings_page.dart';
import 'package:chat_proxy/features/logs/presentation/request_logs_page.dart';
import 'package:go_router/go_router.dart';

GoRouter createAppRouter() {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        name: 'chat',
        builder: (context, state) => const ChatHomePage(),
        routes: [
          GoRoute(
            path: 'endpoints',
            name: 'endpoints',
            builder: (context, state) => const EndpointSettingsPage(),
            routes: [
              GoRoute(
                path: 'global-prompts',
                name: 'globalPromptSettings',
                builder: (context, state) => const GlobalPromptSettingsPage(),
              ),
              GoRoute(
                path: 'list',
                name: 'endpointList',
                builder: (context, state) => const EndpointListPage(),
              ),
              GoRoute(
                path: 'new',
                name: 'endpointNew',
                builder: (context, state) {
                  return EndpointEditorPage(
                    draft: state.extra is EndpointFormDraft
                        ? state.extra! as EndpointFormDraft
                        : null,
                  );
                },
              ),
              GoRoute(
                path: 'edit/:endpointId',
                name: 'endpointEdit',
                builder: (context, state) {
                  return EndpointEditorPage(
                    endpointId: state.pathParameters['endpointId'],
                  );
                },
              ),
              GoRoute(
                path: 'import',
                name: 'endpointImport',
                builder: (context, state) => const EndpointImportPage(),
              ),
              GoRoute(
                path: 'voice',
                name: 'voiceSettings',
                builder: (context, state) => const VoiceSettingsPage(),
              ),
              GoRoute(
                path: 'logs',
                name: 'requestLogs',
                builder: (context, state) => const RequestLogsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
