import 'package:flutter/material.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';

/// Registration progress timeline with the date of each stage (REQ-107).
class StatusTimeline extends StatelessWidget {
  final Company company;
  const StatusTimeline({super.key, required this.company});

  static const _path = [
    CompanyStatus.submitted,
    CompanyStatus.underReview,
    CompanyStatus.endorsed,
    CompanyStatus.ssmProcessing,
    CompanyStatus.ssmRegistered,
  ];

  static const _hints = {
    CompanyStatus.submitted: 'Application received by PUPUK',
    CompanyStatus.underReview: 'PUPUK is checking your documents',
    CompanyStatus.endorsed: 'Endorsed by PUPUK for SSM',
    CompanyStatus.ssmProcessing: 'Submitted to SSM',
    CompanyStatus.ssmRegistered: 'Registered with SSM',
  };

  @override
  Widget build(BuildContext context) {
    final returned = company.status == CompanyStatus.returned;
    final currentIndex = returned ? 1 : _path.indexOf(company.status);
    final steps = <Widget>[];
    for (var i = 0; i < _path.length; i++) {
      final s = _path[i];
      final done = i <= currentIndex && !(returned && i == 1);
      final current = i == currentIndex && !returned;
      final date = company.dateOf(s);
      steps.add(_step(
        title: s.label,
        subtitle: done && date != null ? fmtDate(date) : _hints[s]!,
        state: done ? (current && s != CompanyStatus.ssmRegistered ? _S.current : _S.done) : _S.todo,
        last: i == _path.length - 1 && !returned,
      ));
      if (returned && i == 1) {
        steps.add(_step(
          title: CompanyStatus.returned.label,
          subtitle: '${fmtDate(company.dateOf(CompanyStatus.returned) ?? DateTime.now())}'
              '${company.remark == null ? '' : ' - ${company.remark}'}',
          state: _S.error,
          last: false,
        ));
      }
    }
    return Column(children: steps);
  }

  Widget _step({required String title, required String subtitle, required _S state, required bool last}) {
    final color = switch (state) {
      _S.done => AppColors.success,
      _S.current => AppColors.primary,
      _S.error => AppColors.danger,
      _S.todo => AppColors.muted,
    };
    final icon = switch (state) {
      _S.done => Icons.check,
      _S.current => Icons.more_horiz,
      _S.error => Icons.priority_high,
      _S.todo => Icons.circle_outlined,
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: state == _S.todo ? AppColors.surface2 : color,
                child: Icon(icon, size: 14, color: state == _S.todo ? AppColors.muted : AppColors.bg),
              ),
              if (!last) Expanded(child: Container(width: 2, color: AppColors.border)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: state == _S.todo ? AppColors.muted : AppColors.text)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _S { done, current, error, todo }
