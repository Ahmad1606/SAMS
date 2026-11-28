import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/config.dart';
import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/bulletin/bulletin_detail_screen.dart';
import 'package:sams/screen/company/company_detail_screen.dart';
import 'package:sams/screen/company/register_company_screen.dart';
import 'package:sams/screen/competition/competition_detail_screen.dart';

/// Home tab for students and staff.
class MemberHomeScreen extends StatelessWidget {
  final ValueChanged<int> onOpenTab;
  const MemberHomeScreen({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final user = app.me;
    final companies = app.companies.companiesOf(user.id);
    final recs = app.competitions.recommendationsFor(user).take(3).toList();
    final news = app.bulletins.publishedFor(user).take(3).toList();
    final points = app.kpi.personalPoints(user.id);
    void open(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

    return Scaffold(
      appBar: AppBar(
        title: Text('Hi, ${user.name.split(' ').first}'),
        actions: const [AppBarActions()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => onOpenTab(4),
                  child: StatBox(value: '$points', label: 'KPI points (goal ${AppConfig.personalGoal})', color: AppColors.accent),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () => onOpenTab(1),
                  child: StatBox(value: '${companies.length}', label: 'My companies'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () => onOpenTab(2),
                  child: StatBox(
                      value: '${app.competitions.entriesOfUser(user.id).length}',
                      label: 'Competitions joined',
                      color: AppColors.success),
                ),
              ),
            ],
          ),
          SectionTitle('My companies',
              trailing: TextButton(onPressed: () => onOpenTab(1), child: const Text('See all'))),
          if (companies.isEmpty)
            Panel(
              onTap: () => open(const RegisterCompanyScreen()),
              child: const Row(children: [
                Icon(Icons.add_business_outlined, color: AppColors.primary),
                SizedBox(width: 10),
                Expanded(child: Text('Register a new company with PUPUK')),
                Icon(Icons.chevron_right),
              ]),
            ),
          for (final c in companies.take(2))
            Panel(
              onTap: () => open(CompanyDetailScreen(companyId: c.id)),
              child: Row(
                children: [
                  const Icon(Icons.apartment, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                  StatusChip(c.status.label, companyStatusColor(c.status)),
                ],
              ),
            ),
          SectionTitle('Recommended for you',
              trailing: TextButton(onPressed: () => onOpenTab(2), child: const Text('See all'))),
          if (recs.isEmpty)
            const Text('Add interests and projects in your profile to get recommendations.',
                style: TextStyle(color: AppColors.muted)),
          for (final r in recs)
            Panel(
              onTap: () => open(CompetitionDetailScreen(competitionId: r.competition.id)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.competition.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${r.competition.level.label}  |  ${daysLeftLabel(r.competition.entryDeadline, DateTime.now())}',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  Text('${r.matchPercent}%', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          SectionTitle('Latest from PUPUK',
              trailing: TextButton(onPressed: () => onOpenTab(3), child: const Text('See all'))),
          for (final b in news)
            Panel(
              onTap: () => open(BulletinDetailScreen(bulletinId: b.id)),
              child: Row(
                children: [
                  Icon(b.pinned ? Icons.push_pin : Icons.campaign_outlined, color: AppColors.accent, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${b.category.label}  |  ${fmtDate(b.displayDate)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
