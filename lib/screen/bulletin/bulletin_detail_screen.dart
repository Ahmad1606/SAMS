
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/result.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/bulletin/bulletin_form_screen.dart';

/// Bulletin detail (REQ-408); admin can edit, publish, unpublish and delete.
class BulletinDetailScreen extends StatelessWidget {
  final String bulletinId;

  const BulletinDetailScreen({
    super.key,
    required this.bulletinId,
  });

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final b = app.bulletinById(bulletinId);
    final me = app.me;

    if (b == null || !app.bulletins.canView(me, b)) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.campaign_outlined,
          message: 'Bulletin not available',
        ),
      );
    }

    final isAdmin = me.role == UserRole.admin;
    final svc = app.bulletins;

    return Scaffold(
      appBar: AppBar(title: Text(b.category.label)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 6,
            children: [
              StatusChip(b.category.label, AppColors.info),
              if (isAdmin)
                StatusChip(
                  b.status.label,
                  bulletinStatusColor(b.status),
                ),
              if (b.pinned)
                const StatusChip('Pinned', AppColors.accent),
              StatusChip(
                b.audience == null
                    ? 'All UMPSA'
                    : app.facultyName(b.audience!),
                AppColors.muted,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            b.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${fmtDate(b.displayDate)}  |  ${app.userById(b.authorId)?.name ?? 'PUPUK'}',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            b.body,
            style: const TextStyle(height: 1.5),
          ),
          if (b.link != null) ...[
            const SizedBox(height: 14),
            Panel(
              onTap: () {
                Clipboard.setData(
                  ClipboardData(text: b.link!),
                );
                showResult(
                  context,
                  const Result.ok('Link copied'),
                );
              },
              child: Row(
                children: [
                  const Icon(
                    Icons.link,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      b.link!,
                      style: const TextStyle(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const Icon(Icons.copy, size: 16),
                ],
              ),
            ),
          ],
          if (isAdmin) ...[
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit bulletin'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BulletinFormScreen(
                          bulletinId: b.id,
                        ),
                      ),
                    );
                  },
                ),
                if (b.status == BulletinStatus.published)
                  OutlinedButton.icon(
                    icon: const Icon(
                      Icons.visibility_off_outlined,
                    ),
                    label: const Text('Unpublish'),
                    onPressed: () async {
                      final result = await svc.unpublish(
                        me.id,
                        b.id,
                      );

                      if (!context.mounted) return;
                      showResult(context, result);
                    },
                  )
                else
                  FilledButton.icon(
                    icon: const Icon(Icons.publish),
                    label: const Text('Publish bulletin'),
                    onPressed: () async {
                      final result = await svc.publish(
                        me.id,
                        b.id,
                      );

                      if (!context.mounted) return;
                      showResult(context, result);
                    },
                  ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                  onPressed: () async {
                    final confirmed = await confirmDialog(
                      context,
                      title: 'Delete bulletin',
                      message:
                      'Delete "${b.title}"? This cannot be undone.',
                      confirmLabel: 'Delete',
                      danger: true,
                    );

                    if (!confirmed || !context.mounted) return;

                    final result = await svc.delete(
                      me.id,
                      b.id,
                    );

                    if (!context.mounted) return;

                    showResult(context, result);

                    if (result.ok) {
                      Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
