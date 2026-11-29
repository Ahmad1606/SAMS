
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/bulletin/bulletin_detail_screen.dart';

/// Published bulletins for students, staff and coordinators (REQ-407, 409, 410).
class BulletinFeedScreen extends StatefulWidget {
  const BulletinFeedScreen({super.key});

  @override
  State<BulletinFeedScreen> createState() =>
      _BulletinFeedScreenState();
}

class _BulletinFeedScreenState extends State<BulletinFeedScreen> {
  BulletinCategory? _category;
  bool _facultyOnly = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final user = app.me;
    final isCoordinator = user.role == UserRole.coordinator;

    final items = app.bulletins.publishedFor(
      user,
      category: _category,
      facultyOnly: _facultyOnly,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Media & bulletin'),
        actions: const [AppBarActions()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _category == null && !_facultyOnly,
                    onSelected: (_) => setState(() {
                      _category = null;
                      _facultyOnly = false;
                    }),
                  ),
                ),

                if (isCoordinator)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text('${user.faculty} only'),
                      selected: _facultyOnly,
                      onSelected: (v) => setState(
                            () => _facultyOnly = v,
                      ),
                    ),
                  ),

                for (final c in BulletinCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(c.label),
                      selected: _category == c,
                      onSelected: (v) => setState(
                            () => _category = v ? c : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          if (items.isEmpty)
            const EmptyState(
              icon: Icons.campaign_outlined,
              message: 'No bulletins to show.',
            ),

          for (final b in items)
            BulletinCard(bulletin: b),
        ],
      ),
    );
  }
}

class BulletinCard extends StatelessWidget {
  final Bulletin bulletin;
  final Widget? trailing;

  const BulletinCard({
    super.key,
    required this.bulletin,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final b = bulletin;

    return Panel(
      padding: EdgeInsets.zero,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BulletinDetailScreen(
            bulletinId: b.id,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (b.pinned)
                        const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.push_pin,
                            size: 14,
                            color: AppColors.accent,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          '${b.category.label}  |  '
                              '${fmtDate(b.displayDate)}'
                              '${b.audience == null ? '' : '  |  ${b.audience}'}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  Text(
                    b.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),

                  Text(
                    b.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),

            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
