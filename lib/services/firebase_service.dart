
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:sams/firebase_options.dart';
import 'package:sams/model/repository/competition_repository.dart';
import 'package:sams/model/repository/bulletin_repository.dart';
import 'package:sams/services/firestore_competition_service.dart';
import 'package:sams/services/firestore_bulletin_service.dart';

/// What [FirebaseService.initialize] produced.
class FirebaseSetup {
  /// Firestore storage for the competition module.
  final CompetitionRepository? competitionRepository;

  /// Firestore storage for the bulletin module.
  final BulletinRepository? bulletinRepository;

  /// Why Firebase could not start.
  final String? error;

  const FirebaseSetup({
    this.competitionRepository,
    this.bulletinRepository,
    this.error,
  });

  bool get isReady =>
      competitionRepository != null && bulletinRepository != null;
}

/// Starts Firebase and creates the Firestore services used by the app.
class FirebaseService {
  FirebaseService._();

  static Future<FirebaseSetup> initialize() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      final firestore = FirebaseFirestore.instance;

      return FirebaseSetup(
        competitionRepository:
        FirestoreCompetitionService(firestore),
        bulletinRepository:
        FirestoreBulletinService(firestore),
      );
    } catch (e) {
      final message =
          'Firebase could not be initialized. The app will use demo data. ($e)';

      debugPrint(message);

      return FirebaseSetup(error: message);
    }
  }
}
