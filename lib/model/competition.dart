enum EventLevel { university, state, national, international }

extension EventLevelLabel on EventLevel {
  String get label {
    switch (this) {
      case EventLevel.university:
        return 'University';
      case EventLevel.state:
        return 'State';
      case EventLevel.national:
        return 'National';
      case EventLevel.international:
        return 'International';
    }
  }
}

enum Eligibility { students, staff, both }

extension EligibilityLabel on Eligibility {
  String get label {
    switch (this) {
      case Eligibility.students:
        return 'Students only';
      case Eligibility.staff:
        return 'Staff only';
      case Eligibility.both:
        return 'Students & staff';
    }
  }
}

/// Availability shown on every competition card (REQ-209).
enum CompetitionAvailability { open, closingSoon, closed }

class Competition {
  final String id;
  String name;
  String organizer;
  String description;
  EventLevel level;
  DateTime entryDeadline;
  DateTime eventDate;
  List<String> tags;
  String prize;
  Eligibility eligibility;

  /// Empty = all faculties.
  List<String> faculties;

  /// Entries closed manually by the administrator.
  bool entriesClosed;
  final DateTime createdAt;
  DateTime updatedAt;

  Competition({
    required this.id,
    required this.name,
    required this.organizer,
    required this.description,
    required this.level,
    required this.entryDeadline,
    required this.eventDate,
    required this.tags,
    required this.prize,
    required this.eligibility,
    List<String>? faculties,
    this.entriesClosed = false,
    required this.createdAt,
    DateTime? updatedAt,
  })  : faculties = faculties ?? [],
        updatedAt = updatedAt ?? createdAt;

  String get facultiesLabel => faculties.isEmpty ? 'All faculties' : faculties.join(', ');
}

/// Team registration for a competition (wireframe "Register team").
/// A team registration. [userId] is the team leader; [members] are the other
/// people in the team (matric / staff numbers).
class CompetitionEntry {
  final String id;
  final String competitionId;
  final String userId;
  final String teamName;
  final List<String> members;
  final DateTime registeredAt;
  final DateTime? updatedAt;

  const CompetitionEntry({
    required this.id,
    required this.competitionId,
    required this.userId,
    required this.teamName,
    required this.members,
    required this.registeredAt,
    this.updatedAt,
  });

  String get leaderId => userId;

  bool isLeader(String id) => userId == id;

  bool includes(String id) => userId == id || members.contains(id);

  CompetitionEntry copyWith({String? teamName, List<String>? members, DateTime? updatedAt}) => CompetitionEntry(
        id: id,
        competitionId: competitionId,
        userId: userId,
        teamName: teamName ?? this.teamName,
        members: members ?? this.members,
        registeredAt: registeredAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

/// Editable competition form data (REQ-204).
class CompetitionDraft {
  String name = '';
  String organizer = 'PUPUK UMPSA';
  String description = '';
  EventLevel level = EventLevel.university;
  DateTime? entryDeadline;
  DateTime? eventDate;
  List<String> tags = [];
  String prize = '';
  Eligibility eligibility = Eligibility.both;
  List<String> faculties = [];

  CompetitionDraft();

  factory CompetitionDraft.from(Competition c) => CompetitionDraft()
    ..name = c.name
    ..organizer = c.organizer
    ..description = c.description
    ..level = c.level
    ..entryDeadline = c.entryDeadline
    ..eventDate = c.eventDate
    ..tags = [...c.tags]
    ..prize = c.prize
    ..eligibility = c.eligibility
    ..faculties = [...c.faculties];
}

class Recommendation {
  final Competition competition;
  final int matchPercent;
  final List<String> matchedTags;
  final String? projectName;

  const Recommendation({
    required this.competition,
    required this.matchPercent,
    required this.matchedTags,
    this.projectName,
  });
}
