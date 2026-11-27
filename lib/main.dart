import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'data/competition_repository.dart';
import 'data/firestore_competition_repository.dart';
import 'firebase_options.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shell/role_shell.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Manage Entrepreneurship Competition stores its data in Cloud Firestore.
  // If Firebase is not configured yet, the app still runs on demo data.
  CompetitionRepository? competitionRepository;
  String? firebaseError;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    competitionRepository = FirestoreCompetitionRepository(FirebaseFirestore.instance);
  } catch (e) {
    firebaseError = 'Firebase is not set up, so competitions use demo data. ($e)';
    debugPrint(firebaseError);
  }

  final state = AppState(competitionRepository: competitionRepository, firebaseError: firebaseError);
  state.competitions.connect();

  runApp(ChangeNotifierProvider.value(value: state, child: const SamsApp()));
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
