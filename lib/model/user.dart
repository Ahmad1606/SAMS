/// The four actors of SAMS (SRS 2.2.1).
enum UserRole { student, staff, coordinator, admin }

extension UserRoleLabel on UserRole {
  String get label {
    switch (this) {
      case UserRole.student:
        return 'Student';
      case UserRole.staff:
        return 'Staff';
      case UserRole.coordinator:
        return 'Faculty Coordinator';
      case UserRole.admin:
        return 'PUPUK Administrator';
    }
  }

  /// Students and staff are the "applicants" / participants.
  bool get isMember => this == UserRole.student || this == UserRole.staff;
}

class Faculty {
  final String code;
  final String name;

  /// KPI point target set by the PUPUK Administrator (REQ-306).
  int kpiTarget;

  Faculty({required this.code, required this.name, required this.kpiTarget});
}

/// A student / staff project, used for competition recommendations (REQ-102).
class Project {
  final String id;
  String name;
  String category;
  String description;

  Project({required this.id, required this.name, required this.category, this.description = ''});
}

class AppUser {
  final String id; // matric or staff number
  final String name;
  final String password;
  final UserRole role;
  final String email;
  final String faculty;
  bool active;
  final List<String> interests;
  final List<Project> projects;

  AppUser({
    required this.id,
    required this.name,
    required this.password,
    required this.role,
    required this.email,
    required this.faculty,
    this.active = true,
    List<String>? interests,
    List<Project>? projects,
  })  : interests = interests ?? [],
        projects = projects ?? [];

  bool get isMember => role.isMember;
}
