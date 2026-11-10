import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../company/faculty_students_screen.dart';
import 'achievement_detail_screen.dart';
import 'kpi_targets_screen.dart';

/// Interactive KPI dashboard (SAMS-REQ-305).
/// PUPUK Administrator: whole university. Faculty Coordinator: own faculty.
class KpiDashboardScreen extends StatelessWidget {
  const KpiDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.me;
    final isAdmin = user.role == UserRole.admin;
    final faculty = isAdmin ? null : user.faculty;
    final kpi = app.kpi;
    final attainment = kpi.facultyAttainment();
    final mine = faculty == null ? null : attainment.where((f) => f.code == faculty).firstOrNull;

    final points = faculty == null ? kpi.universityPoints() : kpi.facultyPoints(faculty);
    final target = faculty == null ? kpi.universityTarget() : (mine?.target ?? 0);
    final pct = target <= 0 ? 0.0 : points * 100 / target;
    final threshold = app.db.alertThreshold;
    final below = kpi.underperforming();

    return Scaffold(
      appBar: AppBar(
        title: Text(isAdmin ? 'PUPUK dashboard' : '$faculty dashboard'),
        actions: const [AppBarActions()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(colors: [Color(0xFF1E3A8A), Color(0xFF312E81)]),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (isAdmin ? 'University entrepreneurship KPI' : '${app.db.facultyName(faculty!)} KPI').toUpperCase(),
                  style: const TextStyle(fontSize: 11, color: AppColors.muted, letterSpacing: 0.5),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$points', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('of $target points  |  ${pct.toStringAsFixed(0)}%',
                          style: const TextStyle(color: AppColors.muted)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (pct / 100).clamp(0.0, 1.0).toDouble(),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  color: pct < threshold ? AppColors.danger : AppColors.accent,
                  backgroundColor: Colors.white12,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.1,
            children: isAdmin
                ? [
                    StatBox(value: '${app.companies.countRegistered()}', label: 'SSM-registered companies', color: AppColors.success),
                    StatBox(value: '${app.companies.countInProgress()}', label: 'Registrations in progress', color: AppColors.accent),
                    StatBox(
                        value: '${app.competitions.all().where((c) => app.competitions.isOpen(c)).length}',
                        label: 'Open competitions'),
                    StatBox(value: '${below.length}', label: 'Faculties below $threshold%', color: AppColors.danger),
                  ]
                : [
                    StatBox(
                        value: '${app.companies.companiesInFaculty(faculty!).where((c) => c.status == CompanyStatus.ssmRegistered).length}',
                        label: 'SSM-registered companies',
                        color: AppColors.success),
                    StatBox(value: '${kpi.pendingForFaculty(faculty).length}', label: 'Claims to verify', color: AppColors.warning),
                    StatBox(value: '${app.companies.membersOfFaculty(faculty).length}', label: 'Students & staff'),
                    StatBox(
                        value: '${pct.toStringAsFixed(0)}%',
                        label: 'Attainment (alert < $threshold%)',
                        color: pct < threshold ? AppColors.danger : AppColors.success),
                  ],
          ),
          if (mine != null && mine.belowThreshold)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: NoticeBanner(
                icon: Icons.warning_amber_rounded,
                color: AppColors.danger,
                message: '$faculty is below the $threshold% KPI threshold. Encourage students to submit and verify achievements.',
              ),
            ),
          SectionTitle('KPI by faculty',
              trailing: Text('tap a bar  |  line = $threshold%', style: const TextStyle(fontSize: 11, color: AppColors.muted))),
          Panel(
            child: HBarChart(
              data: [
                for (final f in attainment)
                  KpiSlice(f.code, f.percent, '${f.name}: ${f.points} / ${f.target} points (${f.percent.toStringAsFixed(0)}%)'),
              ],
              maxValue: 100,
              threshold: threshold.toDouble(),
              unit: '%',
              colorOf: (s) => s.value < threshold ? AppColors.danger : AppColors.primary,
            ),
          ),
          SectionTitle(isAdmin ? 'Points by category' : 'Points by category ($faculty)'),
          Panel(
            child: HBarChart(
              data: [for (final s in kpi.pointsByCategory(faculty: faculty)) KpiSlice(s.label, s.value, '${s.label}: ${s.value.toStringAsFixed(0)} points')],
              unit: '',
              colorOf: (_) => AppColors.accent,
            ),
          ),
          const SectionTitle('Monthly trend (points earned)'),
          Panel(child: TrendChart(data: kpi.monthlyTrend(faculty: faculty))),
          if (!isAdmin) ...[
            const SectionTitle('Top contributors'),
            for (final e in kpi.topContributors(faculty!))
              Panel(
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => StudentDetailScreen(userId: e.$1.id))),
                child: Row(
                  children: [
                    UserAvatar(e.$1.name),
                    const SizedBox(width: 10),
                    Expanded(child: Text(e.$1.name)),
                    Text('${e.$2} pts', style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
          ],
          if (isAdmin) ...[
            const SectionTitle('Recently verified achievements'),
            for (final a in (app.db.achievements.where((a) => a.status == ClaimStatus.verified).toList()
                  ..sort((x, y) => (y.decidedAt ?? y.submittedAt).compareTo(x.decidedAt ?? x.submittedAt)))
                .take(5))
              Panel(
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => AchievementDetailScreen(achievementId: a.id))),
                child: Row(
                  children: [
                    const Icon(Icons.workspace_premium, color: AppColors.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text('${app.db.users[a.userId]?.name ?? a.userId}  |  ${app.db.users[a.userId]?.faculty ?? ''}  |  ${a.result.label}',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    const Text('Promote', style: TextStyle(color: AppColors.primary, fontSize: 12)),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.flag_outlined),
              label: const Text('KPI targets & alerts'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const KpiTargetsScreen())),
            ),
          ],
        ],
      ),
    );
  }
}
