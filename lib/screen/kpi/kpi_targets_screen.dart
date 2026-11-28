import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/theme.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';

/// KPI targets & alerts (SAMS-REQ-306, 307; UC-300 A2).
class KpiTargetsScreen extends StatefulWidget {
  const KpiTargetsScreen({super.key});

  @override
  State<KpiTargetsScreen> createState() => _KpiTargetsScreenState();
}

class _KpiTargetsScreenState extends State<KpiTargetsScreen> {
  final Map<String, TextEditingController> _targets = {};
  final _threshold = TextEditingController();

  @override
  void initState() {
    super.initState();
    final app = context.read<AppController>();
    for (final f in app.faculties) {
      _targets[f.code] = TextEditingController(text: '${f.kpiTarget}');
    }
    _threshold.text = '${app.kpi.alertThreshold}';
  }

  @override
  void dispose() {
    for (final c in _targets.values) {
      c.dispose();
    }
    _threshold.dispose();
    super.dispose();
  }

  void _save() {
    final app = context.read<AppController>();
    final targets = {for (final e in _targets.entries) e.key: int.tryParse(e.value.text.trim()) ?? 0};
    final threshold = int.tryParse(_threshold.text.trim()) ?? 0;
    showResult(context, app.kpi.saveTargets(app.me.id, targets, threshold));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final attainment = {for (final f in app.kpi.facultyAttainment()) f.code: f};
    final below = app.kpi.underperforming();

    return Scaffold(
      appBar: AppBar(title: const Text('KPI targets & alerts')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            child: Column(
              children: [
                const Row(
                  children: [
                    Expanded(flex: 3, child: Text('Faculty', style: TextStyle(fontSize: 12, color: AppColors.muted))),
                    Expanded(flex: 2, child: Text('Points', style: TextStyle(fontSize: 12, color: AppColors.muted))),
                    Expanded(flex: 2, child: Text('Target', style: TextStyle(fontSize: 12, color: AppColors.muted))),
                    Expanded(flex: 2, child: Text('Attain.', textAlign: TextAlign.right, style: TextStyle(fontSize: 12, color: AppColors.muted))),
                  ],
                ),
                const Divider(),
                for (final e in _targets.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600))),
                        Expanded(flex: 2, child: Text('${attainment[e.key]?.points ?? 0}')),
                        Expanded(
                          flex: 2,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: TextField(
                              controller: e.value,
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '${(attainment[e.key]?.percent ?? 0).toStringAsFixed(0)}%',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: (attainment[e.key]?.belowThreshold ?? false) ? AppColors.danger : AppColors.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          TextField(
            controller: _threshold,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: deco('Alert when a faculty is below (%)'),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _save, child: const Text('Save targets')),
          const SectionTitle('Alerts'),
          if (below.isEmpty)
            const NoticeBanner(icon: Icons.check_circle_outline, color: AppColors.success, message: 'All faculties are at or above the threshold.')
          else ...[
            NoticeBanner(
              icon: Icons.warning_amber_rounded,
              color: AppColors.warning,
              message: '${below.length} faculty(ies) are under ${app.kpi.alertThreshold}%: '
                  '${below.map((f) => '${f.code} (${f.percent.toStringAsFixed(0)}%)').join(', ')}',
            ),
            for (final f in below)
              Panel(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(f.code, style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text('${f.points}/${f.target} points  |  ${f.percent.toStringAsFixed(0)}%',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.notifications_active_outlined, size: 18),
                      label: const Text('Notify'),
                      onPressed: () => showResult(context, app.kpi.sendAlert(app.me.id, f.code)),
                    ),
                  ],
                ),
              ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: const Color(0xFF3B2A00)),
              icon: const Icon(Icons.campaign),
              label: Text('Notify ${below.length} faculty coordinator group(s)'),
              onPressed: () => showResult(context, app.kpi.alertAllUnderperforming(app.me.id)),
            ),
          ],
        ],
      ),
    );
  }
}
