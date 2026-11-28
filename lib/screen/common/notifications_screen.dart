import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final List<AppNotification> _items;
  late final Set<String> _unread;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppController>();
    final id = app.me.id;
    _items = app.notifications.forUser(id);
    _unread = _items.where((n) => !n.read).map((n) => n.id).toSet();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) app.notifications.markAllRead(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: _items.isEmpty
          ? const EmptyState(icon: Icons.notifications_none, message: 'No notifications yet')
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final n = _items[i];
                final color = switch (n.type) {
                  NotifType.info => AppColors.info,
                  NotifType.success => AppColors.success,
                  NotifType.warning => AppColors.warning,
                  NotifType.error => AppColors.danger,
                };
                return Panel(
                  color: _unread.contains(n.id) ? AppColors.surface2 : null,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.circle, size: 10, color: color),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text(n.body, style: const TextStyle(fontSize: 13)),
                            const SizedBox(height: 4),
                            Text(fmtDateTime(n.time), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
