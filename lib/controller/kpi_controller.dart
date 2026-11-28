import 'package:sams/core/format.dart';
import 'package:sams/core/result.dart';
import 'package:sams/model/repository/data_store.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/notification_controller.dart';

/// Manage KPI and Progress (SAMS-UC-300, REQ-302..307).
///
/// Points (verified items only):
/// * Programme participation .......... 2
/// * Competition participant / finalist  3
/// * Award / podium: University 5, State 8, National 12, International 20
/// * SSM-registered company (owner and each partner) 10
class KpiController {
  final DataStore db;
  final NotificationController notifier;
  final void Function() _changed;

  static const companyPoints = 10;

  KpiController(this.db, this.notifier, this._changed);

  // ------------------------------------------------------------- points
  static int pointsFor(AchievementType type, AchievementResult result, EventLevel level) {
    if (type == AchievementType.programme) return 2;
    if (result == AchievementResult.participant || result == AchievementResult.finalist) return 3;
    switch (level) {
      case EventLevel.university:
        return 5;
      case EventLevel.state:
        return 8;
      case EventLevel.national:
        return 12;
      case EventLevel.international:
        return 20;
    }
  }

  static String categoryFor(AchievementType type, AchievementResult result, EventLevel level) {
    if (type == AchievementType.programme) return 'Programme';
    if (result == AchievementResult.participant || result == AchievementResult.finalist) return 'Participation';
    return 'Award - ${level.label}';
  }

  int points(Achievement a) => pointsFor(a.type, a.result, a.level);

  String category(Achievement a) => categoryFor(a.type, a.result, a.level);

  List<Company> _ssmCompaniesOf(String userId) => db.companies
      .where((c) => c.status == CompanyStatus.ssmRegistered && c.involves(userId))
      .toList();

  /// SAMS-REQ-303: personal KPI from verified achievements and SSM companies.
  int personalPoints(String userId) {
    final ach = db.achievements
        .where((a) => a.userId == userId && a.status == ClaimStatus.verified)
        .fold(0, (s, a) => s + points(a));
    return ach + _ssmCompaniesOf(userId).length * companyPoints;
  }

  int pendingCount(String userId) =>
      db.achievements.where((a) => a.userId == userId && a.status == ClaimStatus.pending).length;

  /// Breakdown shown on "My KPI" (Programme, Participation, Award, Company).
  List<KpiSlice> personalBreakdown(String userId) {
    final map = <String, double>{};
    for (final a in db.achievements.where((a) => a.userId == userId && a.status == ClaimStatus.verified)) {
      final key = category(a);
      map[key] = (map[key] ?? 0) + points(a);
    }
    final companies = _ssmCompaniesOf(userId).length;
    if (companies > 0) map['Company (SSM)'] = (companies * companyPoints).toDouble();
    return map.entries.map((e) => KpiSlice(e.key, e.value)).toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  List<Achievement> achievementsOf(String userId) =>
      db.achievements.where((a) => a.userId == userId).toList()..sort((a, b) => b.date.compareTo(a.date));

  // ------------------------------------------------------------- claims
  /// SAMS-REQ-302
  Result submit(String userId,
      {required AchievementType type,
      required String name,
      required EventLevel level,
      required AchievementResult result,
      required DateTime? date,
      required Attachment? evidence}) {
    final u = db.users[userId];
    if (u == null || !u.isMember) return const Result.fail('Only students and staff can submit achievements.');
    if (name.trim().isEmpty) return const Result.fail('Competition or programme name is required.');
    if (date == null) return const Result.fail('Please choose the date of the achievement.');
    if (dateOnly(date).isAfter(dateOnly(DateTime.now()))) return const Result.fail('The date cannot be in the future.');
    if (evidence == null) return const Result.fail('Please attach a certificate or photo as evidence.');
    final duplicate = db.achievements.any((a) =>
        a.userId == userId && a.status != ClaimStatus.rejected && a.name.trim().toLowerCase() == name.trim().toLowerCase());
    if (duplicate) return const Result.fail('You have already submitted this achievement.');

    final a = Achievement(
      id: db.nextId('AC'),
      userId: userId,
      type: type,
      name: name.trim(),
      level: level,
      result: result,
      date: date,
      evidence: evidence,
      submittedAt: DateTime.now(),
    );
    db.achievements.add(a);
    for (final c in db.coordinatorsOf(u.faculty)) {
      notifier.send(c.id, 'New achievement claim', '${u.name} (${u.id}) submitted "${a.name}" for verification.');
    }
    _changed();
    return Result.ok('Submitted for verification. Counts as ${category(a)} (+${points(a)} KPI points once verified).');
  }

  /// SAMS-REQ-304: pending claims from the coordinator's faculty.
  List<Achievement> pendingForFaculty(String faculty) => db.achievements
      .where((a) => a.status == ClaimStatus.pending && db.users[a.userId]?.faculty == faculty)
      .toList()
    ..sort((a, b) => a.submittedAt.compareTo(b.submittedAt));

  List<Achievement> decidedForFaculty(String faculty) => db.achievements
      .where((a) => a.status != ClaimStatus.pending && db.users[a.userId]?.faculty == faculty)
      .toList()
    ..sort((a, b) => (b.decidedAt ?? b.submittedAt).compareTo(a.decidedAt ?? a.submittedAt));

  String? _checkCoordinator(String coordinatorId, Achievement? a) {
    final c = db.users[coordinatorId];
    if (c == null || c.role != UserRole.coordinator) return 'Only Faculty Coordinators can verify claims.';
    if (a == null) return 'Claim not found.';
    if (db.users[a.userId]?.faculty != c.faculty) return 'You can only verify claims from your own faculty.';
    if (a.status != ClaimStatus.pending) return 'This claim has already been decided.';
    return null;
  }

  /// SAMS-REQ-304 / 303
  Result verify(String coordinatorId, String achievementId) {
    final a = db.achievementById(achievementId);
    final error = _checkCoordinator(coordinatorId, a);
    if (error != null) return Result.fail(error);
    a!
      ..status = ClaimStatus.verified
      ..decidedAt = DateTime.now()
      ..decidedBy = coordinatorId;
    notifier.send(a.userId, 'Achievement verified', '"${a.name}" was verified. +${points(a)} KPI points.',
        type: NotifType.success);
    _changed();
    return Result.ok('Verified. +${points(a)} points added.');
  }

  /// UC-300 A1
  Result reject(String coordinatorId, String achievementId, String reason) {
    if (reason.trim().isEmpty) return const Result.fail('A rejection reason is required.');
    final a = db.achievementById(achievementId);
    final error = _checkCoordinator(coordinatorId, a);
    if (error != null) return Result.fail(error);
    a!
      ..status = ClaimStatus.rejected
      ..rejectReason = reason.trim()
      ..decidedAt = DateTime.now()
      ..decidedBy = coordinatorId;
    notifier.send(a.userId, 'Achievement rejected', '"${a.name}" was rejected. Reason: ${reason.trim()}',
        type: NotifType.error);
    _changed();
    return const Result.ok('Claim rejected. No KPI points awarded.');
  }

  // ---------------------------------------------------------- dashboards
  int facultyPoints(String faculty) =>
      db.members.where((u) => u.faculty == faculty).fold(0, (s, u) => s + personalPoints(u.id));

  int universityPoints() => db.faculties.keys.fold(0, (s, f) => s + facultyPoints(f));

  int universityTarget() => db.faculties.values.fold(0, (s, f) => s + f.kpiTarget);

  /// Faculty attainment vs target with threshold flag (REQ-305 / 306).
  List<FacultyAttainment> facultyAttainment() {
    final list = db.faculties.values.map((f) {
      final p = facultyPoints(f.code);
      final pct = f.kpiTarget <= 0 ? 100.0 : p * 100 / f.kpiTarget;
      return FacultyAttainment(
        code: f.code,
        name: f.name,
        points: p,
        target: f.kpiTarget,
        percent: pct,
        belowThreshold: pct < db.alertThreshold,
      );
    }).toList();
    list.sort((a, b) => b.percent.compareTo(a.percent));
    return list;
  }

  List<FacultyAttainment> underperforming() => facultyAttainment().where((f) => f.belowThreshold).toList();

  /// Points by category for one faculty or the whole university (REQ-305).
  List<KpiSlice> pointsByCategory({String? faculty}) {
    final map = <String, double>{};
    for (final u in db.members.where((u) => faculty == null || u.faculty == faculty)) {
      for (final s in personalBreakdown(u.id)) {
        final key = s.label.startsWith('Award') ? 'Award' : s.label;
        map[key] = (map[key] ?? 0) + s.value;
      }
    }
    return map.entries.map((e) => KpiSlice(e.key, e.value)).toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  /// Points earned per month over the last [months] months (REQ-305).
  List<KpiSlice> monthlyTrend({String? faculty, int months = 6, DateTime? now}) {
    final t = now ?? DateTime.now();
    bool inScope(String userId) => faculty == null || db.users[userId]?.faculty == faculty;
    final slices = <KpiSlice>[];
    for (var i = months - 1; i >= 0; i--) {
      final m = DateTime(t.year, t.month - i, 1);
      bool sameMonth(DateTime? d) => d != null && d.year == m.year && d.month == m.month;
      var total = 0;
      for (final a in db.achievements) {
        if (a.status == ClaimStatus.verified && inScope(a.userId) && sameMonth(a.decidedAt)) total += points(a);
      }
      for (final c in db.companies.where((c) => c.status == CompanyStatus.ssmRegistered)) {
        if (!sameMonth(c.dateOf(CompanyStatus.ssmRegistered))) continue;
        final people = {c.ownerId, ...c.partners.map((p) => p.matric)}.where((id) => db.users.containsKey(id) && inScope(id));
        total += people.length * companyPoints;
      }
      slices.add(KpiSlice(shortMonth(m.month), total.toDouble(), monthLabel(m.year, m.month)));
    }
    return slices;
  }

  /// Top contributors in a faculty.
  List<(AppUser, int)> topContributors(String faculty, {int limit = 5}) {
    final list = db.members.where((u) => u.faculty == faculty).map((u) => (u, personalPoints(u.id))).where((e) => e.$2 > 0).toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
    return list.take(limit).toList();
  }

  /// Faculties below this attainment % are flagged (REQ-306).
  int get alertThreshold => db.alertThreshold;

  /// Most recently verified achievements across the university.
  List<Achievement> recentVerified({int limit = 5}) => (db.achievements
          .where((a) => a.status == ClaimStatus.verified)
          .toList()
        ..sort((x, y) => (y.decidedAt ?? y.submittedAt).compareTo(x.decidedAt ?? x.submittedAt)))
      .take(limit)
      .toList();

  // ------------------------------------------------- targets and alerts
  /// SAMS-REQ-306
  Result saveTargets(String adminId, Map<String, int> targets, int threshold) {
    if (db.users[adminId]?.role != UserRole.admin) {
      return const Result.fail('Only the PUPUK Administrator can set KPI targets.');
    }
    if (threshold < 1 || threshold > 100) return const Result.fail('Threshold must be between 1 and 100%.');
    for (final e in targets.entries) {
      if (e.value <= 0) return Result.fail('Target for ${e.key} must be more than 0.');
    }
    targets.forEach((code, value) => db.faculties[code]?.kpiTarget = value);
    db.alertThreshold = threshold;
    _changed();
    final below = underperforming().length;
    return Result.ok('Targets saved. $below faculty(ies) below $threshold%.');
  }

  /// SAMS-REQ-307
  Result sendAlert(String adminId, String faculty) {
    if (db.users[adminId]?.role != UserRole.admin) return const Result.fail('Only the PUPUK Administrator can send alerts.');
    final f = facultyAttainment().where((x) => x.code == faculty).firstOrNull;
    if (f == null) return const Result.fail('Faculty not found.');
    final coordinators = db.coordinatorsOf(faculty).toList();
    if (coordinators.isEmpty) return Result.fail('${f.code} has no active Faculty Coordinator.');
    for (final c in coordinators) {
      notifier.send(c.id, 'KPI alert: ${f.code} below threshold',
          '${f.code} is at ${f.percent.toStringAsFixed(0)}% of its KPI target (${f.points}/${f.target} points), '
          'below the ${db.alertThreshold}% threshold. Please follow up with your students.',
          type: NotifType.warning);
    }
    return Result.ok('Alert sent to ${coordinators.length} coordinator(s) of ${f.code}.');
  }

  Result alertAllUnderperforming(String adminId) {
    final list = underperforming();
    if (list.isEmpty) return const Result.fail('No faculty is below the threshold.');
    var sent = 0;
    for (final f in list) {
      if (sendAlert(adminId, f.code).ok) sent++;
    }
    return Result.ok('Alerts sent to $sent of ${list.length} faculty(ies).');
  }
}
