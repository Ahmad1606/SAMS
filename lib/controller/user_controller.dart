import 'package:sams/core/result.dart';
import 'package:sams/model/repository/data_store.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/notification_controller.dart';

/// Login, profile and account management (SAMS-REQ-101, 102, 113).
class UserController {
  final DataStore db;
  final NotificationController notifier;
  final void Function() _changed;
  AppUser? _current;

  UserController(this.db, this.notifier, this._changed);

  AppUser? get currentUser => _current;

  /// SAMS-REQ-101: the user selects a role and logs in.
  Result login(UserRole role, String id, String password) {
    final user = db.users[id.trim().toUpperCase()];
    if (user == null || user.password != password) {
      return const Result.fail('Invalid matric / staff number or password.');
    }
    if (user.role != role) {
      return Result.fail('This account is registered as ${user.role.label}, not ${role.label}.');
    }
    if (!user.active) {
      return const Result.fail('This account has been deactivated. Please contact PUPUK.');
    }
    _current = user;
    _changed();
    return Result.ok('Welcome, ${user.name}');
  }

  void logout() {
    _current = null;
    _changed();
  }

  // ------------------------------------------------------------- Profile
  /// SAMS-REQ-102
  Result setInterests(String userId, List<String> interests) {
    final u = db.users[userId];
    if (u == null) return const Result.fail('User not found.');
    u.interests
      ..clear()
      ..addAll(interests.toSet());
    _changed();
    return const Result.ok('Interests updated.');
  }

  /// SAMS-REQ-102
  Result saveProject(String userId, {String? projectId, required String name, required String category, String description = ''}) {
    final u = db.users[userId];
    if (u == null) return const Result.fail('User not found.');
    if (name.trim().isEmpty) return const Result.fail('Project name is required.');
    if (category.trim().isEmpty) return const Result.fail('Project category is required.');
    if (projectId == null) {
      u.projects.add(Project(id: db.nextId('P'), name: name.trim(), category: category, description: description.trim()));
    } else {
      final p = u.projects.where((p) => p.id == projectId).firstOrNull;
      if (p == null) return const Result.fail('Project not found.');
      p
        ..name = name.trim()
        ..category = category
        ..description = description.trim();
    }
    _changed();
    return const Result.ok('Project saved.');
  }

  Result removeProject(String userId, String projectId) {
    final u = db.users[userId];
    if (u == null) return const Result.fail('User not found.');
    u.projects.removeWhere((p) => p.id == projectId);
    _changed();
    return const Result.ok('Project removed.');
  }

  // ----------------------------------------------------- Admin accounts
  List<AppUser> allUsers({String query = '', UserRole? role}) {
    final q = query.trim().toUpperCase();
    return db.users.values
        .where((u) => role == null || u.role == role)
        .where((u) => q.isEmpty || u.id.contains(q) || u.name.toUpperCase().contains(q))
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
  }

  /// SAMS-REQ-113
  Result setActive(String adminId, String userId, bool active) {
    final admin = db.users[adminId];
    if (admin == null || admin.role != UserRole.admin) {
      return const Result.fail('Only the PUPUK Administrator can manage accounts.');
    }
    if (adminId == userId) return const Result.fail('You cannot deactivate your own account.');
    final u = db.users[userId];
    if (u == null) return const Result.fail('User not found.');
    u.active = active;
    _changed();
    return Result.ok(active ? 'Account reactivated.' : 'Account deactivated.');
  }
}
