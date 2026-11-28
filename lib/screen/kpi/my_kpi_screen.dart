import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/config.dart';
import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/charts.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/company/company_detail_screen.dart';
import 'package:sams/screen/kpi/achievement_detail_screen.dart';
import 'package:sams/screen/kpi/submit_achievement_screen.dart';

/// My KPI dashboard: ring chart, verified points and achievements (REQ-303).
class MyKpiScreen extends StatelessWidget {
  const MyKpiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final user = app.me;
    final points = app.kpi.personalPoints(user.id);
    final pending = app.kpi.pendingCount(user.id);
    final breakdown = app.kpi.personalBreakdown(user.id);
    final achievements = app.kpi.achievementsOf(user.id);
    final ssm = app.companies.companiesOf(user.id).where((c) => c.status == CompanyStatus.ssmRegistered).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('My KPI'), actions: const [AppBarActions()]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            child: Row(
              children: [
                KpiRing(value: points, goal: AppConfig.personalGoal),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Personal KPI', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      const Text(
                        'Goal for this academic year: ${AppConfig.personalGoal} points. Only verified items count.',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                      if (pending > 0) ...[
                        const SizedBox(height: 8),
                        StatusChip('$pending pending verification', AppColors.warning),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Panel(
            child: breakdown.isEmpty
                ? const Text('No verified points yet.', style: TextStyle(color: AppColors.muted))
                : Column(
                    children: [
                      for (final s in breakdown)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Expanded(child: Text(s.label, style: const TextStyle(color: AppColors.muted))),
                              Text(s.value.toStringAsFixed(0), style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.add),
            label: const Text('Submit an achievement'),
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SubmitAchievementScreen())),
          ),
          if (ssm.isNotEmpty) ...[
            const SectionTitle('Business progress'),
            for (final c in ssm)
              Panel(
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => CompanyDetailScreen(companyId: c.id))),
                child: Row(
                  children: [
                    const Icon(Icons.trending_up, color: AppColors.success),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text('Total logged ${rm(app.companies.totalRevenue(c))}  |  ${c.progress.length} month(s)',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    const Text('+ Log month', style: TextStyle(color: AppColors.primary, fontSize: 12)),
                  ],
                ),
              ),
          ],
          SectionTitle('Achievements (${achievements.length})'),
          if (achievements.isEmpty)
            const EmptyState(icon: Icons.workspace_premium_outlined, message: 'Submit your first achievement.'),
          for (final a in achievements)
            Panel(
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => AchievementDetailScreen(achievementId: a.id))),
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusChip(a.status.label, claimStatusColor(a.status), dense: true),
                      const SizedBox(height: 4),
                      Text(a.status == ClaimStatus.verified ? '+${app.kpi.points(a)}' : '${app.kpi.points(a)} pts',
                          style: TextStyle(
                              fontSize: 12,
                              color: a.status == ClaimStatus.verified ? AppColors.success : AppColors.muted)),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
