import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shell/role_shell.dart';
import 'state/app_state.dart';

void main() {
  runApp(ChangeNotifierProvider(create: (_) => AppState(), child: const SamsApp()));
}

class SamsApp extends StatelessWidget {
  const SamsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = context.select<AppState, String?>((s) => s.currentUser?.id);
    return MaterialApp(
      title: '${AppConfig.appName} - ${AppConfig.brand}',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: userId == null ? const LoginScreen() : RoleShell(key: ValueKey(userId)),
    );
  }
}
