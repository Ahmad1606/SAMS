import 'dart:convert';
import 'dart:typed_data';

import 'package:sams/model/models.dart';
import 'package:sams/model/repository/data_store.dart';

/// Demo data so every module can be shown right after install.
/// All demo accounts use the password `pass123`.
void seedDemoData(DataStore db, DateTime now) {
  const pw = 'pass123';
  final today = DateTime(now.year, now.month, now.day);
  DateTime ago(int days) => today.subtract(Duration(days: days)).add(const Duration(hours: 10));
  DateTime ahead(int days) => today.add(Duration(days: days));
  Attachment doc(String name) {
    final bytes = Uint8List.fromList(utf8.encode('Demo file: $name'));
    return Attachment(name: name, size: 180 * 1024 + name.length * 997, bytes: bytes);
  }

  // ------------------------------------------------------------ Faculties
  void faculty(String code, String name, int target) =>
      db.faculties[code] = Faculty(code: code, name: name, kpiTarget: target);
  faculty('FK', 'Faculty of Computing', 40);
  faculty('FIM', 'Faculty of Industrial Management', 30);
  faculty('FTKEE', 'Faculty of Electrical & Electronics Engineering Technology', 25);
  faculty('FTKMA', 'Faculty of Mechanical & Automotive Engineering Technology', 20);
  faculty('FIST', 'Faculty of Industrial Sciences & Technology', 20);

  // ---------------------------------------------------------------- Users
  void user(AppUser u) => db.users[u.id] = u;
  Project project(String name, String category, String description) =>
      Project(id: db.nextId('P'), name: name, category: category, description: description);

  user(AppUser(id: 'CB23001', name: 'Ahmad Ali bin Hassan', password: pw, role: UserRole.student,
      email: 'cb23001@adab.umpsa.edu.my', faculty: 'FK',
      interests: ['FinTech', 'Mobile App', 'Education'],
      projects: [project('SewaBuku', 'Education', 'Peer-to-peer textbook rental app for UMPSA students.')]));
  user(AppUser(id: 'CB23002', name: 'Siti Nurhaliza binti Omar', password: pw, role: UserRole.student,
      email: 'cb23002@adab.umpsa.edu.my', faculty: 'FK',
      interests: ['Food', 'Retail', 'Social Enterprise'],
      projects: [project('Kuih Siti', 'Food', 'Traditional kuih delivered to hostels.')]));
  user(AppUser(id: 'CB23012', name: 'Tan Wei Ling', password: pw, role: UserRole.student,
      email: 'cb23012@adab.umpsa.edu.my', faculty: 'FIM',
      interests: ['Retail', 'Creative'],
      projects: [project('Kraf Batik Online', 'Creative', 'Online store for local batik makers.')]));
  user(AppUser(id: 'CB22107', name: 'Arvind a/l Kumar', password: pw, role: UserRole.student,
      email: 'cb22107@adab.umpsa.edu.my', faculty: 'FTKEE',
      interests: ['Green Tech', 'Manufacturing'],
      projects: [project('SolarKit', 'Green Tech', 'Portable solar charging kits for stalls.')]));
  user(AppUser(id: 'CB23050', name: 'Nurul Izzah binti Rahman', password: pw, role: UserRole.student,
      email: 'cb23050@adab.umpsa.edu.my', faculty: 'FIST', interests: ['Health', 'Food']));
  user(AppUser(id: 'S04117', name: 'Dr. Hafiz bin Ismail', password: pw, role: UserRole.staff,
      email: 'hafiz@umpsa.edu.my', faculty: 'FIM', interests: ['Food', 'Agriculture'],
      projects: [project('AgroMart', 'Agriculture', 'Farm-to-campus produce marketplace.')]));
  user(AppUser(id: 'C1001', name: 'Dr. Farah binti Aziz', password: pw, role: UserRole.coordinator,
      email: 'farah@umpsa.edu.my', faculty: 'FK'));
  user(AppUser(id: 'C1002', name: 'Encik Zulkifli bin Omar', password: pw, role: UserRole.coordinator,
      email: 'zulkifli@umpsa.edu.my', faculty: 'FIM'));
  user(AppUser(id: 'C1003', name: 'Dr. Lee Mei Fong', password: pw, role: UserRole.coordinator,
      email: 'leemf@umpsa.edu.my', faculty: 'FTKEE'));
  user(AppUser(id: 'A0001', name: 'Puan Zarina binti Ahmad', password: pw, role: UserRole.admin,
      email: 'pupuk@umpsa.edu.my', faculty: 'PUPUK'));
  user(AppUser(id: 'A0002', name: 'Prof. Dr. Kamal bin Yusof', password: pw, role: UserRole.admin,
      email: 'director.pupuk@umpsa.edu.my', faculty: 'PUPUK'));

  // ------------------------------------------------------------ Companies
  List<StatusEvent> timeline(List<(CompanyStatus, int)> steps, {String? remark}) => [
        for (final s in steps)
          StatusEvent(status: s.$1, date: ago(s.$2), by: s.$1 == CompanyStatus.submitted ? null : 'A0001',
              remark: s.$1 == CompanyStatus.returned ? remark : null),
      ];

  db.companies.addAll([
    Company(
      id: db.nextId('CO'), ownerId: 'S04117', name: 'Dapur Siswa Enterprise', type: 'Sole proprietorship',
      category: 'Food & Beverage', nature: 'Campus catering and meal subscription', address: 'Kedai 3, Kompleks Siswa, UMPSA Pekan',
      partners: [Partner(matric: 'S04117', name: 'Dr. Hafiz bin Ismail', share: 100, isOwner: true)],
      businessPlan: doc('plan.pdf'), icCopy: doc('ic_hafiz.jpg'), declaration: true,
      status: CompanyStatus.ssmRegistered, ssmNumber: '202403123456',
      history: timeline([
        (CompanyStatus.submitted, 150), (CompanyStatus.underReview, 148), (CompanyStatus.endorsed, 146),
        (CompanyStatus.ssmProcessing, 145), (CompanyStatus.ssmRegistered, 132),
      ]),
    ),
    Company(
      id: db.nextId('CO'), ownerId: 'CB23001', name: 'Kampus Kurier', type: 'Partnership',
      category: 'Services', nature: 'Parcel and food delivery inside campus', address: 'Kolej Kediaman 2, UMPSA Pekan',
      partners: [
        Partner(matric: 'CB23001', name: 'Ahmad Ali bin Hassan', share: 70, isOwner: true),
        Partner(matric: 'CB23050', name: 'Nurul Izzah binti Rahman', share: 30),
      ],
      businessPlan: doc('kampus_kurier_plan.pdf'), icCopy: doc('ic_ahmad.pdf'), declaration: true,
      status: CompanyStatus.ssmRegistered, ssmNumber: '202501045678',
      history: timeline([
        (CompanyStatus.submitted, 100), (CompanyStatus.underReview, 97), (CompanyStatus.endorsed, 95),
        (CompanyStatus.ssmProcessing, 94), (CompanyStatus.ssmRegistered, 80),
      ]),
    ),
    Company(
      id: db.nextId('CO'), ownerId: 'CB23001', name: 'SewaBuku Ventures', type: 'Sole proprietorship',
      category: 'Education', nature: 'Textbook rental platform', address: 'Kolej Kediaman 2, UMPSA Pekan',
      partners: [Partner(matric: 'CB23001', name: 'Ahmad Ali bin Hassan', share: 100, isOwner: true)],
      businessPlan: doc('sewabuku_plan.pdf'), icCopy: doc('ic_ahmad.pdf'), declaration: true,
      status: CompanyStatus.underReview,
      history: timeline([(CompanyStatus.submitted, 4), (CompanyStatus.underReview, 2)]),
    ),
    Company(
      id: db.nextId('CO'), ownerId: 'CB23012', name: 'Kraf Batik Online', type: 'Sole proprietorship',
      category: 'Creative', nature: 'Online sale of hand-made batik', address: 'Taman Gambang Damai, Kuantan',
      partners: [Partner(matric: 'CB23012', name: 'Tan Wei Ling', share: 100, isOwner: true)],
      businessPlan: doc('batik_plan.pdf'), icCopy: doc('ic_tan.jpg'), declaration: true,
      status: CompanyStatus.returned, remark: 'IC copy is blurry. Please upload a clearer scan.',
      history: timeline([(CompanyStatus.submitted, 9), (CompanyStatus.underReview, 7), (CompanyStatus.returned, 6)],
          remark: 'IC copy is blurry. Please upload a clearer scan.'),
    ),
    Company(
      id: db.nextId('CO'), ownerId: 'CB22107', name: 'SolarKit Solutions', type: 'Partnership',
      category: 'Manufacturing', nature: 'Assembly of portable solar kits', address: 'Makmal FTKEE, UMPSA Pekan',
      partners: [
        Partner(matric: 'CB22107', name: 'Arvind a/l Kumar', share: 50, isOwner: true),
        Partner(matric: 'CB22190', name: 'Lee Jun Hao', share: 50),
      ],
      businessPlan: doc('solarkit_plan.pdf'), icCopy: doc('ic_arvind.pdf'), declaration: true,
      status: CompanyStatus.ssmProcessing,
      history: timeline([
        (CompanyStatus.submitted, 30), (CompanyStatus.underReview, 28), (CompanyStatus.endorsed, 25),
        (CompanyStatus.ssmProcessing, 24),
      ]),
    ),
    Company(
      id: db.nextId('CO'), ownerId: 'CB23002', name: 'Kuih Siti Enterprise', type: 'Sole proprietorship',
      category: 'Food & Beverage', nature: 'Traditional kuih for hostels', address: 'Kolej Kediaman 4, UMPSA Pekan',
      partners: [Partner(matric: 'CB23002', name: 'Siti Nurhaliza binti Omar', share: 100, isOwner: true)],
      businessPlan: doc('kuih_siti_plan.pdf'), icCopy: doc('ic_siti.pdf'), declaration: true,
      history: timeline([(CompanyStatus.submitted, 1)]),
    ),
  ]);

  // Monthly progress for SSM registered companies (REQ-301).
  void progress(String companyName, List<(int, double, int)> months) {
    final c = db.companies.firstWhere((x) => x.name == companyName);
    for (final m in months) {
      final d = DateTime(today.year, today.month - m.$1, 1);
      c.progress.add(ProgressEntry(year: d.year, month: d.month, revenue: m.$2, employees: m.$3, loggedAt: d.add(const Duration(days: 28))));
    }
  }

  progress('Dapur Siswa Enterprise', [(4, 8200, 4), (3, 9100, 5), (2, 7600, 5), (1, 10400, 6)]);
  progress('Kampus Kurier', [(3, 2100, 3), (2, 2650, 3), (1, 3100, 4)]);

  // --------------------------------------------------------- Competitions
  Competition comp(String name, String organizer, EventLevel level, int deadlineDays, int eventDays,
          List<String> tags, String prize, String description,
          {Eligibility eligibility = Eligibility.both, List<String>? faculties, bool closed = false}) =>
      Competition(
        id: db.nextId('CP'), name: name, organizer: organizer, description: description, level: level,
        entryDeadline: ahead(deadlineDays), eventDate: ahead(eventDays), tags: tags, prize: prize,
        eligibility: eligibility, faculties: faculties, entriesClosed: closed, createdAt: ago(20),
      );

  db.competitions.addAll([
    comp('Pitch@UMPSA Student Venture Day', 'PUPUK UMPSA', EventLevel.university, 18, 25,
        ['FinTech', 'Mobile App', 'Food', 'Retail', 'Education'], 'RM3,000 + incubation slot',
        'Five-minute pitch to a panel of alumni founders and PUPUK mentors. Teams of 1-4 with a working prototype or live business.'),
    comp('National Varsity Hackpreneur 2026', 'Inter-university entrepreneurship network', EventLevel.national, 27, 40,
        ['AI', 'Mobile App', 'Education', 'FinTech'], 'RM10,000 seed grant',
        '48-hour hackathon followed by an investor demo day. Solutions must target education or financial inclusion.',
        eligibility: Eligibility.students),
    comp('Pantai Timur Food Business Plan', 'Pahang SME network', EventLevel.state, 13, 20,
        ['Food', 'Retail', 'Social Enterprise'], 'RM5,000 + Ramadan bazaar lot',
        'Business plan competition for food ventures on the east coast. Costing and halal compliance weigh heavily.'),
    comp('Green Manufacturing Idea Cup', 'MIDA East Coast', EventLevel.national, 5, 30,
        ['Green Tech', 'Manufacturing'], 'RM8,000 + factory visit',
        'Ideas that cut energy or material waste in small manufacturing.',
        eligibility: Eligibility.students, faculties: ['FTKEE', 'FTKMA', 'FIST']),
    comp('FinTech Youth Pitch', 'ASEAN FinTech Forum', EventLevel.international, -3, 10,
        ['FinTech'], 'USD 2,000', 'Regional pitch for youth-led fintech start-ups.'),
    comp('Kuantan Startup Weekend', 'Kuantan Startup Hub', EventLevel.state, 40, 45,
        ['Creative', 'Retail', 'Tourism', 'Agriculture'], 'Mentorship + co-working pass',
        'Weekend build sprint for anyone with an idea. Open to staff mentors and student teams.'),
  ]);

  final pitch = db.competitions.first;
  db.entries.add(CompetitionEntry(
    id: db.nextId('E'), competitionId: pitch.id, userId: 'CB23001',
    projectId: db.users['CB23001']!.projects.first.id, teamName: 'SewaBuku',
    members: ['CB23012'], registeredAt: ago(3),
  ));

  // ---------------------------------------------------------- Achievements
  Achievement ach(String user, AchievementType type, String name, EventLevel level, AchievementResult result,
          int dateAgo, ClaimStatus status, {int? decidedAgo, String? reason, String evidence = 'certificate.pdf'}) =>
      Achievement(
        id: db.nextId('AC'), userId: user, type: type, name: name, level: level, result: result,
        date: ago(dateAgo), submittedAt: ago(dateAgo - 2 < 0 ? 0 : dateAgo - 2),
        evidence: doc(evidence), status: status, rejectReason: reason,
        decidedAt: decidedAgo == null ? null : ago(decidedAgo),
        decidedBy: status == ClaimStatus.pending ? null : 'C1001',
      );

  db.achievements.addAll([
    ach('CB23001', AchievementType.programme, 'Costing & pricing bootcamp', EventLevel.university, AchievementResult.participant, 150, ClaimStatus.verified, decidedAgo: 145),
    ach('CB23001', AchievementType.competition, 'Digital Innovation Showcase 2026', EventLevel.national, AchievementResult.participant, 110, ClaimStatus.verified, decidedAgo: 105),
    ach('CB23001', AchievementType.competition, 'Pitch@UMPSA 2025', EventLevel.university, AchievementResult.gold, 60, ClaimStatus.verified, decidedAgo: 55),
    ach('CB23001', AchievementType.competition, 'Hack UMPSA 2026', EventLevel.university, AchievementResult.silver, 5, ClaimStatus.pending, evidence: 'hack-silver.pdf'),
    ach('CB23002', AchievementType.programme, 'Bazaar Keusahawanan Siswa', EventLevel.university, AchievementResult.participant, 40, ClaimStatus.verified, decidedAgo: 35),
    ach('CB23002', AchievementType.competition, 'Kuantan Startup Weekend 2025', EventLevel.state, AchievementResult.participant, 8, ClaimStatus.pending, evidence: 'kuantan.jpg'),
    ach('CB23012', AchievementType.competition, 'Hack UMPSA 2026', EventLevel.university, AchievementResult.silver, 6, ClaimStatus.pending),
    ach('S04117', AchievementType.award, 'Pahang SME Award', EventLevel.state, AchievementResult.gold, 70, ClaimStatus.verified, decidedAgo: 66),
    ach('CB22107', AchievementType.competition, 'Kuantan Startup Weekend 2025', EventLevel.state, AchievementResult.participant, 9, ClaimStatus.pending),
    ach('CB23050', AchievementType.competition, 'Islamic Fintech Hackathon', EventLevel.national, AchievementResult.participant, 20, ClaimStatus.rejected,
        decidedAgo: 15, reason: 'Certificate does not show your name.'),
  ]);

  // ------------------------------------------------------------ Bulletins
  Bulletin bul(String title, String body, BulletinCategory cat, BulletinStatus status, int daysAgo,
          {bool pinned = false, String? audience}) =>
      Bulletin(
        id: db.nextId('B'), title: title, body: body, category: cat, authorId: 'A0001',
        createdAt: ago(daysAgo + 1), status: status, pinned: pinned, audience: audience,
        publishedAt: status == BulletinStatus.published ? ago(daysAgo) : null,
      );

  db.bulletins.addAll([
    bul('Pitch@UMPSA Student Venture Day: registration open',
        'Registration for Pitch@UMPSA is now open. Teams of 1-4 can register through the Compete tab. '
            'Top three teams receive RM3,000 and an incubation slot at PUPUK.',
        BulletinCategory.promotion, BulletinStatus.published, 2, pinned: true),
    bul('Draft: Vendor rules for Ramadan bazaar 2027', 'Rules and lot allocation for student vendors (draft).',
        BulletinCategory.bulletin, BulletinStatus.draft, 1),
    bul('Bootcamp: costing & pricing for student founders',
        'A two-day hands-on bootcamp on costing, pricing and cash-flow for student businesses. Free for UMPSA students.',
        BulletinCategory.programme, BulletinStatus.published, 5),
    bul('SSM registration clinic, every Wednesday',
        'Bring your IC and business plan to the PUPUK office every Wednesday, 2pm-5pm, for help registering with SSM.',
        BulletinCategory.bulletin, BulletinStatus.published, 9),
    bul('FK student takes Gold at Pitch@UMPSA 2025',
        'Congratulations to Ahmad Ali bin Hassan (FK) for winning Gold with SewaBuku, a textbook rental platform.',
        BulletinCategory.achievement, BulletinStatus.published, 50),
    bul('FIM entrepreneurship talk: from stall to Sdn. Bhd.',
        'Talk by FIM alumni founders on growing a campus business. Dewan Kuliah FIM, next Thursday.',
        BulletinCategory.programme, BulletinStatus.published, 3, audience: 'FIM'),
  ]);

  // -------------------------------------------------------- Notifications
  void note(String user, String title, String body, NotifType type, int hoursAgo) => db.notifications.add(
      AppNotification(id: db.nextId('N'), userId: user, title: title, body: body, type: type,
          time: now.subtract(Duration(hours: hoursAgo))));

  note('CB23001', 'Application under review', 'PUPUK has started reviewing SewaBuku Ventures.', NotifType.info, 48);
  note('CB23001', 'Recommended competition', 'National Varsity Hackpreneur 2026 matches your interests.', NotifType.info, 20);
  note('CB23012', 'Application returned', 'Kraf Batik Online was returned for revision: IC copy is blurry.', NotifType.warning, 140);
  note('C1001', 'New achievement claim', 'Ahmad Ali bin Hassan submitted "Hack UMPSA 2026" for verification.', NotifType.info, 100);
  note('A0001', 'New company application', 'Siti Nurhaliza binti Omar submitted Kuih Siti Enterprise.', NotifType.info, 24);
}
