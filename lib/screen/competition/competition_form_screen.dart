import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/config.dart';
import 'package:sams/core/format.dart';
import 'package:sams/core/result.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/controller/competition_controller.dart';
import 'package:sams/screen/widgets/common.dart';

/// New / edit competition (REQ-201, 203, 204; UC-200 A1, A4).
class CompetitionFormScreen extends StatefulWidget {
  final String? competitionId;
  const CompetitionFormScreen({super.key, this.competitionId});

  @override
  State<CompetitionFormScreen> createState() => _CompetitionFormScreenState();
}

class _CompetitionFormScreenState extends State<CompetitionFormScreen> {
  late final CompetitionDraft _d;
  final _name = TextEditingController();
  final _organizer = TextEditingController();
  final _prize = TextEditingController();
  final _description = TextEditingController();
  String? _error;
  bool _saving = false;

  bool get _editing => widget.competitionId != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.competitionId == null ? null : context.read<AppController>().competitionById(widget.competitionId!);
    _d = existing == null ? CompetitionDraft() : CompetitionDraft.from(existing);
    _name.text = _d.name;
    _organizer.text = _d.organizer;
    _prize.text = _d.prize;
    _description.text = _d.description;
  }

  @override
  void dispose() {
    _name.dispose();
    _organizer.dispose();
    _prize.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool deadline) async {
    final now = DateTime.now();
    // New competitions can't start with a deadline in the past (validated too).
    final first = _editing ? DateTime(now.year - 1) : DateTime(now.year, now.month, now.day);
    var initial = (deadline ? _d.entryDeadline : _d.eventDate) ?? now.add(const Duration(days: 14));
    if (initial.isBefore(first)) initial = first;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (deadline) {
        _d.entryDeadline = picked;
      } else {
        _d.eventDate = picked;
      }
    });
  }

  Future<void> _save() async {
    final app = context.read<AppController>();
    _d
      ..name = _name.text
      ..organizer = _organizer.text
      ..prize = _prize.text
      ..description = _description.text;
    setState(() {
      _saving = true;
      _error = null;
    });
    final r = _editing
        ? await app.competitions.update(app.me.id, widget.competitionId!, _d)
        : await app.competitions.create(app.me.id, _d);
    if (!mounted) return;
    if (!r.ok) {
      setState(() {
        _saving = false;
        _error = r.message;
      });
      return;
    }
    showResult(context, Result.ok(_editing ? 'Competition updated.' : 'Competition saved.'));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final faculties = context.read<AppController>().facultyCodes;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit competition' : 'New competition')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            maxLength: CompetitionController.maxNameLength,
            decoration: deco('Name *'),
          ),
          const SizedBox(height: 12),
          TextField(controller: _organizer, decoration: deco('Organizer *')),
          const SizedBox(height: 12),
          DropdownButtonFormField<EventLevel>(
            value: _d.level,
            decoration: deco('Level'),
            items: [for (final l in EventLevel.values) DropdownMenuItem(value: l, child: Text(l.label))],
            onChanged: (v) => setState(() => _d.level = v ?? _d.level),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _dateField('Entries close *', _d.entryDeadline, () => _pickDate(true))),
              const SizedBox(width: 10),
              Expanded(child: _dateField('Event date *', _d.eventDate, () => _pickDate(false))),
            ],
          ),
          const SizedBox(height: 12),
          TextField(controller: _prize, decoration: deco('Prize / reward *', hint: 'RM5,000 + mentorship')),
          const SizedBox(height: 12),
          TextField(
            controller: _description,
            maxLines: 4,
            maxLength: CompetitionController.maxDescriptionLength,
            decoration: deco('Description *'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Eligibility>(
            value: _d.eligibility,
            decoration: deco('Eligibility'),
            items: [for (final e in Eligibility.values) DropdownMenuItem(value: e, child: Text(e.label))],
            onChanged: (v) => setState(() => _d.eligibility = v ?? _d.eligibility),
          ),
          const SectionTitle('Open to faculties'),
          const Text('Leave empty for all faculties.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 6),
          TagSelector(options: faculties, selected: _d.faculties, onChanged: (v) => setState(() => _d.faculties = v)),
          const SectionTitle('Tags *'),
          const Text('Used to match student interests and projects.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 6),
          TagSelector(options: AppConfig.tags, selected: _d.tags, onChanged: (v) => setState(() => _d.tags = v)),
          const SizedBox(height: 16),
          if (_error != null) NoticeBanner(icon: Icons.error_outline, color: AppColors.danger, message: _error!),
          FilledButton(
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_editing ? 'Save changes' : 'Save competition'),
          ),
        ],
      ),
    );
  }

  Widget _dateField(String label, DateTime? value, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: InputDecorator(
          decoration: deco(label, prefix: const Icon(Icons.event, size: 18)),
          child: Text(value == null ? 'dd/mm/yyyy' : fmtDate(value),
              style: TextStyle(color: value == null ? AppColors.muted : AppColors.text)),
        ),
      );
}
