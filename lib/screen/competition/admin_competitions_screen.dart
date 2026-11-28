import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/theme.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/competition/competition_form_screen.dart';
import 'package:sams/screen/competition/competition_widgets.dart';

/// PUPUK Administrator - manage competitions (REQ-201..204).
class AdminCompetitionsScreen extends StatelessWidget {
  const AdminCompetitionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final list = app.competitions.all();
    return Scaffold(
      appBar: AppBar(title: const Text('Manage competitions'), actions: const [AppBarActions()]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const CloudStatusBanner(),
          FilledButton.icon(
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.add),
            label: const Text('Add competition'),
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CompetitionFormScreen())),
          ),
          const SizedBox(height: 14),
          if (list.isEmpty) const EmptyState(icon: Icons.emoji_events_outlined, message: 'No competitions yet.'),
          for (final c in list)
            CompetitionCard(
              competition: c,
              footer: Text('${app.competitions.entriesFor(c.id).length} team(s) registered',
                  style: const TextStyle(fontSize: 12, color: AppColors.accent)),
            ),
        ],
      ),
    );
  }
}
