import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/kpi_controller.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/widgets/file_field.dart';

/// Submit Achievement form (SAMS-REQ-302).
class SubmitAchievementScreen extends StatefulWidget {
  const SubmitAchievementScreen({super.key});

  @override
  State<SubmitAchievementScreen> createState() => _SubmitAchievementScreenState();
}

class _SubmitAchievementScreenState extends State<SubmitAchievementScreen> {
  final _name = TextEditingController();
  AchievementType _type = AchievementType.competition;
  EventLevel _level = EventLevel.university;
  AchievementResult _result = AchievementResult.participant;
  DateTime? _date;
  Attachment? _evidence;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 4),
      lastDate: now,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    final app = context.read<AppController>();
    final r = app.kpi.submit(app.me.id,
        type: _type, name: _name.text, level: _level, result: _result, date: _date, evidence: _evidence);
    if (!r.ok) {
      setState(() => _error = r.message);
      return;
    }
    await messageDialog(context, title: 'Submitted for verification', message: r.message);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final points = KpiController.pointsFor(_type, _result, _level);
    final category = KpiController.categoryFor(_type, _result, _level);
    return Scaffold(
      appBar: AppBar(title: const Text('Submit achievement')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const NoticeBanner(
            icon: Icons.info_outline,
            color: AppColors.info,
            message: 'Your faculty coordinator verifies each claim before it counts toward the university KPI. '
                'Attach a certificate or photo as evidence.',
          ),
          DropdownButtonFormField<AchievementType>(
            value: _type,
            decoration: deco('Type'),
            items: [for (final t in AchievementType.values) DropdownMenuItem(value: t, child: Text(t.label))],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: 12),
          TextField(controller: _name, decoration: deco('Competition or programme name *')),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<EventLevel>(
                  value: _level,
                  decoration: deco('Level'),
                  items: [for (final l in EventLevel.values) DropdownMenuItem(value: l, child: Text(l.label))],
                  onChanged: (v) => setState(() => _level = v ?? _level),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<AchievementResult>(
                  value: _result,
                  isExpanded: true,
                  decoration: deco('Result'),
                  items: [
                    for (final r in AchievementResult.values)
                      DropdownMenuItem(value: r, child: Text(r.label, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setState(() => _result = v ?? _result),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: deco('Date *', prefix: const Icon(Icons.event, size: 18)),
              child: Text(_date == null ? 'Choose date' : fmtDate(_date!),
                  style: TextStyle(color: _date == null ? AppColors.muted : AppColors.text)),
            ),
          ),
          const SizedBox(height: 12),
          FileField(
            label: 'Evidence (certificate or photo)',
            required: true,
            value: _evidence,
            extensions: const ['pdf', 'jpg', 'jpeg', 'png'],
            onChanged: (f) => setState(() => _evidence = f),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('Counts as $category  |  +$points KPI points once verified',
                style: const TextStyle(color: AppColors.accent)),
          ),
          if (_error != null) NoticeBanner(icon: Icons.error_outline, color: AppColors.danger, message: _error!),
          FilledButton(
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _submit,
            child: const Text('Submit for verification'),
          ),
        ],
      ),
    );
  }
}
