import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import 'competition_detail_screen.dart';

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
    final app = context.read<AppState>();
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
