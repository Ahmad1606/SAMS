import 'dart:async';

import 'package:sams/core/config.dart';
import 'package:sams/core/result.dart';
import 'package:sams/model/repository/competition_repository.dart';
import 'package:sams/model/repository/data_store.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/notification_controller.dart';

/// Where competition data currently comes from.
enum SyncState {
  /// No database configured: demo data kept in memory only.
  offline,

  /// Connecting to Firebase / loading the first snapshot.
  connecting,

  /// Live: data is read from and written to Cloud Firestore.
  online,

  /// Firebase reported an error (see [CompetitionController.syncError]).
  error,
}

/// Manage Entrepreneurship Competition (SAMS-UC-200, REQ-201..209).
///
/// Business rules live here. When a [CompetitionRepository] is given, every
/// change is also saved to Cloud Firestore and the lists are kept in sync with
/// the database in real time, so all users see the same competitions.
class CompetitionController {
  final DataStore db;
  final NotificationController notifier;
  final void Function() _changed;
  final CompetitionRepository? repository;

  SyncState _syncState;
  String? _syncError;
  StreamSubscription<List<Competition>>? _competitionSub;
  StreamSubscription<List<CompetitionEntry>>? _entrySub;

  CompetitionController(this.db, this.notifier, this._changed, {this.repository, String? initialError})
      : _syncState = initialError != null ? SyncState.error : SyncState.offline,
        _syncError = initialError;

  SyncState get syncState => _syncState;
  String? get syncError => _syncError;
  bool get isCloud => repository != null;

  // ------------------------------------------------------------- sync
  /// Uploads the demo competitions if the database is empty, then listens
  /// to Firestore so the local lists always mirror the database.
  Future<void> connect() async {
    final repo = repository;
    if (repo == null) return;
    _setSync(SyncState.connecting);
    try {
      await repo.seedIfEmpty([...db.competitions], [...db.entries]);
    } catch (e) {
      _setSync(SyncState.error, '$e');
      return;
    }
    _competitionSub = repo.watchCompetitions().listen((list) {
      db.competitions
        ..clear()
        ..addAll(list);
      _setSync(SyncState.online);
    }, onError: (Object e) => _setSync(SyncState.error, 'Firestore error: $e'));
    _entrySub = repo.watchEntries().listen((list) {
      db.entries
        ..clear()
        ..addAll(list);
      _changed();
    }, onError: (Object e) => _setSync(SyncState.error, 'Firestore error: $e'));
  }

  Future<void> dispose() async {
    await _competitionSub?.cancel();
    await _entrySub?.cancel();
  }

  void _setSync(SyncState state, [String? error]) {
    _syncState = state;
    _syncError = error;
    _changed();
  }

  /// Saves to Firestore in the background; a failure is shown in the UI.
  void _persist(Future<void> Function(CompetitionRepository repo) write) {
    final repo = repository;
    if (repo == null) return;
    write(repo).catchError((Object e) => _setSync(SyncState.error, 'Could not save to Firestore: $e'));
  }

  // ------------------------------------------------------- availability
  /// SAMS-REQ-209
  CompetitionAvailability availability(Competition c, {DateTime? now}) {
    final t = now ?? DateTime.now();
    final endOfDeadline = DateTime(c.entryDeadline.year, c.entryDeadline.month, c.entryDeadline.day, 23, 59, 59);
    if (c.entriesClosed || t.isAfter(endOfDeadline)) return CompetitionAvailability.closed;
    if (endOfDeadline.difference(t).inDays < AppConfig.closingSoonDays) return CompetitionAvailability.closingSoon;
    return CompetitionAvailability.open;
  }

  bool isOpen(Competition c, {DateTime? now}) => availability(c, now: now) != CompetitionAvailability.closed;

  /// Eligibility check by role and faculty (REQ-208).
  bool isEligible(Competition c, AppUser u) {
    final roleOk = switch (c.eligibility) {
      Eligibility.both => u.isMember,
      Eligibility.students => u.role == UserRole.student,
      Eligibility.staff => u.role == UserRole.staff,
    };
    return roleOk && (c.faculties.isEmpty || c.faculties.contains(u.faculty));
  }

  // ------------------------------------------------------------ queries
  /// SAMS-REQ-202 / 205: open first, then by deadline.
  List<Competition> all({DateTime? now}) {
    final list = [...db.competitions];
    list.sort((a, b) {
      final oa = isOpen(a, now: now) ? 0 : 1;
      final ob = isOpen(b, now: now) ? 0 : 1;
      if (oa != ob) return oa.compareTo(ob);
      return a.entryDeadline.compareTo(b.entryDeadline);
    });
    return list;
  }

  /// SAMS-REQ-207 / 208: recommendations from interests and project categories,
  /// considering eligibility and deadlines.
  List<Recommendation> recommendationsFor(AppUser u, {DateTime? now}) {
    final interests = u.interests.toSet();
    final result = <Recommendation>[];
    for (final c in db.competitions) {
      if (!isOpen(c, now: now) || !isEligible(c, u) || c.tags.isEmpty) continue;
      final r = match(c, interests: interests, projects: u.projects);
      if (r.matchPercent >= AppConfig.recommendMinMatch) result.add(r);
    }
    result.sort((a, b) {
      final m = b.matchPercent.compareTo(a.matchPercent);
      return m != 0 ? m : a.competition.entryDeadline.compareTo(b.competition.entryDeadline);
    });
    return result;
  }

  /// Match score: 60% weight on interests, 40% on the best-matching project.
  Recommendation match(Competition c, {required Set<String> interests, required List<Project> projects}) {
    final tags = c.tags.toSet();
    final interestHits = tags.intersection(interests);
    final interestScore = interests.isEmpty ? 0.0 : interestHits.length / (interests.length < tags.length ? interests.length : tags.length);

    Project? best;
    for (final p in projects) {
      if (tags.contains(p.category)) {
        best = p;
        break;
      }
    }
    final projectScore = best == null ? 0.0 : 1.0;
    final weighted = projects.isEmpty ? interestScore : interestScore * 0.6 + projectScore * 0.4;
    final matched = {...interestHits, if (best != null) best.category}.toList();
    return Recommendation(
      competition: c,
      matchPercent: (weighted.clamp(0.0, 1.0) * 100).round(),
      matchedTags: matched,
      projectName: best?.name,
    );
  }

  /// Admin detail page: student projects that match a competition (>= 60%).
  List<(AppUser, Project, int)> matchingProjects(Competition c) {
    final out = <(AppUser, Project, int)>[];
    for (final u in db.members) {
      if (!isEligible(c, u)) continue;
      for (final p in u.projects) {
        final r = match(c, interests: u.interests.toSet(), projects: [p]);
        if (c.tags.contains(p.category) && r.matchPercent >= AppConfig.notifyMatch) out.add((u, p, r.matchPercent));
      }
    }
    out.sort((a, b) => b.$3.compareTo(a.$3));
    return out;
  }

  List<CompetitionEntry> entriesFor(String competitionId) =>
      db.entries.where((e) => e.competitionId == competitionId).toList();

  List<CompetitionEntry> entriesOfUser(String userId) =>
      db.entries.where((e) => e.userId == userId || e.members.contains(userId)).toList();

  bool hasJoined(String userId, String competitionId) =>
      entriesOfUser(userId).any((e) => e.competitionId == competitionId);

  /// Faculty Coordinator monitoring: entries by members of the faculty.
  List<CompetitionEntry> entriesOfFaculty(String faculty, String competitionId) => entriesFor(competitionId)
      .where((e) => db.users[e.userId]?.faculty == faculty)
      .toList();

  // ------------------------------------------------------------ admin
  /// UC-200 A1: validation of competition information.
  String? validate(CompetitionDraft d) {
    if (d.name.trim().isEmpty) return 'Competition name is required.';
    if (d.organizer.trim().isEmpty) return 'Organizer is required.';
    if (d.description.trim().isEmpty) return 'Description is required.';
    if (d.entryDeadline == null) return 'Entry deadline is required.';
    if (d.eventDate == null) return 'Event date is required.';
    if (d.eventDate!.isBefore(d.entryDeadline!)) return 'Event date cannot be before the entry deadline.';
    if (d.tags.isEmpty) return 'Add at least one tag so the competition can be recommended.';
    if (d.prize.trim().isEmpty) return 'Prize / reward is required.';
    return null;
  }

  /// SAMS-REQ-201 / 204
  Result create(String adminId, CompetitionDraft d) {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can create competitions.');
    final error = validate(d);
    if (error != null) return Result.fail(error);
    final now = DateTime.now();
    final c = Competition(
      id: repository?.newCompetitionId() ?? db.nextId('CP'),
      name: d.name.trim(),
      organizer: d.organizer.trim(),
      description: d.description.trim(),
      level: d.level,
      entryDeadline: d.entryDeadline!,
      eventDate: d.eventDate!,
      tags: [...d.tags],
      prize: d.prize.trim(),
      eligibility: d.eligibility,
      faculties: [...d.faculties],
      createdAt: now,
    );
    db.competitions.add(c);
    _persist((r) => r.saveCompetition(c));
    _notifyMatches(c);
    _changed();
    return Result.ok(c.id);
  }

  /// SAMS-REQ-203 (UC-200 A4)
  Result update(String adminId, String competitionId, CompetitionDraft d) {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can update competitions.');
    final c = db.competitionById(competitionId);
    if (c == null) return const Result.fail('Competition not found.');
    final error = validate(d);
    if (error != null) return Result.fail(error);
    c
      ..name = d.name.trim()
      ..organizer = d.organizer.trim()
      ..description = d.description.trim()
      ..level = d.level
      ..entryDeadline = d.entryDeadline!
      ..eventDate = d.eventDate!
      ..tags = [...d.tags]
      ..prize = d.prize.trim()
      ..eligibility = d.eligibility
      ..faculties = [...d.faculties]
      ..updatedAt = DateTime.now();
    _persist((r) => r.saveCompetition(c));
    _changed();
    return const Result.ok('Competition updated.');
  }

  Result setEntriesClosed(String adminId, String competitionId, bool closed) {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can change entries.');
    final c = db.competitionById(competitionId);
    if (c == null) return const Result.fail('Competition not found.');
    c
      ..entriesClosed = closed
      ..updatedAt = DateTime.now();
    _persist((r) => r.saveCompetition(c));
    _changed();
    return Result.ok(closed ? 'Entries closed.' : 'Entries reopened.');
  }

  // ------------------------------------------------------ registration
  /// Wireframe "Student or Staff submit registration on the competition".
  Result register(String userId, String competitionId,
      {required String teamName, String? projectId, List<String> members = const []}) {
    final u = db.users[userId];
    final c = db.competitionById(competitionId);
    if (u == null || c == null) return const Result.fail('Competition not found.');
    if (!u.isMember) return const Result.fail('Only students and staff can register for competitions.');
    if (!isOpen(c)) return const Result.fail('Entries for this competition are closed.');
    if (!isEligible(c, u)) return const Result.fail('You are not eligible for this competition.');
    if (hasJoined(userId, competitionId)) return const Result.fail('You have already registered for this competition.');
    if (teamName.trim().isEmpty) return const Result.fail('Team name is required.');
    final cleaned = members.map((m) => m.trim().toUpperCase()).where((m) => m.isNotEmpty && m != userId).toSet().toList();
    final entry = CompetitionEntry(
      id: entryDocId(competitionId, userId),
      competitionId: competitionId,
      userId: userId,
      projectId: projectId,
      teamName: teamName.trim(),
      members: cleaned,
      registeredAt: DateTime.now(),
    );
    db.entries.add(entry);
    _persist((r) => r.createEntry(entry));
    notifier.send(userId, 'Registration confirmed', 'Team ${teamName.trim()} is registered for ${c.name}.',
        type: NotifType.success);
    for (final m in cleaned) {
      notifier.send(m, 'Added to a team', '${u.name} added you to team ${teamName.trim()} for ${c.name}.');
    }
    return const Result.ok('Registration confirmed.');
  }

  bool _isAdmin(String id) => db.users[id]?.role == UserRole.admin;

  /// SRS 1.3: notify users when a competition is recommended to them.
  void _notifyMatches(Competition c) {
    for (final u in db.members.where((u) => u.active)) {
      if (!isEligible(c, u)) continue;
      final r = match(c, interests: u.interests.toSet(), projects: u.projects);
      if (r.matchPercent >= AppConfig.notifyMatch) {
        notifier.send(u.id, 'Recommended competition',
            '${c.name} is a ${r.matchPercent}% match for your interests${r.projectName == null ? '' : ' and project ${r.projectName}'}.');
      }
    }
  }
}
