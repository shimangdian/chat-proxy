import 'package:chat_proxy/app/router.dart';
import 'package:chat_proxy/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

class ChatProxyApp extends StatelessWidget {
  const ChatProxyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Chat Proxy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: createAppRouter(),
    );
  }
}
