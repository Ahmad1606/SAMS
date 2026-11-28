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
  Future<bool> seedIfEmpty(List<Competition> cs, List<CompetitionEntry> es) async {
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

  setUp(() {
    db = DataStore.seeded();
    repo = FakeCompetitionRepository();
    svc = CompetitionController(db, NotificationController(db, () {}), () {}, repository: repo);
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
    final r = svc.create('A0001', _draft());
    expect(r.ok, isTrue);
    await _settle();
    expect(repo.competitions[r.message]?.name, 'Firebase Cup');
  });

  test('REQ-203 update and close entries are saved', () async {
    await svc.connect();
    await _settle();
    final c = db.competitions.firstWhere((x) => x.name == 'Pitch@UMPSA Student Venture Day');
    svc.update('A0001', c.id, CompetitionDraft.from(c)..prize = 'RM9,999');
    svc.setEntriesClosed('A0001', c.id, true);
    await _settle();
    expect(repo.competitions[c.id]!.prize, 'RM9,999');
    expect(repo.competitions[c.id]!.entriesClosed, isTrue);
  });

  test('Team registration is saved with id competitionId_userId', () async {
    await svc.connect();
    await _settle();
    final c = db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
    expect(svc.register('CB23002', c.id, teamName: 'Kuih').ok, isTrue);
    await _settle();
    expect(repo.entries.containsKey('${c.id}_CB23002'), isTrue);
    expect(svc.register('CB23002', c.id, teamName: 'Kuih').ok, isFalse);
  });

  test('A failed write is reported in syncError', () async {
    await svc.connect();
    await _settle();
    repo.failWrites = true;
    svc.create('A0001', _draft());
    await _settle();
    expect(svc.syncState, SyncState.error);
    expect(svc.syncError, contains('Could not save'));
  });

  test('Without a repository the module runs offline', () {
    final offline = CompetitionController(db, NotificationController(db, () {}), () {});
    expect(offline.syncState, SyncState.offline);
    expect(offline.create('A0001', _draft()).ok, isTrue);
  });
}
