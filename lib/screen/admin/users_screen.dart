import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';

/// PUPUK Administrator - deactivate / reactivate accounts (SAMS-REQ-113).
class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  String _query = '';
  UserRole? _role;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final me = app.me;
    final users = app.users.allUsers(query: _query, role: _role);

    return Scaffold(
      appBar: AppBar(title: const Text('User accounts')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: deco('Search name or ID', prefix: const Icon(Icons.search)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children: [
              ChoiceChip(label: const Text('All'), selected: _role == null, onSelected: (_) => setState(() => _role = null)),
              for (final r in UserRole.values)
                ChoiceChip(label: Text(r.label), selected: _role == r, onSelected: (_) => setState(() => _role = r)),
            ],
          ),
          const SizedBox(height: 12),
          for (final u in users)
            Panel(
              child: Row(
                children: [
                  Opacity(opacity: u.active ? 1 : 0.4, child: UserAvatar(u.name)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.name, style: TextStyle(fontWeight: FontWeight.w600, color: u.active ? null : AppColors.muted)),
                        Text('${u.id}  |  ${u.role.label}  |  ${u.faculty}',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  if (!u.active) const Padding(padding: EdgeInsets.only(right: 6), child: StatusChip('Inactive', AppColors.danger, dense: true)),
                  if (u.id != me.id)
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: u.active ? AppColors.danger : AppColors.success),
                      onPressed: () async {
                        final ok = await confirmDialog(context,
                            title: u.active ? 'Deactivate account' : 'Reactivate account',
                            message: u.active
                                ? '${u.name} will no longer be able to log in.'
                                : '${u.name} will be able to log in again.',
                            confirmLabel: u.active ? 'Deactivate' : 'Reactivate',
                            danger: u.active);
                        if (ok && context.mounted) showResult(context, app.users.setActive(me.id, u.id, !u.active));
                      },
                      child: Text(u.active ? 'Deactivate' : 'Reactivate'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
