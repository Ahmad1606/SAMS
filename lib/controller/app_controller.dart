
import 'package:flutter/foundation.dart';

import 'package:sams/core/result.dart';
import 'package:sams/model/repository/competition_repository.dart';
import 'package:sams/model/repository/bulletin_repository.dart';
import 'package:sams/model/repository/data_store.dart';
import 'package:sams/model/models.dart';

import 'package:sams/controller/bulletin_controller.dart';
import 'package:sams/controller/company_controller.dart';
import 'package:sams/controller/competition_controller.dart';
import 'package:sams/controller/kpi_controller.dart';
import 'package:sams/controller/notification_controller.dart';
import 'package:sams/controller/user_controller.dart';

/// Root state: owns the data store and the module services,
/// and rebuilds the UI whenever data changes.
class AppController extends ChangeNotifier {
  /// Data layer. Controllers use it; screens use the lookups below.
  final DataStore db;

  late final NotificationController notifications;
  late final UserController users;
  late final CompanyController companies;
  late final CompetitionController competitions;
  late final KpiController kpi;
  late final BulletinController bulletins;

  /// Connects the competition and bulletin modules to Firebase.
  /// Leave repositories null to run using in-memory demo data.
  AppController({
    DataStore? store,
    CompetitionRepository? competitionRepository,
    BulletinRepository? bulletinRepository,
    String? firebaseError,
  }) : db = store ?? DataStore.seeded() {
    notifications = NotificationController(db, _changed);
    users = UserController(db, notifications, _changed);
    companies = CompanyController(db, notifications, _changed);

    competitions = CompetitionController(
      db,
      notifications,
      _changed,
      repository: competitionRepository,
      initialError: firebaseError,
    );

    kpi = KpiController(db, notifications, _changed);

    bulletins = BulletinController(
      db,
      notifications,
      _changed,
      repository: bulletinRepository,
    );
  }

  void _changed() => notifyListeners();

  // ------------------------------------------------------------ lookups

  AppUser? userById(String id) => db.users[id];

  List<AppUser> get allUsers => db.users.values.toList();

  List<Faculty> get faculties => db.faculties.values.toList();

  List<String> get facultyCodes => db.faculties.keys.toList();

  String facultyName(String code) => db.facultyName(code);

  Company? companyById(String id) => db.companyById(id);

  Competition? competitionById(String id) => db.competitionById(id);

  Bulletin? bulletinById(String id) => db.bulletinById(id);

  Achievement? achievementById(String id) => db.achievementById(id);

  AppUser? get currentUser => users.currentUser;

  /// The logged-in user; only call from screens shown after login.
  AppUser get me => users.currentUser!;

  Result login(UserRole role, String id, String password) =>
      users.login(role, id, password);

  void logout() => users.logout();
}
