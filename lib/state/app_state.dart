import 'package:flutter/foundation.dart';

import '../core/result.dart';
import '../data/competition_repository.dart';
import '../data/data_store.dart';
import '../models/models.dart';
import '../services/bulletin_service.dart';
import '../services/company_service.dart';
import '../services/competition_service.dart';
import '../services/kpi_service.dart';
import '../services/notification_service.dart';
import '../services/user_service.dart';

/// Root state: owns the data store and the module services, and rebuilds
/// the UI whenever data changes.
class AppState extends ChangeNotifier {
  final DataStore db;

  late final NotificationService notifications;
  late final UserService users;
  late final CompanyService companies;
  late final CompetitionService competitions;
  late final KpiService kpi;
  late final BulletinService bulletins;

  /// [competitionRepository] connects the competition module to Firebase.
  /// Leave it null to run everything on in-memory demo data.
  AppState({DataStore? store, CompetitionRepository? competitionRepository, String? firebaseError})
      : db = store ?? DataStore.seeded() {
    notifications = NotificationService(db, _changed);
    users = UserService(db, notifications, _changed);
    companies = CompanyService(db, notifications, _changed);
    competitions = CompetitionService(db, notifications, _changed,
        repository: competitionRepository, initialError: firebaseError);
    kpi = KpiService(db, notifications, _changed);
    bulletins = BulletinService(db, notifications, _changed);
  }

  void _changed() => notifyListeners();

  AppUser? get currentUser => users.currentUser;

  /// The logged-in user; only call from screens shown after login.
  AppUser get me => users.currentUser!;

  Result login(UserRole role, String id, String password) => users.login(role, id, password);

  void logout() => users.logout();
}
