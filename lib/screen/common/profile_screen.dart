import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/config.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';

/// Profile: interests and projects used for recommendations (SAMS-REQ-102).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editProject(BuildContext context, [Project? p]) async {
    final app = context.read<AppController>();
    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ProjectSheet(project: p),
    );
    if (result == null || !context.mounted) return;
    showResult(
      context,
      app.users.saveProject(app.me.id,
          projectId: p?.id, name: result['name']!, category: result['category']!, description: result['description']!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final user = app.me;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            child: Row(
              children: [
                UserAvatar(user.name, radius: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      Text('${user.id}  |  ${user.role.label}', style: const TextStyle(color: AppColors.muted)),
                      Text(app.facultyName(user.faculty), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      Text(user.email, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (user.isMember) ...[
            const SectionTitle('Interests'),
            const Text('Used to recommend competitions that suit you.',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 8),
            TagSelector(
              options: AppConfig.tags,
              selected: user.interests,
              onChanged: (v) => app.users.setInterests(user.id, v),
            ),
            SectionTitle('Projects',
                trailing: TextButton.icon(
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add project'),
                  onPressed: () => _editProject(context),
                )),
            if (user.projects.isEmpty)
              const EmptyState(icon: Icons.lightbulb_outline, message: 'Add a project to get better competition matches.'),
            for (final p in user.projects)
              Panel(
                onTap: () => _editProject(context, p),
                child: Row(
                  children: [
                    const Icon(Icons.lightbulb_outline, color: AppColors.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          if (p.description.isNotEmpty)
                            Text(p.description, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                          const SizedBox(height: 4),
                          TagChip(p.category),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final ok = await confirmDialog(context,
                            title: 'Remove project', message: 'Remove ${p.name}?', confirmLabel: 'Remove', danger: true);
                        if (ok && context.mounted) showResult(context, app.users.removeProject(user.id, p.id));
                      },
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
            onPressed: () {
              Navigator.of(context).popUntil((r) => r.isFirst);
              app.logout();
            },
          ),
        ],
      ),
    );
  }
}

class _ProjectSheet extends StatefulWidget {
  final Project? project;
  const _ProjectSheet({this.project});

  @override
  State<_ProjectSheet> createState() => _ProjectSheetState();
}

class _ProjectSheetState extends State<_ProjectSheet> {
  late final _name = TextEditingController(text: widget.project?.name ?? '');
  late final _desc = TextEditingController(text: widget.project?.description ?? '');
  late String _category = widget.project?.category ?? AppConfig.tags.first;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.project == null ? 'Add project' : 'Edit project',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(controller: _name, decoration: deco('Project name', error: _error)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _category,
            decoration: deco('Category'),
            items: [for (final t in AppConfig.tags) DropdownMenuItem(value: t, child: Text(t))],
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          const SizedBox(height: 10),
          TextField(controller: _desc, maxLines: 2, decoration: deco('Short description')),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              if (_name.text.trim().isEmpty) {
                setState(() => _error = 'Project name is required');
                return;
              }
              Navigator.pop(context, {'name': _name.text, 'category': _category, 'description': _desc.text});
            },
            child: const Text('Save project'),
          ),
        ],
      ),
    );
  }
}
