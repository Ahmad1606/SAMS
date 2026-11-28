import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/competition_controller.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/competition/competition_detail_screen.dart';

String availabilityLabel(CompetitionAvailability a, Competition c) {
  switch (a) {
    case CompetitionAvailability.open:
      return daysLeftLabel(c.entryDeadline, DateTime.now());
    case CompetitionAvailability.closingSoon:
      return 'Closing soon - ${daysLeftLabel(c.entryDeadline, DateTime.now())}';
    case CompetitionAvailability.closed:
      return c.entriesClosed ? 'Entries closed' : 'Closed';
  }
}

/// Competition card used in student, coordinator and admin lists (REQ-209).
class CompetitionCard extends StatelessWidget {
  final Competition competition;
  final int? matchPercent;
  final List<String> matchedTags;
  final Widget? footer;

  const CompetitionCard({
    super.key,
    required this.competition,
    this.matchPercent,
    this.matchedTags = const [],
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppController>();
    final c = competition;
    final avail = app.competitions.availability(c);
    final closed = avail == CompetitionAvailability.closed;
    return Opacity(
      opacity: closed ? 0.6 : 1,
      child: Panel(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => CompetitionDetailScreen(competitionId: c.id))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(spacing: 6, runSpacing: 4, children: [
                    StatusChip(c.level.label, AppColors.info, dense: true),
                    StatusChip(availabilityLabel(avail, c), availabilityColor(avail), dense: true),
                  ]),
                ),
                if (matchPercent != null)
                  Column(
                    children: [
                      Text('$matchPercent%',
                          style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 16)),
                      const Text('MATCH', style: TextStyle(fontSize: 9, color: AppColors.muted)),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.schedule, size: 13, color: AppColors.muted),
              const SizedBox(width: 4),
              Expanded(
                child: Text('Closes ${fmtDate(c.entryDeadline)}  |  ${c.organizer}',
                    overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ),
            ]),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final t in c.tags) TagChip(t, highlighted: matchedTags.contains(t))],
            ),
            if (footer != null) ...[const SizedBox(height: 8), footer!],
          ],
        ),
      ),
    );
  }
}

/// Shows where competition data comes from (live Firebase or demo data),
/// a Retry button when the connection fails, and the last refused save.
class CloudStatusBanner extends StatelessWidget {
  const CloudStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<AppController>().competitions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _status(svc),
        if (svc.saveError != null)
          NoticeBanner(
            icon: Icons.error_outline,
            color: AppColors.danger,
            message: svc.saveError!,
            action: IconButton(
              tooltip: 'Dismiss',
              icon: const Icon(Icons.close, size: 18, color: AppColors.danger),
              onPressed: svc.clearSaveError,
            ),
          ),
      ],
    );
  }

  Widget _status(CompetitionController svc) {
    final label = svc.repository?.label ?? 'Firebase';
    switch (svc.syncState) {
      case SyncState.online:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            const Icon(Icons.cloud_done_outlined, size: 16, color: AppColors.success),
            const SizedBox(width: 6),
            Text('Live - synced with $label', style: const TextStyle(fontSize: 12, color: AppColors.success)),
          ]),
        );
      case SyncState.connecting:
        return const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Row(children: [
            SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 8),
            Text('Connecting to Firebase...', style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ]),
        );
      case SyncState.offline:
        return const NoticeBanner(
          icon: Icons.cloud_off_outlined,
          color: AppColors.muted,
          message: 'Demo mode: competitions are not saved to a database.',
        );
      case SyncState.error:
        return NoticeBanner(
          icon: Icons.cloud_off_outlined,
          color: AppColors.warning,
          message: svc.syncError ?? 'Firebase error.',
          // Retry only helps when Firebase is configured.
          action: svc.isCloud ? TextButton(onPressed: svc.connect, child: const Text('Retry')) : null,
        );
    }
  }
}
