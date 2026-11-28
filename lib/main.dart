import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/config.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/services/firebase_service.dart';
import 'package:sams/screen/auth/login_screen.dart';
import 'package:sams/screen/shell/role_shell.dart';
import 'package:sams/controller/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Manage Entrepreneurship Competition stores its data in Cloud Firestore.
  // If Firebase is not configured yet, the app still runs on demo data.
  final firebase = await FirebaseService.initialize();

  final state = AppController(competitionRepository: firebase.competitionRepository, firebaseError: firebase.error);
  state.competitions.connect();

  runApp(ChangeNotifierProvider.value(value: state, child: const SamsApp()));
}

class SamsApp extends StatelessWidget {
  const SamsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = context.select<AppController, String?>((s) => s.currentUser?.id);
    return MaterialApp(
      title: '${AppConfig.appName} - ${AppConfig.brand}',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: userId == null ? const LoginScreen() : RoleShell(key: ValueKey(userId)),
    );
  }
}
