import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/company/my_companies_screen.dart';

/// Faculty Coordinator - students and staff of the faculty (REQ-114).
class FacultyStudentsScreen extends StatefulWidget {
  const FacultyStudentsScreen({super.key});

  @override
  State<FacultyStudentsScreen> createState() => _FacultyStudentsScreenState();
}

class _FacultyStudentsScreenState extends State<FacultyStudentsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final faculty = app.me.faculty;
    final q = _query.trim().toLowerCase();
    final people = app.companies
        .membersOfFaculty(faculty)
        .where((u) => q.isEmpty || u.name.toLowerCase().contains(q) || u.id.toLowerCase().contains(q))
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text('Students - $faculty'), actions: const [AppBarActions()]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: deco('Search name or matric', prefix: const Icon(Icons.search)),
          ),
          const SizedBox(height: 12),
          if (people.isEmpty) const EmptyState(icon: Icons.group_off, message: 'No students found'),
          for (final u in people)
            Panel(
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => StudentDetailScreen(userId: u.id))),
              child: Row(
                children: [
                  UserAvatar(u.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${u.id}  |  ${u.role.label}  |  ${app.companies.companiesOf(u.id).length} company(ies)',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  Text('${app.kpi.personalPoints(u.id)} pts',
                      style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A student's companies, KPI and achievements, for coordinators.
class StudentDetailScreen extends StatelessWidget {
  final String userId;
  const StudentDetailScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final u = app.userById(userId)!;
    final companies = app.companies.companiesOf(u.id);
    final achievements = app.kpi.achievementsOf(u.id);
    final entries = app.competitions.entriesOfUser(u.id);
    return Scaffold(
      appBar: AppBar(title: Text(u.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoRow('Matric / staff', u.id),
                InfoRow('Role', u.role.label),
                InfoRow('Faculty', app.facultyName(u.faculty)),
                InfoRow('Email', u.email),
                InfoRow('KPI points', '${app.kpi.personalPoints(u.id)}', valueColor: AppColors.accent, bold: true),
                InfoRow('Interests', u.interests.isEmpty ? '-' : u.interests.join(', ')),
                InfoRow('Projects', u.projects.isEmpty ? '-' : u.projects.map((p) => p.name).join(', ')),
              ],
            ),
          ),
          SectionTitle('Companies (${companies.length})'),
          if (companies.isEmpty) const Text('No company registered.', style: TextStyle(color: AppColors.muted)),
          for (final c in companies) CompanyCard(company: c),
          SectionTitle('Achievements (${achievements.length})'),
          if (achievements.isEmpty) const Text('No achievements submitted.', style: TextStyle(color: AppColors.muted)),
          for (final a in achievements)
            Panel(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${a.result.label}  |  ${a.level.label}  |  ${fmtDate(a.date)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  StatusChip(a.status.label, claimStatusColor(a.status)),
                ],
              ),
            ),
          SectionTitle('Competition entries (${entries.length})'),
          for (final e in entries)
            Panel(
              child: Text('${app.competitionById(e.competitionId)?.name ?? '-'}  |  Team ${e.teamName}'),
            ),
        ],
      ),
    );
  }
}
