import 'package:sams/model/models.dart';
import 'package:sams/model/repository/seed_data.dart';

/// Centralised in-memory database for SAMS.
///
/// Every service reads and writes through this store, so it can later be
/// swapped for a real backend (e.g. Firebase or a REST API) without changing
/// the screens.
class DataStore {
  final Map<String, AppUser> users = {};
  final Map<String, Faculty> faculties = {};
  final List<Company> companies = [];
  final List<Competition> competitions = [];
  final List<CompetitionEntry> entries = [];
  final List<Achievement> achievements = [];
  final List<Bulletin> bulletins = [];
  final List<AppNotification> notifications = [];

  /// Faculties below this attainment % are flagged (REQ-306).
  int alertThreshold = 50;

  int _seq = 1000;

  DataStore();

  factory DataStore.seeded({DateTime? now}) {
    final db = DataStore();
    seedDemoData(db, now ?? DateTime.now());
    return db;
  }

  String nextId(String prefix) => '$prefix${_seq++}';

  Iterable<AppUser> get members => users.values.where((u) => u.isMember);

  Iterable<AppUser> usersWithRole(UserRole role) => users.values.where((u) => u.role == role);

  Iterable<AppUser> coordinatorsOf(String faculty) =>
      users.values.where((u) => u.role == UserRole.coordinator && u.faculty == faculty && u.active);

  String facultyName(String code) => faculties[code]?.name ?? code;

  Company? companyById(String id) {
    for (final c in companies) {
      if (c.id == id) return c;
    }
    return null;
  }

  Competition? competitionById(String id) {
    for (final c in competitions) {
      if (c.id == id) return c;
    }
    return null;
  }

  Achievement? achievementById(String id) {
    for (final a in achievements) {
      if (a.id == id) return a;
    }
    return null;
  }

  Bulletin? bulletinById(String id) {
    for (final b in bulletins) {
      if (b.id == id) return b;
    }
    return null;
  }
}
