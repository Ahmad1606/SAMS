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
  String? _saveError;
  StreamSubscription<List<Competition>>? _competitionSub;
  StreamSubscription<List<CompetitionEntry>>? _entrySub;

  /// How long to wait for Firestore to confirm a save.
  static const saveTimeout = Duration(seconds: 15);

  // Limits shared with firestore.rules (fix: app checks = database checks).
  static const maxNameLength = 150;
  static const maxDescriptionLength = 5000;
  static const maxTags = 20;
  static const maxTeamNameLength = 100;
  static const maxTeamSize = 5;

  CompetitionController(this.db, this.notifier, this._changed, {this.repository, String? initialError})
      : _syncState = initialError != null ? SyncState.error : SyncState.offline,
        _syncError = initialError;

  SyncState get syncState => _syncState;

  /// Connection problem (Firebase not set up, rules blocking reads, ...).
  String? get syncError => _syncError;

  /// Last save that Firestore refused. Stays visible until dismissed or
  /// until the next successful save.
  String? get saveError => _saveError;

  bool get isCloud => repository != null;

  // ------------------------------------------------------------- sync
  /// Uploads the demo competitions if the database is empty, then listens
  /// to Firestore so the local lists always mirror the database.
  /// Safe to call again (the "Retry" button on the status banner).
  Future<void> connect() async {
    final repo = repository;
    if (repo == null) return;
    await _competitionSub?.cancel();
    await _entrySub?.cancel();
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

  void clearSaveError() {
    _saveError = null;
    _changed();
  }

  void _setSync(SyncState state, [String? error]) {
    _syncState = state;
    _syncError = error;
    _changed();
  }

  /// Saves to Firestore and WAITS for the answer, so the user is only told
  /// "saved" when the database really accepted it. Returns an error message,
  /// or null on success (or when running offline on demo data).
  Future<String?> _save(Future<void> Function(CompetitionRepository repo) write) async {
    final repo = repository;
    if (repo == null) return null;
    try {
      await write(repo).timeout(saveTimeout);
      if (_saveError != null) {
        _saveError = null;
        _changed();
      }
      return null;
    } on TimeoutException {
      _saveError = 'Firestore did not answer in time. Check your internet connection and try again.';
    } catch (e) {
      _saveError = 'Firestore refused the save: $e';
    }
    _changed();
    return _saveError;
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
  /// The interest part is the share of the competition's tags that the user
  /// is interested in (e.g. 3 of 5 tags = 60%).
  Recommendation match(Competition c, {required Set<String> interests, required List<Project> projects}) {
    final tags = c.tags.toSet();
    final interestHits = tags.intersection(interests);
    final interestScore = tags.isEmpty ? 0.0 : interestHits.length / tags.length;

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

  /// The team [userId] belongs to in a competition (as leader or member).
  CompetitionEntry? entryOf(String userId, String competitionId) =>
      entriesOfUser(userId).where((e) => e.competitionId == competitionId).firstOrNull;

  /// Only the team leader can change or withdraw an entry, and only while
  /// the competition is still accepting entries.
  bool canEditEntry(CompetitionEntry e, String userId, {DateTime? now}) {
    final c = db.competitionById(e.competitionId);
    return c != null && e.isLeader(userId) && isOpen(c, now: now);
  }

  /// Faculty Coordinator monitoring: teams with at least one person
  /// (leader or member) from the faculty.
  List<CompetitionEntry> entriesOfFaculty(String faculty, String competitionId) => entriesFor(competitionId)
      .where((e) => [e.userId, ...e.members].any((id) => db.users[id]?.faculty == faculty))
      .toList();

  // ------------------------------------------------------------ admin
  /// UC-200 A1: validation of competition information.
  /// [isNew] also requires the entry deadline to be today or later.
  String? validate(CompetitionDraft d, {bool isNew = false, DateTime? now}) {
    final name = d.name.trim();
    final description = d.description.trim();
    if (name.isEmpty) return 'Competition name is required.';
    if (name.length > maxNameLength) return 'Competition name must be at most $maxNameLength characters.';
    if (d.organizer.trim().isEmpty) return 'Organizer is required.';
    if (description.isEmpty) return 'Description is required.';
    if (description.length > maxDescriptionLength) {
      return 'Description must be at most $maxDescriptionLength characters.';
    }
    if (d.entryDeadline == null) return 'Entry deadline is required.';
    if (d.eventDate == null) return 'Event date is required.';
    if (isNew) {
      final t = now ?? DateTime.now();
      final today = DateTime(t.year, t.month, t.day);
      final deadline = DateTime(d.entryDeadline!.year, d.entryDeadline!.month, d.entryDeadline!.day);
      if (deadline.isBefore(today)) return 'Entry deadline cannot be in the past.';
    }
    if (d.eventDate!.isBefore(d.entryDeadline!)) return 'Event date cannot be before the entry deadline.';
    if (d.tags.isEmpty) return 'Add at least one tag so the competition can be recommended.';
    if (d.tags.length > maxTags) return 'Use at most $maxTags tags.';
    if (d.prize.trim().isEmpty) return 'Prize / reward is required.';
    return null;
  }

  /// SAMS-REQ-201 / 204. Waits for Firestore before reporting success.
  Future<Result> create(String adminId, CompetitionDraft d) async {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can create competitions.');
    final error = validate(d, isNew: true);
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
    final saveError = await _save((r) => r.saveCompetition(c));
    if (saveError != null) return Result.fail(saveError);
    if (db.competitionById(c.id) == null) db.competitions.add(c); // the live snapshot may have added it already
    _notifyMatches(c);
    _changed();
    return Result.ok(c.id);
  }

  /// SAMS-REQ-203 (UC-200 A4). On a failed save the old values are restored.
  Future<Result> update(String adminId, String competitionId, CompetitionDraft d) async {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can update competitions.');
    final c = db.competitionById(competitionId);
    if (c == null) return const Result.fail('Competition not found.');
    final error = validate(d);
    if (error != null) return Result.fail(error);
    final before = CompetitionDraft.from(c);
    final beforeUpdated = c.updatedAt;
    _apply(c, d);
    c.updatedAt = DateTime.now();
    final saveError = await _save((r) => r.saveCompetition(c));
    if (saveError != null) {
      _apply(c, before);
      c.updatedAt = beforeUpdated;
      _changed();
      return Result.fail(saveError);
    }
    _changed();
    return const Result.ok('Competition updated.');
  }

  Future<Result> setEntriesClosed(String adminId, String competitionId, bool closed) async {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can change entries.');
    final c = db.competitionById(competitionId);
    if (c == null) return const Result.fail('Competition not found.');
    final beforeClosed = c.entriesClosed;
    final beforeUpdated = c.updatedAt;
    c
      ..entriesClosed = closed
      ..updatedAt = DateTime.now();
    final saveError = await _save((r) => r.saveCompetition(c));
    if (saveError != null) {
      c
        ..entriesClosed = beforeClosed
        ..updatedAt = beforeUpdated;
      _changed();
      return Result.fail(saveError);
    }
    _changed();
    return Result.ok(closed ? 'Entries closed.' : 'Entries reopened.');
  }

  void _apply(Competition c, CompetitionDraft d) => c
    ..name = d.name.trim()
    ..organizer = d.organizer.trim()
    ..description = d.description.trim()
    ..level = d.level
    ..entryDeadline = d.entryDeadline!
    ..eventDate = d.eventDate!
    ..tags = [...d.tags]
    ..prize = d.prize.trim()
    ..eligibility = d.eligibility
    ..faculties = [...d.faculties];

  // ------------------------------------------------------ registration
  /// Checks the team before anything is saved. Returns an error or null.
  /// [ignoreEntryId] is the team being edited, so its own members are not
  /// reported as "already registered".
  String? validateTeam(String leaderId, Competition c, List<String> memberIds, {String? ignoreEntryId}) {
    if (memberIds.length + 1 > maxTeamSize) return 'A team can have at most $maxTeamSize people (including the leader).';
    for (final id in memberIds) {
      final m = db.users[id];
      if (m == null || !m.active) return 'Unknown matric / staff number: $id.';
      if (!m.isMember) return '$id is not a student or staff member.';
      if (!isEligible(c, m)) return '${m.name} ($id) is not eligible for this competition.';
      final other = entryOf(id, c.id);
      if (other != null && other.id != ignoreEntryId) {
        return '${m.name} ($id) is already registered in another team for this competition.';
      }
    }
    return null;
  }

  /// Matric / staff numbers typed by the user: trimmed, upper case, no
  /// blanks, no duplicates and without the leader.
  static List<String> cleanMembers(String leaderId, List<String> raw) =>
      raw.map((m) => m.trim().toUpperCase()).where((m) => m.isNotEmpty && m != leaderId).toSet().toList();

  /// Wireframe "Student or Staff submit registration on the competition".
  /// The person who registers becomes the team leader. Only reports success
  /// (and notifies teammates) after Firestore accepts it.
  Future<Result> register(String userId, String competitionId,
      {required String teamName, List<String> members = const []}) async {
    final u = db.users[userId];
    final c = db.competitionById(competitionId);
    if (u == null || c == null) return const Result.fail('Competition not found.');
    if (!u.isMember) return const Result.fail('Only students and staff can register for competitions.');
    if (!isOpen(c)) return const Result.fail('Entries for this competition are closed.');
    if (!isEligible(c, u)) return const Result.fail('You are not eligible for this competition.');
    if (hasJoined(userId, competitionId)) return const Result.fail('You have already registered for this competition.');
    if (teamName.trim().isEmpty) return const Result.fail('Team name is required.');
    if (teamName.trim().length > maxTeamNameLength) {
      return const Result.fail('Team name must be at most $maxTeamNameLength characters.');
    }
    final cleaned = cleanMembers(userId, members);
    final teamError = validateTeam(userId, c, cleaned);
    if (teamError != null) return Result.fail(teamError);

    final entry = CompetitionEntry(
      id: entryDocId(competitionId, userId),
      competitionId: competitionId,
      userId: userId,
      teamName: teamName.trim(),
      members: cleaned,
      registeredAt: DateTime.now(),
    );
    final saveError = await _save((r) => r.createEntry(entry));
    if (saveError != null) return Result.fail('Registration was not saved. $saveError');
    if (!db.entries.any((e) => e.id == entry.id)) db.entries.add(entry); // snapshot may have added it already

    notifier.send(userId, 'Registration confirmed', 'Team ${entry.teamName} is registered for ${c.name}.',
        type: NotifType.success);
    for (final m in cleaned) {
      notifier.send(m, 'Added to a team', '${u.name} added you to team ${entry.teamName} for ${c.name}.');
    }
    return const Result.ok('Registration confirmed.');
  }

  /// The leader changes the team name or adds / removes members before the
  /// entry deadline. Members are told when they are added or removed.
  Future<Result> updateEntry(String userId, String competitionId,
      {required String teamName, List<String> members = const []}) async {
    final u = db.users[userId];
    final c = db.competitionById(competitionId);
    final e = entryOf(userId, competitionId);
    if (u == null || c == null || e == null) return const Result.fail('Registration not found.');
    if (!e.isLeader(userId)) return const Result.fail('Only the team leader can change the team.');
    if (!isOpen(c)) return const Result.fail('Entries are closed, so the team can no longer be changed.');
    if (teamName.trim().isEmpty) return const Result.fail('Team name is required.');
    if (teamName.trim().length > maxTeamNameLength) {
      return const Result.fail('Team name must be at most $maxTeamNameLength characters.');
    }
    final cleaned = cleanMembers(userId, members);
    final teamError = validateTeam(userId, c, cleaned, ignoreEntryId: e.id);
    if (teamError != null) return Result.fail(teamError);

    final updated = e.copyWith(teamName: teamName.trim(), members: cleaned, updatedAt: DateTime.now());
    final saveError = await _save((r) => r.updateEntry(updated));
    if (saveError != null) return Result.fail('Changes were not saved. $saveError');
    final i = db.entries.indexWhere((x) => x.id == e.id);
    if (i >= 0) db.entries[i] = updated;
    _changed();

    final added = cleaned.where((m) => !e.members.contains(m));
    final removed = e.members.where((m) => !cleaned.contains(m));
    for (final m in added) {
      notifier.send(m, 'Added to a team', '${u.name} added you to team ${updated.teamName} for ${c.name}.');
    }
    for (final m in removed) {
      notifier.send(m, 'Removed from a team', '${u.name} removed you from team ${e.teamName} for ${c.name}.',
          type: NotifType.warning);
    }
    for (final m in cleaned.where((m) => e.members.contains(m))) {
      if (updated.teamName != e.teamName) {
        notifier.send(m, 'Team updated', 'Your team for ${c.name} is now called ${updated.teamName}.');
      }
    }
    return const Result.ok('Team updated.');
  }

  /// The leader cancels the whole registration before the entry deadline.
  Future<Result> withdraw(String userId, String competitionId) async {
    final u = db.users[userId];
    final c = db.competitionById(competitionId);
    final e = entryOf(userId, competitionId);
    if (u == null || c == null || e == null) return const Result.fail('Registration not found.');
    if (!e.isLeader(userId)) return const Result.fail('Only the team leader can withdraw the team.');
    if (!isOpen(c)) return const Result.fail('Entries are closed, so the team can no longer withdraw.');

    final saveError = await _save((r) => r.deleteEntry(e.id));
    if (saveError != null) return Result.fail('Withdrawal was not saved. $saveError');
    db.entries.removeWhere((x) => x.id == e.id);
    _changed();

    for (final m in e.members) {
      notifier.send(m, 'Team withdrawn', '${u.name} withdrew team ${e.teamName} from ${c.name}.',
          type: NotifType.warning);
    }
    return const Result.ok('Your team has been withdrawn.');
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
