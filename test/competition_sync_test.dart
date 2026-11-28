// Tests for the Firebase sync of the Manage Entrepreneurship Competition
// module (SAMS-UC-200), using an in-memory fake instead of real Firestore.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sams/model/repository/competition_repository.dart';
import 'package:sams/model/repository/data_store.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/competition_controller.dart';
import 'package:sams/controller/notification_controller.dart';

class FakeCompetitionRepository implements CompetitionRepository {
  final competitions = <String, Competition>{};
  final entries = <String, CompetitionEntry>{};
  final _competitionStream = StreamController<List<Competition>>.broadcast();
  final _entryStream = StreamController<List<CompetitionEntry>>.broadcast();
  int _id = 0;
  bool failWrites = false;
  bool failSeed = false;

  void _emit() {
    _competitionStream.add(competitions.values.toList());
    _entryStream.add(entries.values.toList());
  }

  @override
  String get label => 'Fake';

  @override
  String newCompetitionId() => 'fake${_id++}';

  @override
  Stream<List<Competition>> watchCompetitions() async* {
    yield competitions.values.toList();
    yield* _competitionStream.stream;
  }

  @override
  Stream<List<CompetitionEntry>> watchEntries() async* {
    yield entries.values.toList();
    yield* _entryStream.stream;
  }

  @override
  Future<void> saveCompetition(Competition c) async {
    if (failWrites) throw Exception('offline');
    competitions[c.id] = c;
    _emit();
  }

  @override
  Future<void> createEntry(CompetitionEntry e) async {
    if (failWrites) throw Exception('offline');
    final id = entryDocId(e.competitionId, e.userId);
    if (entries.containsKey(id)) throw Exception('permission-denied');
    entries[id] = e;
    _emit();
  }

  @override
  Future<void> updateEntry(CompetitionEntry e) async {
    if (failWrites) throw Exception('offline');
    if (!entries.containsKey(e.id)) throw Exception('not-found');
    entries[e.id] = e;
    _emit();
  }

  @override
  Future<void> deleteEntry(String id) async {
    if (failWrites) throw Exception('offline');
    entries.remove(id);
    _emit();
  }

  @override
  Future<bool> seedIfEmpty(List<Competition> cs, List<CompetitionEntry> es) async {
    if (failSeed) throw Exception('permission-denied');
    if (competitions.isNotEmpty) return false;
    for (final c in cs) {
      competitions[c.id] = c;
    }
    for (final e in es) {
      entries[entryDocId(e.competitionId, e.userId)] = e;
    }
    return true;
  }
}

CompetitionDraft _draft() => CompetitionDraft()
  ..name = 'Firebase Cup'
  ..description = 'Test'
  ..entryDeadline = DateTime.now().add(const Duration(days: 20))
  ..eventDate = DateTime.now().add(const Duration(days: 30))
  ..tags = ['Food']
  ..prize = 'RM500';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late DataStore db;
  late FakeCompetitionRepository repo;
  late CompetitionController svc;
  late NotificationController notes;

  setUp(() {
    db = DataStore.seeded();
    repo = FakeCompetitionRepository();
    notes = NotificationController(db, () {});
    svc = CompetitionController(db, notes, () {}, repository: repo);
  });

  test('connect() seeds an empty database and goes online', () async {
    final seeded = db.competitions.length;
    await svc.connect();
    await _settle();
    expect(repo.competitions.length, seeded);
    expect(svc.syncState, SyncState.online);
  });

  test('connect() loads competitions that already exist in the database', () async {
    final existing = db.competitions.first;
    repo.competitions['remote1'] = Competition(
      id: 'remote1', name: 'Remote Cup', organizer: 'X', description: 'From Firestore',
      level: EventLevel.state, entryDeadline: existing.entryDeadline, eventDate: existing.eventDate,
      tags: ['Food'], prize: 'RM1', eligibility: Eligibility.both, createdAt: DateTime.now(),
    );
    await svc.connect();
    await _settle();
    expect(db.competitions.map((c) => c.name), ['Remote Cup']);
  });

  test('REQ-201 create is saved to the database', () async {
    await svc.connect();
    final r = await svc.create('A0001', _draft());
    expect(r.ok, isTrue);
    expect(repo.competitions[r.message]?.name, 'Firebase Cup');
  });

  test('REQ-203 update and close entries are saved', () async {
    await svc.connect();
    await _settle();
    final c = db.competitions.firstWhere((x) => x.name == 'Pitch@UMPSA Student Venture Day');
    expect((await svc.update('A0001', c.id, CompetitionDraft.from(c)..prize = 'RM9,999')).ok, isTrue);
    expect((await svc.setEntriesClosed('A0001', c.id, true)).ok, isTrue);
    expect(repo.competitions[c.id]!.prize, 'RM9,999');
    expect(repo.competitions[c.id]!.entriesClosed, isTrue);
  });

  test('Team registration is saved with id competitionId_userId', () async {
    await svc.connect();
    await _settle();
    final c = db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
    expect((await svc.register('CB23002', c.id, teamName: 'Kuih')).ok, isTrue);
    expect(repo.entries.containsKey('${c.id}_CB23002'), isTrue);
    expect((await svc.register('CB23002', c.id, teamName: 'Kuih')).ok, isFalse);
  });

  test('Registration refused by Firestore is NOT reported as confirmed', () async {
    await svc.connect();
    await _settle();
    final c = db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
    repo.failWrites = true;
    final r = await svc.register('CB23002', c.id, teamName: 'Kuih', members: ['CB23001']);
    expect(r.ok, isFalse);
    expect(r.message, contains('not saved'));
    expect(svc.hasJoined('CB23002', c.id), isFalse);
    expect(notes.forUser('CB23002').any((n) => n.title == 'Registration confirmed'), isFalse);
    expect(notes.forUser('CB23001').any((n) => n.title == 'Added to a team'), isFalse);
  });

  test('A refused update is rolled back', () async {
    await svc.connect();
    await _settle();
    final c = db.competitions.firstWhere((x) => x.name == 'Pitch@UMPSA Student Venture Day');
    final oldPrize = c.prize;
    repo.failWrites = true;
    expect((await svc.update('A0001', c.id, CompetitionDraft.from(c)..prize = 'RM1')).ok, isFalse);
    expect(c.prize, oldPrize);
    expect((await svc.setEntriesClosed('A0001', c.id, true)).ok, isFalse);
    expect(c.entriesClosed, isFalse);
  });

  test('A save error stays visible until the next successful save', () async {
    await svc.connect();
    await _settle();
    repo.failWrites = true;
    expect((await svc.create('A0001', _draft())).ok, isFalse);
    expect(svc.saveError, contains('refused'));
    await _settle(); // live updates must not hide it
    expect(svc.saveError, isNotNull);
    repo.failWrites = false;
    expect((await svc.create('A0001', _draft()..name = 'Second Cup')).ok, isTrue);
    expect(svc.saveError, isNull);
  });

  test('Retry: connect() can be called again after a failed connection', () async {
    repo.failSeed = true;
    await svc.connect();
    expect(svc.syncState, SyncState.error);
    repo.failSeed = false;
    await svc.connect();
    await _settle();
    expect(svc.syncState, SyncState.online);
  });

  test('Leader edits and withdraws; changes are saved to the database', () async {
    await svc.connect();
    await _settle();
    final c = db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
    expect((await svc.register('CB23002', c.id, teamName: 'Kuih', members: ['CB23001'])).ok, isTrue);
    final id = '${c.id}_CB23002';

    expect((await svc.updateEntry('CB23002', c.id, teamName: 'Kuih Raya', members: ['CB23050'])).ok, isTrue);
    expect(repo.entries[id]!.teamName, 'Kuih Raya');
    expect(repo.entries[id]!.members, ['CB23050']);
    expect(repo.entries[id]!.updatedAt, isNotNull);

    expect((await svc.withdraw('CB23002', c.id)).ok, isTrue);
    expect(repo.entries.containsKey(id), isFalse);
    await _settle();
    expect(svc.hasJoined('CB23002', c.id), isFalse);
  });

  test('A refused edit or withdrawal leaves the team unchanged', () async {
    await svc.connect();
    await _settle();
    final c = db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
    await svc.register('CB23002', c.id, teamName: 'Kuih', members: ['CB23001']);
    repo.failWrites = true;
    final r = await svc.updateEntry('CB23002', c.id, teamName: 'Other', members: []);
    expect(r.ok, isFalse);
    expect(r.message, contains('not saved'));
    expect(svc.entryOf('CB23002', c.id)!.teamName, 'Kuih');
    expect(notes.forUser('CB23001').any((n) => n.title == 'Removed from a team'), isFalse);
    expect((await svc.withdraw('CB23002', c.id)).ok, isFalse);
    expect(svc.hasJoined('CB23002', c.id), isTrue);
  });

  test('Without a repository the module runs offline', () async {
    final offline = CompetitionController(db, NotificationController(db, () {}), () {});
    expect(offline.syncState, SyncState.offline);
    expect((await offline.create('A0001', _draft())).ok, isTrue);
  });
}
