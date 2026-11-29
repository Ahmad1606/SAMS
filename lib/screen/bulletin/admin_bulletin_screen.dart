
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/bulletin/bulletin_feed_screen.dart';
import 'package:sams/screen/bulletin/bulletin_form_screen.dart';

/// PUPUK Administrator - bulletin & media management (REQ-401..406).
class AdminBulletinScreen extends StatefulWidget {
  const AdminBulletinScreen({super.key});

  @override
  State<AdminBulletinScreen> createState() =>
      _AdminBulletinScreenState();
}

class _AdminBulletinScreenState extends State<AdminBulletinScreen> {
  BulletinStatus? _status;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final me = app.me;
    final items = app.bulletins.all(status: _status);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Media & bulletin'),
        actions: const [AppBarActions()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.add),
            label: const Text('New post'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const BulletinFormScreen(),
              ),
            ),
          ),

          const SizedBox(height: 12),

          Wrap(
            spacing: 6,
            children: [
              ChoiceChip(
                label: Text(
                  'All (${app.bulletins.all().length})',
                ),
                selected: _status == null,
                onSelected: (_) => setState(() => _status = null),
              ),
              for (final s in BulletinStatus.values)
                ChoiceChip(
                  label: Text(
                    '${s.label} (${app.bulletins.all(status: s).length})',
                  ),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = s),
                ),
            ],
          ),

          const SizedBox(height: 12),

          if (items.isEmpty)
            const EmptyState(
              icon: Icons.campaign_outlined,
              message: 'No bulletins.',
            ),

          for (final b in items)
            BulletinCard(
              bulletin: b,
              trailing: Column(
                children: [
                  StatusChip(
                    b.status.label,
                    bulletinStatusColor(b.status),
                    dense: true,
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert,
                      color: AppColors.muted,
                    ),
                    onSelected: (v) async {
                      final svc = app.bulletins;

                      switch (v) {
                        case 'edit':
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BulletinFormScreen(
                                bulletinId: b.id,
                              ),
                            ),
                          );
                          break;

                        case 'publish':
                          final result = await svc.publish(me.id, b.id);
                          if (!context.mounted) return;
                          showResult(context, result);
                          break;

                        case 'unpublish':
                          final result =
                          await svc.unpublish(me.id, b.id);
                          if (!context.mounted) return;
                          showResult(context, result);
                          break;

                        case 'delete':
                          final ok = await confirmDialog(
                            context,
                            title: 'Delete bulletin',
                            message: 'Delete "${b.title}"?',
                            confirmLabel: 'Delete',
                            danger: true,
                          );

                          if (!ok || !context.mounted) return;

                          final result = await svc.delete(me.id, b.id);
                          if (!context.mounted) return;
                          showResult(context, result);
                          break;
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      if (b.status == BulletinStatus.published)
                        const PopupMenuItem(
                          value: 'unpublish',
                          child: Text('Unpublish'),
                        )
                      else
                        const PopupMenuItem(
                          value: 'publish',
                          child: Text('Publish'),
                        ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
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
