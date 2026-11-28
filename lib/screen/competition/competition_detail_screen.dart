import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/result.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/controller/competition_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/competition/competition_form_screen.dart';
import 'package:sams/screen/competition/competition_widgets.dart';

/// Competition details (REQ-206). Students/staff can register a team;
/// the administrator can edit or close entries; coordinators see faculty entries.
class CompetitionDetailScreen extends StatelessWidget {
  final String competitionId;
  const CompetitionDetailScreen({super.key, required this.competitionId});

  Future<void> _register(BuildContext context, Competition c) async {
    final r = await showModalBottomSheet<Result>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _RegisterTeamSheet(competition: c),
    );
    if (r != null && context.mounted) showResult(context, r);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final c = app.competitionById(competitionId);
    if (c == null) {
      return Scaffold(appBar: AppBar(), body: const EmptyState(icon: Icons.error_outline, message: 'Competition not found'));
    }
    final user = app.me;
    final svc = app.competitions;
    final avail = svc.availability(c);
    final isAdmin = user.role == UserRole.admin;
    final match = user.isMember ? svc.match(c, interests: user.interests.toSet(), projects: user.projects) : null;
    final joined = svc.hasJoined(user.id, c.id);
    final eligible = user.isMember && svc.isEligible(c, user);

    return Scaffold(
      appBar: AppBar(title: const Text('Competition'), actions: const [AppBarActions()]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(spacing: 6, children: [
                  StatusChip(c.level.label, AppColors.info),
                  StatusChip(availabilityLabel(avail, c), availabilityColor(avail)),
                ]),
                const SizedBox(height: 10),
                Text(c.name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                Text(c.organizer, style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 12),
                InfoRow('Closes', fmtDate(c.entryDeadline)),
                InfoRow('Event', fmtDate(c.eventDate)),
                InfoRow('Prize', c.prize),
                InfoRow('Eligibility', c.eligibility.label),
                InfoRow('Open to', c.facultiesLabel),
                const SizedBox(height: 10),
                Text(c.description, style: const TextStyle(height: 1.4)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final t in c.tags) TagChip(t, highlighted: match?.matchedTags.contains(t) ?? false)],
                ),
                if (match != null && match.matchPercent > 0) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${match.matchPercent}% match with your interests'
                    '${match.projectName == null ? '' : ' and project ${match.projectName}'}',
                    style: const TextStyle(color: AppColors.success, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          if (isAdmin) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => CompetitionFormScreen(competitionId: c.id))),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonal(
                    style: FilledButton.styleFrom(
                        foregroundColor: c.entriesClosed ? AppColors.success : AppColors.danger),
                    onPressed: () async {
                      final ok = await confirmDialog(context,
                          title: c.entriesClosed ? 'Reopen entries' : 'Close entries',
                          message: c.entriesClosed
                              ? 'Allow new registrations for ${c.name}?'
                              : 'Stop accepting registrations for ${c.name}?');
                      if (!ok || !context.mounted) return;
                      final r = await svc.setEntriesClosed(user.id, c.id, !c.entriesClosed);
                      if (context.mounted) showResult(context, r);
                    },
                    child: Text(c.entriesClosed ? 'Reopen entries' : 'Close entries'),
                  ),
                ),
              ],
            ),
            _matchingProjects(app, c),
          ],
          if (user.isMember) ...[
            const SizedBox(height: 6),
            if (joined)
              const NoticeBanner(
                  icon: Icons.check_circle_outline, color: AppColors.success, message: 'You are registered for this competition.')
            else if (!eligible)
              const NoticeBanner(
                  icon: Icons.block, color: AppColors.warning, message: 'You are not eligible for this competition.')
            else
              FilledButton.icon(
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                icon: const Icon(Icons.how_to_reg),
                label: Text(avail == CompetitionAvailability.closed ? 'Entries closed' : 'Register team'),
                onPressed: avail == CompetitionAvailability.closed ? null : () => _register(context, c),
              ),
          ],
          if (isAdmin || user.role == UserRole.coordinator) _entries(app, c, user),
        ],
      ),
    );
  }

  Widget _matchingProjects(AppController app, Competition c) {
    final list = app.competitions.matchingProjects(c);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle('Matching student projects',
            trailing: const Text('>=60% match', style: TextStyle(fontSize: 12, color: AppColors.muted))),
        if (list.isEmpty) const Text('No matching projects yet.', style: TextStyle(color: AppColors.muted)),
        for (final m in list)
          Panel(
            child: Row(
              children: [
                UserAvatar(m.$1.name),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.$2.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${m.$1.name}  |  ${m.$1.faculty}  |  ${m.$2.category}',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                Text('${m.$3}%', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _entries(AppController app, Competition c, AppUser user) {
    final entries = user.role == UserRole.coordinator
        ? app.competitions.entriesOfFaculty(user.faculty, c.id)
        : app.competitions.entriesFor(c.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(user.role == UserRole.coordinator
            ? 'Entries from ${user.faculty} (${entries.length})'
            : 'Registered teams (${entries.length})'),
        if (entries.isEmpty) const Text('No registrations yet.', style: TextStyle(color: AppColors.muted)),
        for (final e in entries)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Team ${e.teamName}', style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  'Lead: ${app.userById(e.userId)?.name ?? e.userId}'
                  '${e.members.isEmpty ? '' : '  |  Members: ${e.members.join(', ')}'}'
                  '  |  ${fmtDate(e.registeredAt)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// "Register team" bottom sheet (wireframe 4.1.2).
class _RegisterTeamSheet extends StatefulWidget {
  final Competition competition;
  const _RegisterTeamSheet({required this.competition});

  @override
  State<_RegisterTeamSheet> createState() => _RegisterTeamSheetState();
}

class _RegisterTeamSheetState extends State<_RegisterTeamSheet> {
  final _team = TextEditingController();
  final _members = TextEditingController();
  String? _projectId;
  String? _error;
  bool _saving = false;

  Future<void> _confirm() async {
    final app = context.read<AppController>();
    setState(() {
      _saving = true;
      _error = null;
    });
    final r = await app.competitions.register(
      app.me.id,
      widget.competition.id,
      teamName: _team.text,
      projectId: _projectId,
      members: _members.text.split(RegExp(r'[,\s]+')),
    );
    if (!mounted) return;
    if (r.ok) {
      Navigator.pop(context, r);
    } else {
      setState(() {
        _saving = false;
        _error = r.message;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    final user = context.read<AppController>().me;
    if (user.projects.isNotEmpty) {
      _projectId = user.projects.first.id;
      _team.text = user.projects.first.name;
    }
  }

  @override
  void dispose() {
    _team.dispose();
    _members.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppController>();
    final user = app.me;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Register team', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          Text(widget.competition.name, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 14),
          DropdownButtonFormField<String?>(
            value: _projectId,
            decoration: deco('Project'),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('No project')),
              for (final p in user.projects) DropdownMenuItem<String?>(value: p.id, child: Text(p.name)),
            ],
            onChanged: (v) => setState(() => _projectId = v),
          ),
          const SizedBox(height: 10),
          TextField(controller: _team, decoration: deco('Team name')),
          const SizedBox(height: 10),
          TextField(
            controller: _members,
            textCapitalization: TextCapitalization.characters,
            decoration: deco('Other members (matric nos.)',
                hint: 'CB23012, CB22107', helper: 'Up to ${CompetitionController.maxTeamSize - 1} people, separated by commas'),
          ),
          if (_error != null)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: AppColors.danger))),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _saving ? null : _confirm,
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Confirm registration'),
          ),
        ],
      ),
    );
  }
}
