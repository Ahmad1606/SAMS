import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:sams/firebase_options.dart';
import 'package:sams/model/repository/competition_repository.dart';
import 'package:sams/services/firestore_competition_service.dart';

/// What [FirebaseService.initialize] produced.
class FirebaseSetup {
  /// Firestore storage for the competition module, or null when Firebase
  /// could not start (the app then runs on demo data).
  final CompetitionRepository? competitionRepository;

  /// Why Firebase could not start, shown in the competition status banner.
  final String? error;

  const FirebaseSetup({this.competitionRepository, this.error});

  bool get isReady => competitionRepository != null;
}

/// Starts Firebase (project settings in firebase_options.dart) and creates
/// the Firestore services used by the app.
///
/// All Firebase code lives in lib/services, so the controller and model
/// layers never depend on Firebase directly.
class FirebaseService {
  FirebaseService._();

  static Future<FirebaseSetup> initialize() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      return FirebaseSetup(competitionRepository: FirestoreCompetitionService(FirebaseFirestore.instance));
    } catch (e) {
      final message = 'Firebase is not set up, so competitions use demo data. ($e)';
      debugPrint(message);
      return FirebaseSetup(error: message);
    }
  }
}
