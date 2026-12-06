import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'pages/app_shell.dart';
import 'pages/auth_pages.dart';
import 'pages/splash_page.dart';
import 'services/app_state.dart';

class DapkicksApp extends StatelessWidget {
  const DapkicksApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DAPKICKS',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: Consumer<AppState>(
        builder: (context, state, _) {
          if (state.isLoading || state.startupError != null) {
            return SplashPage(
              message: state.startupError,
              onRetry: state.restoreSession,
              onSignOut: state.startupError == null ? null : state.logout,
            );
          }
          if (state.user == null) return const LoginPage();
          return AppShell(
            key: ValueKey('${state.user!.id}-${state.user!.role}'),
          );
        },
      ),
    );
  }
}
