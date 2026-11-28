import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/common/profile_screen.dart';
import 'package:sams/screen/competition/competition_widgets.dart';

/// Students / staff browse competitions (REQ-205..209). Also used by the
/// Faculty Coordinator for monitoring ([standalone] = pushed from "More").
class CompetitionsScreen extends StatefulWidget {
  final bool standalone;
  const CompetitionsScreen({super.key, this.standalone = false});

  @override
  State<CompetitionsScreen> createState() => _CompetitionsScreenState();
}

class _CompetitionsScreenState extends State<CompetitionsScreen> {
  int _tab = 0; // 0 recommended, 1 all, 2 joined

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final user = app.me;
    final member = user.isMember;
    final tab = member ? _tab : 1;

    final content = <Widget>[];
    if (tab == 0) {
      final recs = app.competitions.recommendationsFor(user);
      final project = user.projects.isEmpty ? null : user.projects.first.name;
      content.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Ranked by how well each competition fits ${project == null ? 'your' : 'your project ($project) and'} interests. ',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
              child: const Text('Edit interests',
                  style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ));
      if (recs.isEmpty) {
        // UC-200 A3
        content.add(EmptyState(
          icon: Icons.travel_explore,
          message: 'No suitable recommendations right now.\nAdd interests or projects, or browse the full list.',
          action: OutlinedButton(onPressed: () => setState(() => _tab = 1), child: const Text('Browse all')),
        ));
      }
      for (final r in recs) {
        content.add(CompetitionCard(competition: r.competition, matchPercent: r.matchPercent, matchedTags: r.matchedTags));
      }
    } else if (tab == 1) {
      final list = app.competitions.all();
      if (list.isEmpty) {
        // UC-200 A2
        content.add(const EmptyState(icon: Icons.emoji_events_outlined, message: 'No competitions are currently available.'));
      }
      for (final c in list) {
        final entries = user.role == UserRole.coordinator ? app.competitions.entriesOfFaculty(user.faculty, c.id).length : null;
        content.add(CompetitionCard(
          competition: c,
          footer: entries == null
              ? null
              : Text('$entries entr${entries == 1 ? 'y' : 'ies'} from ${user.faculty}',
                  style: const TextStyle(fontSize: 12, color: AppColors.accent)),
        ));
      }
    } else {
      final entries = app.competitions.entriesOfUser(user.id);
      if (entries.isEmpty) {
        content.add(const EmptyState(icon: Icons.how_to_reg_outlined, message: 'You have not joined any competition yet.'));
      }
      for (final e in entries) {
        final c = app.competitionById(e.competitionId);
        if (c == null) continue;
        content.add(CompetitionCard(
          competition: c,
          footer: Text(
              'Team ${e.teamName}  |  ${e.members.length + 1} people  |  '
              '${e.isLeader(user.id) ? 'You are the leader' : 'Leader: ${app.userById(e.userId)?.name ?? e.userId}'}',
              style: const TextStyle(fontSize: 12, color: AppColors.success)),
        ));
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Competitions'),
        actions: widget.standalone ? null : const [AppBarActions()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const CloudStatusBanner(),
          if (member)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Recommended')),
                  ButtonSegment(value: 1, label: Text('All')),
                  ButtonSegment(value: 2, label: Text('Joined')),
                ],
                selected: {tab},
                showSelectedIcon: false,
                onSelectionChanged: (v) => setState(() => _tab = v.first),
              ),
            ),
          ...content,
        ],
      ),
    );
  }
}
