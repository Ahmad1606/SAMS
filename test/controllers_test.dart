// Unit tests for SAMS business rules. Test names reference the SRS
// requirement IDs so they can be traced into the STD / STR documents.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sams/model/repository/data_store.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/bulletin_controller.dart';
import 'package:sams/controller/company_controller.dart';
import 'package:sams/controller/competition_controller.dart';
import 'package:sams/controller/kpi_controller.dart';
import 'package:sams/controller/notification_controller.dart';
import 'package:sams/controller/user_controller.dart';

class _Ctx {
  final DataStore db = DataStore.seeded();
  late final NotificationController notes = NotificationController(db, () {});
  late final UserController users = UserController(db, notes, () {});
  late final CompanyController companies = CompanyController(db, notes, () {});
  late final CompetitionController competitions = CompetitionController(db, notes, () {});
  late final KpiController kpi = KpiController(db, notes, () {});
  late final BulletinController bulletins = BulletinController(db, notes, () {});

  Company company(String name) => db.companies.firstWhere((c) => c.name == name);
}

final _file = Attachment(name: 'doc.pdf', size: 1024, bytes: Uint8List(4));

CompanyDraft _draft(String owner, String ownerName, {String name = 'Test Ventures'}) => CompanyDraft()
  ..name = name
  ..type = 'Sole proprietorship'
  ..category = 'Technology'
  ..nature = 'Apps'
  ..address = 'UMPSA Pekan'
  ..partners = [Partner(matric: owner, name: ownerName, share: 100, isOwner: true)]
  ..businessPlan = _file
  ..icCopy = _file
  ..declaration = true;

void main() {
  group('UC-100 User and Company Registration', () {
    test('REQ-101 login by role', () {
      final c = _Ctx();
      expect(c.users.login(UserRole.student, 'cb23001', 'pass123').ok, isTrue);
      expect(c.users.login(UserRole.admin, 'CB23001', 'pass123').ok, isFalse); // wrong role
      expect(c.users.login(UserRole.student, 'CB23001', 'bad').ok, isFalse);
    });

    test('REQ-113 deactivated account cannot log in', () {
      final c = _Ctx();
      expect(c.users.setActive('A0001', 'CB23002', false).ok, isTrue);
      expect(c.users.login(UserRole.student, 'CB23002', 'pass123').ok, isFalse);
      expect(c.users.setActive('CB23001', 'CB23002', true).ok, isFalse); // not admin
    });

    test('REQ-102 update interests and projects', () {
      final c = _Ctx();
      c.users.setInterests('CB23050', ['AI', 'Health']);
      c.users.saveProject('CB23050', name: 'MedBot', category: 'Health');
      expect(c.db.users['CB23050']!.interests, containsAll(['AI', 'Health']));
      expect(c.db.users['CB23050']!.projects.single.name, 'MedBot');
    });

    test('REQ-104 rejects empty field and duplicate business name', () {
      final c = _Ctx();
      expect(c.companies.validateDetails(_draft('CB23050', 'N')..nature = ''), isNotNull);
      expect(c.companies.validateDetails(_draft('CB23050', 'N', name: 'kampus kurier')), contains('already registered'));
    });

    test('REQ-105 shares must total 100%', () {
      final c = _Ctx();
      final d = _draft('CB23050', 'N')
        ..type = 'Partnership'
        ..partners = [
          Partner(matric: 'CB23050', name: 'N', share: 60, isOwner: true),
          Partner(matric: 'CB23002', name: 'S', share: 30),
        ];
      expect(c.companies.validatePartners(d), contains('100%'));
      d.partners[1].share = 40;
      expect(c.companies.validatePartners(d), isNull);
    });

    test('REQ-106 documents and declaration required', () {
      final c = _Ctx();
      expect(c.companies.validateDocuments(_draft('CB23050', 'N')..icCopy = null), isNotNull);
      expect(c.companies.validateDocuments(_draft('CB23050', 'N')..declaration = false), isNotNull);
    });

    test('Only students and staff can register a company', () {
      final c = _Ctx();
      expect(c.companies.submit('C1001', _draft('C1001', 'F')).ok, isFalse);
    });

    test('REQ-107..112 full flow to SSM registered', () {
      final c = _Ctx();
      final r = c.companies.submit('CB23050', _draft('CB23050', 'Nurul'));
      expect(r.ok, isTrue);
      final id = r.message;
      expect(c.db.companyById(id)!.status, CompanyStatus.submitted);
      expect(c.companies.startReview('CB23001', id).ok, isFalse); // not admin
      expect(c.companies.startReview('A0001', id).ok, isTrue);
      expect(c.companies.endorse('A0001', id).ok, isTrue);
      expect(c.companies.markSubmittedToSsm('A0001', id).ok, isTrue);
      expect(c.companies.confirmSsm('A0001', id, '12345').ok, isFalse); // A4
      expect(c.companies.confirmSsm('A0001', id, '202611223344').ok, isTrue);
      final co = c.db.companyById(id)!;
      expect(co.status, CompanyStatus.ssmRegistered);
      expect(co.ssmNumber, '202611223344');
      expect(co.history.length, 5); // date of each stage
      expect(c.notes.forUser('CB23050').any((n) => n.title == 'SSM registered'), isTrue); // REQ-108
    });

    test('REQ-111 / 109 return with remark then resubmit', () {
      final c = _Ctx();
      final co = c.company('SewaBuku Ventures'); // under review
      expect(c.companies.returnForRevision('A0001', co.id, ' ').ok, isFalse);
      expect(c.companies.returnForRevision('A0001', co.id, 'Upload clearer IC').ok, isTrue);
      expect(co.status, CompanyStatus.returned);
      final d = CompanyDraft.from(co)..declaration = true;
      expect(c.companies.resubmit('CB23001', co.id, d).ok, isTrue);
      expect(co.status, CompanyStatus.submitted);
    });

    test('REQ-110 search by name and status', () {
      final c = _Ctx();
      expect(c.companies.search(query: 'batik').single.name, 'Kraf Batik Online');
      expect(c.companies.search(status: CompanyStatus.ssmRegistered).length, 2);
    });

    test('REQ-114 coordinator sees faculty companies', () {
      final c = _Ctx();
      final names = c.companies.companiesInFaculty('FK').map((x) => x.name);
      expect(names, containsAll(['Kampus Kurier', 'SewaBuku Ventures', 'Kuih Siti Enterprise']));
      expect(names, isNot(contains('Kraf Batik Online')));
    });
  });

  group('UC-200 Entrepreneurship Competition', () {
    CompetitionDraft draft() => CompetitionDraft()
      ..name = 'Test Cup'
      ..description = 'desc'
      ..entryDeadline = DateTime.now().add(const Duration(days: 20))
      ..eventDate = DateTime.now().add(const Duration(days: 30))
      ..tags = ['Food']
      ..prize = 'RM1,000';

    test('REQ-201/204 create with validation (A1)', () async {
      final c = _Ctx();
      expect((await c.competitions.create('A0001', draft()..prize = '')).ok, isFalse);
      expect((await c.competitions.create('CB23001', draft())).ok, isFalse); // not admin
      expect((await c.competitions.create('A0001', draft())).ok, isTrue);
    });

    test('New competition cannot have a past deadline; old ones can still be edited', () async {
      final c = _Ctx();
      final past = draft()
        ..entryDeadline = DateTime.now().subtract(const Duration(days: 1))
        ..eventDate = DateTime.now().add(const Duration(days: 5));
      final r = await c.competitions.create('A0001', past);
      expect(r.ok, isFalse);
      expect(r.message, contains('past'));
      final closed = c.db.competitions.firstWhere((x) => x.name == 'FinTech Youth Pitch'); // deadline passed
      expect((await c.competitions.update('A0001', closed.id, CompetitionDraft.from(closed)..prize = 'USD 3,000')).ok, isTrue);
    });

    test('Length limits match firestore.rules', () async {
      final c = _Ctx();
      expect((await c.competitions.create('A0001', draft()..name = 'x' * 151)).message, contains('150'));
      expect((await c.competitions.create('A0001', draft()..description = 'x' * 5001)).message, contains('5000'));
      expect((await c.competitions.create('A0001', draft()..tags = List.generate(21, (i) => 'T$i'))).message, contains('20'));
      expect((await c.competitions.create('A0001', draft()..name = 'x' * 150)).ok, isTrue);
    });

    test('REQ-203 update competition', () async {
      final c = _Ctx();
      final comp = c.db.competitions.first;
      expect((await c.competitions.update('A0001', comp.id, CompetitionDraft.from(comp)..prize = 'RM9')).ok, isTrue);
      expect(comp.prize, 'RM9');
    });

    test('REQ-209 availability by deadline', () {
      final c = _Ctx();
      final closed = c.db.competitions.firstWhere((x) => x.name == 'FinTech Youth Pitch');
      final soon = c.db.competitions.firstWhere((x) => x.name == 'Green Manufacturing Idea Cup');
      expect(c.competitions.availability(closed), CompetitionAvailability.closed);
      expect(c.competitions.availability(soon), CompetitionAvailability.closingSoon);
    });

    test('REQ-207/208 recommendations respect interests, eligibility and deadline', () {
      final c = _Ctx();
      final recs = c.competitions.recommendationsFor(c.db.users['CB23001']!);
      final names = recs.map((r) => r.competition.name).toList();
      expect(names, contains('Pitch@UMPSA Student Venture Day'));
      expect(names, isNot(contains('FinTech Youth Pitch'))); // closed
      expect(names, isNot(contains('Green Manufacturing Idea Cup'))); // faculty not eligible
      final staffRecs = c.competitions.recommendationsFor(c.db.users['S04117']!).map((r) => r.competition.name);
      expect(staffRecs, isNot(contains('National Varsity Hackpreneur 2026'))); // students only
    });

    test('REQ-207 match % is the share of the competition tags matched', () {
      final c = _Ctx();
      final pitch = c.db.competitions.firstWhere((x) => x.name == 'Pitch@UMPSA Student Venture Day'); // 5 tags
      // One interest, no project: 1 of 5 tags = 20% (was 100% before the fix).
      expect(c.competitions.match(pitch, interests: {'Food'}, projects: const []).matchPercent, 20);
      // Ahmad: 3 of 5 tags (60% x 0.6) + matching project (0.4) = 76%.
      final ahmad = c.db.users['CB23001']!;
      expect(c.competitions.match(pitch, interests: ahmad.interests.toSet(), projects: ahmad.projects).matchPercent, 76);
    });

    test('Register team once, only when open', () async {
      final c = _Ctx();
      final comp = c.db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
      expect((await c.competitions.register('CB23002', comp.id, teamName: '')).ok, isFalse);
      expect((await c.competitions.register('CB23002', comp.id, teamName: 'Kuih')).ok, isTrue);
      expect((await c.competitions.register('CB23002', comp.id, teamName: 'Kuih')).ok, isFalse);
      final closed = c.db.competitions.firstWhere((x) => x.name == 'FinTech Youth Pitch');
      expect((await c.competitions.register('CB23002', closed.id, teamName: 'X')).ok, isFalse);
    });

    test('Team members must exist, be eligible and not be in another team', () async {
      final c = _Ctx();
      final food = c.db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
      final hack = c.db.competitions.firstWhere((x) => x.name == 'National Varsity Hackpreneur 2026'); // students only

      final unknown = await c.competitions.register('CB23002', food.id, teamName: 'A', members: ['XYZ123']);
      expect(unknown.message, contains('Unknown'));

      final staff = await c.competitions.register('CB23002', hack.id, teamName: 'B', members: ['S04117']);
      expect(staff.message, contains('not eligible'));

      expect((await c.competitions.register('CB23001', food.id, teamName: 'C', members: ['CB23012'])).ok, isTrue);
      final twice = await c.competitions.register('CB23050', food.id, teamName: 'D', members: ['CB23012']);
      expect(twice.message, contains('already registered'));
    });

    test('Every team member can see the team; joined list includes members', () async {
      final c = _Ctx();
      final food = c.db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
      await c.competitions.register('CB23002', food.id, teamName: 'Kuih', members: ['CB23050']);
      final asMember = c.competitions.entryOf('CB23050', food.id)!;
      expect(asMember.teamName, 'Kuih');
      expect(asMember.isLeader('CB23050'), isFalse);
      expect(c.competitions.entriesOfUser('CB23050').map((e) => e.competitionId), contains(food.id));
      expect(c.competitions.canEditEntry(asMember, 'CB23002'), isTrue);
      expect(c.competitions.canEditEntry(asMember, 'CB23050'), isFalse);
    });

    test('Only the leader can edit or withdraw', () async {
      final c = _Ctx();
      final food = c.db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
      await c.competitions.register('CB23002', food.id, teamName: 'Kuih', members: ['CB23050']);
      final edit = await c.competitions.updateEntry('CB23050', food.id, teamName: 'Mine', members: []);
      expect(edit.ok, isFalse);
      expect(edit.message, contains('leader'));
      final out = await c.competitions.withdraw('CB23050', food.id);
      expect(out.ok, isFalse);
      expect(c.competitions.hasJoined('CB23050', food.id), isTrue);
    });

    test('Leader renames, adds and removes members; people are notified', () async {
      final c = _Ctx();
      final food = c.db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
      await c.competitions.register('CB23002', food.id, teamName: 'Kuih', members: ['CB23050', 'CB22107']);
      final r = await c.competitions.updateEntry('CB23002', food.id, teamName: 'Kuih Raya', members: ['CB23050', 'CB23001']);
      expect(r.ok, isTrue);
      final e = c.competitions.entryOf('CB23002', food.id)!;
      expect(e.teamName, 'Kuih Raya');
      expect(e.members, ['CB23050', 'CB23001']);
      expect(c.competitions.hasJoined('CB22107', food.id), isFalse); // removed, free to join another team
      expect(c.notes.forUser('CB22107').any((n) => n.title == 'Removed from a team'), isTrue);
      expect(c.notes.forUser('CB23001').any((n) => n.title == 'Added to a team'), isTrue);
      expect(c.notes.forUser('CB23050').any((n) => n.title == 'Team updated'), isTrue);
      // Removed member can now register their own team.
      expect((await c.competitions.register('CB22107', food.id, teamName: 'Solar')).ok, isTrue);
    });

    test('Edit keeps the same team checks', () async {
      final c = _Ctx();
      final food = c.db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
      await c.competitions.register('CB23002', food.id, teamName: 'Kuih', members: ['CB23050']);
      await c.competitions.register('CB23001', food.id, teamName: 'Sewa', members: ['CB23012']);
      // Keeping your own member is fine; taking someone from another team is not.
      expect((await c.competitions.updateEntry('CB23002', food.id, teamName: 'Kuih', members: ['CB23050'])).ok, isTrue);
      final taken = await c.competitions.updateEntry('CB23002', food.id, teamName: 'Kuih', members: ['CB23012']);
      expect(taken.message, contains('already registered'));
      expect((await c.competitions.updateEntry('CB23002', food.id, teamName: '', members: [])).ok, isFalse);
      expect((await c.competitions.updateEntry('CB23002', food.id, teamName: 'x' * 101, members: [])).ok, isFalse);
    });

    test('Leader withdraws; members are notified and the leader may register again', () async {
      final c = _Ctx();
      final food = c.db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
      await c.competitions.register('CB23002', food.id, teamName: 'Kuih', members: ['CB23050']);
      expect((await c.competitions.withdraw('CB23002', food.id)).ok, isTrue);
      expect(c.competitions.hasJoined('CB23002', food.id), isFalse);
      expect(c.competitions.hasJoined('CB23050', food.id), isFalse);
      expect(c.notes.forUser('CB23050').any((n) => n.title == 'Team withdrawn'), isTrue);
      expect((await c.competitions.register('CB23002', food.id, teamName: 'Kuih 2')).ok, isTrue);
    });

    test('Team is locked after entries close', () async {
      final c = _Ctx();
      final food = c.db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
      await c.competitions.register('CB23002', food.id, teamName: 'Kuih');
      await c.competitions.setEntriesClosed('A0001', food.id, true);
      final e = c.competitions.entryOf('CB23002', food.id)!;
      expect(c.competitions.canEditEntry(e, 'CB23002'), isFalse);
      expect((await c.competitions.updateEntry('CB23002', food.id, teamName: 'New', members: [])).message, contains('closed'));
      expect((await c.competitions.withdraw('CB23002', food.id)).message, contains('closed'));
    });

    test('Coordinator sees teams with any member from the faculty', () async {
      final c = _Ctx();
      final food = c.db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
      final memberFaculty = c.db.users['CB23050']!.faculty;
      final leaderFaculty = c.db.users['CB23002']!.faculty;
      await c.competitions.register('CB23002', food.id, teamName: 'Kuih', members: ['CB23050']);
      expect(c.competitions.entriesOfFaculty(memberFaculty, food.id).length, 1);
      expect(c.competitions.entriesOfFaculty(leaderFaculty, food.id).length, 1);
    });

    test('Team size is limited', () async {
      final c = _Ctx();
      final food = c.db.competitions.firstWhere((x) => x.name == 'Pantai Timur Food Business Plan');
      final r = await c.competitions.register('CB23002', food.id,
          teamName: 'Big', members: ['CB23001', 'CB23012', 'CB22107', 'CB23050', 'S04117']);
      expect(r.ok, isFalse);
      expect(r.message, contains('at most'));
    });
  });

  group('UC-300 KPI and Progress', () {
    test('REQ-303 personal points from verified items and SSM companies', () {
      final c = _Ctx();
      // 2 (programme) + 3 (participation) + 5 (award university) + 10 (Kampus Kurier)
      expect(c.kpi.personalPoints('CB23001'), 20);
    });

    test('REQ-302 submit requires evidence; pending does not count', () {
      final c = _Ctx();
      final before = c.kpi.personalPoints('CB23002');
      expect(
          c.kpi.submit('CB23002', type: AchievementType.competition, name: 'X Cup', level: EventLevel.state,
              result: AchievementResult.gold, date: DateTime.now(), evidence: null).ok,
          isFalse);
      expect(
          c.kpi.submit('CB23002', type: AchievementType.competition, name: 'X Cup', level: EventLevel.state,
              result: AchievementResult.gold, date: DateTime.now(), evidence: _file).ok,
          isTrue);
      expect(c.kpi.personalPoints('CB23002'), before);
    });

    test('REQ-304 coordinator verifies own faculty only; reject needs reason', () {
      final c = _Ctx();
      final claim = c.db.achievements.firstWhere((a) => a.userId == 'CB23001' && a.status == ClaimStatus.pending);
      expect(c.kpi.verify('C1002', claim.id).ok, isFalse); // FIM coordinator
      expect(c.kpi.reject('C1001', claim.id, '').ok, isFalse);
      expect(c.kpi.verify('C1001', claim.id).ok, isTrue);
      expect(c.kpi.personalPoints('CB23001'), 25); // +5 silver university
    });

    test('REQ-301 progress only for SSM companies; month replaced', () {
      final c = _Ctx();
      final kk = c.company('Kampus Kurier');
      final now = DateTime.now();
      expect(c.companies.logProgress('CB23001', kk.id, year: now.year, month: now.month, revenue: 500, employees: 2).ok, isTrue);
      expect(c.companies.logProgress('CB23001', kk.id, year: now.year, month: now.month, revenue: 800, employees: 2).ok, isTrue);
      expect(kk.progress.where((p) => p.year == now.year && p.month == now.month).single.revenue, 800);
      final sb = c.company('SewaBuku Ventures');
      expect(c.companies.logProgress('CB23001', sb.id, year: now.year, month: now.month, revenue: 1, employees: 1).ok, isFalse);
    });

    test('REQ-305/306 attainment and threshold flags', () {
      final c = _Ctx();
      expect(c.kpi.saveTargets('A0001', {'FK': 1000}, 50).ok, isTrue);
      expect(c.kpi.underperforming().any((f) => f.code == 'FK'), isTrue);
      expect(c.kpi.monthlyTrend().length, 6);
      expect(c.kpi.pointsByCategory(), isNotEmpty);
    });

    test('REQ-307 alert reaches faculty coordinator', () {
      final c = _Ctx();
      c.kpi.saveTargets('A0001', {'FK': 1000}, 50);
      expect(c.kpi.sendAlert('A0001', 'FK').ok, isTrue);
      expect(c.notes.forUser('C1001').first.title, contains('KPI alert'));
    });
  });


  group('UC-400 Bulletin and Media Promotion', () {
    test(
      'REQ-401/405/407 create draft, publish, visible to students',
          () async {
        final c = _Ctx();
        final d = BulletinDraft()
          ..title = 'Hello'
          ..body = 'World'
          ..publishNow = false;

        final createResult = await c.bulletins.create('A0001', d);
        expect(createResult.ok, isTrue);

        final b = c.db.bulletins.last;
        final student = c.db.users['CB23001']!;

        expect(c.bulletins.publishedFor(student).contains(b), isFalse);

        final publishResult = await c.bulletins.publish('A0001', b.id);
        expect(publishResult.ok, isTrue);

        final publishedBulletin = c.db.bulletinById(b.id)!;
        expect(
          c.bulletins.publishedFor(student).contains(publishedBulletin),
          isTrue,
        );

        final unpublishResult =
        await c.bulletins.unpublish('A0001', b.id);
        expect(unpublishResult.ok, isTrue);

        final unpublishedBulletin = c.db.bulletinById(b.id)!;
        expect(
          c.bulletins.publishedFor(student).contains(unpublishedBulletin),
          isFalse,
        );
      },
    );

    test(
      'REQ-404 required fields; only admin can manage',
          () async {
        final c = _Ctx();

        final invalidResult = await c.bulletins.create(
          'A0001',
          BulletinDraft()..body = 'x',
        );
        expect(invalidResult.ok, isFalse);

        final unauthorizedResult = await c.bulletins.create(
          'CB23001',
          BulletinDraft()
            ..title = 'a'
            ..body = 'b',
        );
        expect(unauthorizedResult.ok, isFalse);
      },
    );

    test('REQ-406 delete', () async {
      final c = _Ctx();
      final id = c.db.bulletins.first.id;

      final result = await c.bulletins.delete('A0001', id);
      expect(result.ok, isTrue);
      expect(c.db.bulletinById(id), isNull);
    });

    test('REQ-409 faculty audience', () {
      final c = _Ctx();
      final fimPost =
      c.db.bulletins.firstWhere((b) => b.audience == 'FIM');

      expect(
        c.bulletins.publishedFor(c.db.users['C1002']!).contains(fimPost),
        isTrue,
      );
      expect(
        c.bulletins.publishedFor(c.db.users['CB23001']!).contains(fimPost),
        isFalse,
      );
    });
  });
}
