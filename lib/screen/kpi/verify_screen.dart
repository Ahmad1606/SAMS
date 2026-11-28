import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/kpi/achievement_detail_screen.dart';

/// Faculty Coordinator "Verify" tab (SAMS-REQ-304).
class VerifyScreen extends StatelessWidget {
  const VerifyScreen({super.key});

  Future<void> _reject(BuildContext context, AppController app, Achievement a) async {
    final reason = await textInputDialog(context,
        title: 'Reject claim',
        label: 'Reason shown to the student',
        hint: 'e.g. Certificate does not show your name',
        confirmLabel: 'Reject claim');
    if (reason == null || !context.mounted) return;
    showResult(context, app.kpi.reject(app.me.id, a.id, reason));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final faculty = app.me.faculty;
    final pending = app.kpi.pendingForFaculty(faculty);
    final decided = app.kpi.decidedForFaculty(faculty).take(10).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Verify claims'), actions: const [AppBarActions()]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Check each claim against its evidence. Verified claims add points to the KPI right away.',
              style: TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 12),
          if (pending.isEmpty)
            const EmptyState(icon: Icons.task_alt, message: 'No claims waiting for verification.'),
          for (final a in pending) _pendingCard(context, app, a),
          if (decided.isNotEmpty) const SectionTitle('Recently decided'),
          for (final a in decided)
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
                        Text('${app.userById(a.userId)?.name ?? a.userId}  |  ${fmtDate(a.decidedAt ?? a.submittedAt)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  StatusChip(a.status.label, claimStatusColor(a.status), dense: true),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _pendingCard(BuildContext context, AppController app, Achievement a) {
    final u = app.userById(a.userId);
    return Panel(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => AchievementDetailScreen(achievementId: a.id))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(u?.name ?? '?'),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u?.name ?? a.userId, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(a.userId, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
              StatusChip('+${app.kpi.points(a)} pts', AppColors.accent),
            ],
          ),
          const SizedBox(height: 10),
          InfoRow('Claim', a.name),
          InfoRow('Result', '${a.result.label} - ${a.level.label}'),
          InfoRow('Date', fmtDate(a.date)),
          InfoRow('KPI', app.kpi.category(a)),
          InfoRow('Evidence', a.evidence?.name ?? '-'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () => _reject(context, app, a),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Verify'),
                  onPressed: () => showResult(context, app.kpi.verify(app.me.id, a.id)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
