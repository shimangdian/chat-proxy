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
