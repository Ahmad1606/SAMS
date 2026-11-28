import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/widgets/file_field.dart';
import 'package:sams/screen/bulletin/bulletin_form_screen.dart';

/// Achievement claim detail; coordinators verify or reject here (REQ-304).
class AchievementDetailScreen extends StatelessWidget {
  final String achievementId;
  const AchievementDetailScreen({super.key, required this.achievementId});

  Future<void> _verify(BuildContext context, AppController app, Achievement a) async {
    final ok = await confirmDialog(context,
        title: 'Verify claim', message: 'Verify "${a.name}" and award ${app.kpi.points(a)} KPI points?', confirmLabel: 'Verify');
    if (!ok || !context.mounted) return;
    showResult(context, app.kpi.verify(app.me.id, a.id));
  }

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
    final a = app.achievementById(achievementId);
    if (a == null) {
      return Scaffold(appBar: AppBar(), body: const EmptyState(icon: Icons.error_outline, message: 'Claim not found'));
    }
    final me = app.me;
    final owner = app.userById(a.userId);
    final canDecide = me.role == UserRole.coordinator && owner?.faculty == me.faculty && a.status == ClaimStatus.pending;
    final decider = a.decidedBy == null ? null : app.userById(a.decidedBy!);

    return Scaffold(
      appBar: AppBar(title: const Text('Achievement claim')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(a.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                    StatusChip(a.status.label, claimStatusColor(a.status)),
                  ],
                ),
                const SizedBox(height: 10),
                InfoRow('Claimant', '${owner?.name ?? a.userId} (${a.userId})'),
                InfoRow('Faculty', owner?.faculty ?? '-'),
                InfoRow('Type', a.type.label),
                InfoRow('Level', a.level.label),
                InfoRow('Result', a.result.label),
                InfoRow('Date', fmtDate(a.date)),
                InfoRow('KPI', '${app.kpi.category(a)}  (+${app.kpi.points(a)} pts)', valueColor: AppColors.accent),
                InfoRow('Submitted', fmtDateTime(a.submittedAt)),
                if (a.decidedAt != null)
                  InfoRow('Decided', '${fmtDateTime(a.decidedAt!)}${decider == null ? '' : ' by ${decider.name}'}'),
                if (a.rejectReason != null) InfoRow('Reason', a.rejectReason!, valueColor: AppColors.danger),
              ],
            ),
          ),
          const SectionTitle('Evidence'),
          if (a.evidence == null)
            const Text('No evidence attached.', style: TextStyle(color: AppColors.muted))
          else
            AttachmentView(a.evidence!, height: 220),
          const SizedBox(height: 16),
          if (canDecide)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                    onPressed: () => _reject(context, app, a),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text('Verify'),
                    onPressed: () => _verify(context, app, a),
                  ),
                ),
              ],
            ),
          if (me.role == UserRole.admin && a.status == ClaimStatus.verified)
            OutlinedButton.icon(
              icon: const Icon(Icons.campaign_outlined),
              label: const Text('Promote this achievement'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => BulletinFormScreen(
                  initial: app.bulletins.promotionFor(
                    headline: '${owner?.faculty ?? ''} ${owner?.role.label.toLowerCase() ?? ''} - ${a.result.label} at ${a.name}',
                    body: 'Congratulations to ${owner?.name ?? a.userId} (${owner?.faculty ?? ''}) for achieving '
                        '${a.result.label} at ${a.name} (${a.level.label} level).',
                  ),
                ),
              )),
            ),
        ],
      ),
    );
  }
}
