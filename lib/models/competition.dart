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
class CompetitionEntry {
  final String id;
  final String competitionId;
  final String userId;
  final String? projectId;
  final String teamName;
  final List<String> members;
  final DateTime registeredAt;

  const CompetitionEntry({
    required this.id,
    required this.competitionId,
    required this.userId,
    required this.teamName,
    required this.members,
    required this.registeredAt,
    this.projectId,
  });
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
