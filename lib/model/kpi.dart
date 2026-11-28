import 'package:sams/model/attachment.dart';
import 'package:sams/model/competition.dart';

enum AchievementType { competition, programme, award }

extension AchievementTypeLabel on AchievementType {
  String get label {
    switch (this) {
      case AchievementType.competition:
        return 'Competition';
      case AchievementType.programme:
        return 'Programme participation';
      case AchievementType.award:
        return 'Award / recognition';
    }
  }
}

enum AchievementResult { gold, silver, bronze, finalist, participant }

extension AchievementResultLabel on AchievementResult {
  String get label {
    switch (this) {
      case AchievementResult.gold:
        return 'Gold / Champion';
      case AchievementResult.silver:
        return 'Silver / Runner-up';
      case AchievementResult.bronze:
        return 'Bronze';
      case AchievementResult.finalist:
        return 'Finalist';
      case AchievementResult.participant:
        return 'Participant';
    }
  }
}

enum ClaimStatus { pending, verified, rejected }

extension ClaimStatusLabel on ClaimStatus {
  String get label {
    switch (this) {
      case ClaimStatus.pending:
        return 'Pending';
      case ClaimStatus.verified:
        return 'Verified';
      case ClaimStatus.rejected:
        return 'Rejected';
    }
  }
}

class Achievement {
  final String id;
  final String userId;
  final AchievementType type;
  final String name;
  final EventLevel level;
  final AchievementResult result;
  final DateTime date;
  final Attachment? evidence;
  ClaimStatus status;
  String? rejectReason;
  final DateTime submittedAt;
  DateTime? decidedAt;
  String? decidedBy;

  Achievement({
    required this.id,
    required this.userId,
    required this.type,
    required this.name,
    required this.level,
    required this.result,
    required this.date,
    required this.submittedAt,
    this.evidence,
    this.status = ClaimStatus.pending,
    this.rejectReason,
    this.decidedAt,
    this.decidedBy,
  });
}

/// One row of a KPI breakdown / chart.
class KpiSlice {
  final String label;
  final double value;
  final String? detail;

  const KpiSlice(this.label, this.value, [this.detail]);
}

class FacultyAttainment {
  final String code;
  final String name;
  final int points;
  final int target;
  final double percent;
  final bool belowThreshold;

  const FacultyAttainment({
    required this.code,
    required this.name,
    required this.points,
    required this.target,
    required this.percent,
    required this.belowThreshold,
  });
}
