import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/result.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/charts.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/widgets/file_field.dart';
import 'package:sams/screen/widgets/status_timeline.dart';
import 'package:sams/screen/bulletin/bulletin_form_screen.dart';
import 'package:sams/screen/company/register_company_screen.dart';

/// Company / application detail with status timeline (REQ-107), admin review
/// actions (REQ-111, 112) and monthly business progress (REQ-301).
class CompanyDetailScreen extends StatelessWidget {
  final String companyId;
  const CompanyDetailScreen({super.key, required this.companyId});

  Future<void> _run(BuildContext context, Result Function() action, {String? confirm}) async {
    if (confirm != null) {
      final ok = await confirmDialog(context, title: 'Confirm', message: confirm);
      if (!ok || !context.mounted) return;
    }
    showResult(context, action());
  }

  Future<void> _return(BuildContext context, AppController app, Company c) async {
    final remark = await textInputDialog(context,
        title: 'Return for revision', label: 'Remark to applicant', hint: 'What needs to be fixed?', confirmLabel: 'Return');
    if (remark == null || !context.mounted) return;
    showResult(context, app.companies.returnForRevision(app.me.id, c.id, remark));
  }

  Future<void> _confirmSsm(BuildContext context, AppController app, Company c) async {
    final number = await textInputDialog(context,
        title: 'Confirm SSM registration',
        label: 'SSM registration number',
        hint: '12 digits, e.g. 202601012345',
        confirmLabel: 'Confirm',
        danger: false);
    if (number == null || !context.mounted) return;
    final r = app.companies.confirmSsm(app.me.id, c.id, number);
    if (r.ok) {
      showResult(context, r);
    } else {
      await messageDialog(context, title: 'Invalid SSM number', message: r.message, success: false);
    }
  }

  Future<void> _logProgress(BuildContext context, AppController app, Company c) async {
    final r = await showModalBottomSheet<Result>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _LogProgressSheet(company: c),
    );
    if (r != null && context.mounted) showResult(context, r);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final c = app.companyById(companyId);
    if (c == null) {
      return Scaffold(appBar: AppBar(), body: const EmptyState(icon: Icons.error_outline, message: 'Company not found'));
    }
    final me = app.me;
    final isAdmin = me.role == UserRole.admin;
    final isApplicant = c.ownerId == me.id;
    final involved = c.involves(me.id);
    final owner = app.userById(c.ownerId);

    return Scaffold(
      appBar: AppBar(title: Text(c.name), actions: const [AppBarActions()]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(c.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ),
                    StatusChip(c.status.label, companyStatusColor(c.status)),
                  ],
                ),
                Text('${c.type}  |  ${c.category}', style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 10),
                InfoRow('Applicant', '${owner?.name ?? c.ownerId} (${c.ownerId})'),
                InfoRow('Faculty', app.facultyName(owner?.faculty ?? '-')),
                InfoRow('Nature', c.nature),
                InfoRow('Address', c.address),
                InfoRow('Submitted', fmtDate(c.submittedAt)),
                if (c.ssmNumber != null) InfoRow('SSM number', c.ssmNumber!, valueColor: AppColors.success, bold: true),
              ],
            ),
          ),
          if (c.status == CompanyStatus.returned && c.remark != null)
            NoticeBanner(
              icon: Icons.assignment_return_outlined,
              color: AppColors.danger,
              message: 'Returned for revision: ${c.remark}',
            ),
          if (isApplicant && c.status == CompanyStatus.returned)
            FilledButton.icon(
              icon: const Icon(Icons.upload),
              label: const Text('Upload revision & resubmit'),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => RegisterCompanyScreen(companyId: c.id))),
            ),
          if (isAdmin) _adminActions(context, app, c),
          const SectionTitle('Registration progress'),
          Panel(child: StatusTimeline(company: c)),
          SectionTitle('Owners (${c.partners.length})'),
          for (final p in c.partners)
            Panel(
              child: Row(
                children: [
                  UserAvatar(p.name),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${p.matric}  |  ${p.isOwner ? 'Owner' : 'Partner'}',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  Text('${p.share.toStringAsFixed(p.share == p.share.roundToDouble() ? 0 : 1)}%',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          const SectionTitle('Documents'),
          if (c.businessPlan != null) _doc('Business plan', c.businessPlan!),
          if (c.icCopy != null) _doc('IC copy', c.icCopy!),
          for (final d in c.otherDocs) _doc('Supporting document', d),
          if (c.status == CompanyStatus.ssmRegistered) ..._progress(context, app, c, involved),
        ],
      ),
    );
  }

  Widget _doc(String label, Attachment a) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 4),
            AttachmentView(a, height: 120),
          ],
        ),
      );

  Widget _adminActions(BuildContext context, AppController app, Company c) {
    final id = app.me.id;
    final svc = app.companies;
    final buttons = <Widget>[];
    switch (c.status) {
      case CompanyStatus.submitted:
        buttons.add(FilledButton(onPressed: () => _run(context, () => svc.startReview(id, c.id)), child: const Text('Start review')));
        buttons.add(_returnButton(context, app, c));
        break;
      case CompanyStatus.underReview:
        buttons.add(_returnButton(context, app, c));
        buttons.add(FilledButton(
            onPressed: () => _run(context, () => svc.endorse(id, c.id), confirm: 'Endorse ${c.name} for SSM registration?'),
            child: const Text('Endorse for SSM')));
        break;
      case CompanyStatus.endorsed:
        buttons.add(FilledButton(
            onPressed: () => _run(context, () => svc.markSubmittedToSsm(id, c.id), confirm: 'Mark ${c.name} as submitted to SSM?'),
            child: const Text('Mark as submitted to SSM')));
        break;
      case CompanyStatus.ssmProcessing:
        buttons.add(FilledButton(onPressed: () => _confirmSsm(context, app, c), child: const Text('Confirm SSM registration')));
        break;
      case CompanyStatus.ssmRegistered:
        buttons.add(OutlinedButton.icon(
          icon: const Icon(Icons.campaign_outlined),
          label: const Text('Create promotion post'),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => BulletinFormScreen(
              initial: app.bulletins.promotionFor(
                headline: '${c.name} is now SSM registered',
                body: 'Congratulations to ${app.userById(c.ownerId)?.name ?? c.ownerId} on registering ${c.name} '
                    '(${c.category}) with SSM through PUPUK.',
              ),
            ),
          )),
        ));
        break;
      case CompanyStatus.returned:
        buttons.add(const Text('Waiting for the applicant to resubmit.', style: TextStyle(color: AppColors.muted)));
        break;
    }
    return Panel(
      color: AppColors.surface2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('PUPUK actions', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: buttons),
        ],
      ),
    );
  }

  Widget _returnButton(BuildContext context, AppController app, Company c) => OutlinedButton(
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
        onPressed: () => _return(context, app, c),
        child: const Text('Return for revision'),
      );

  List<Widget> _progress(BuildContext context, AppController app, Company c, bool involved) {
    final entries = c.sortedProgress;
    final recent = entries.length > 6 ? entries.sublist(entries.length - 6) : entries;
    final latest = entries.isEmpty ? null : entries.last;
    return [
      SectionTitle('Business progress',
          trailing: involved
              ? TextButton.icon(
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Log month'),
                  onPressed: () => _logProgress(context, app, c),
                )
              : null),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Monthly revenue (RM)', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 10),
            ColumnChart(
              data: [
                for (final e in recent)
                  KpiSlice(shortMonth(e.month), e.revenue,
                      '${monthLabel(e.year, e.month)}: ${rm(e.revenue)}, ${e.employees} staff'),
              ],
              format: compactMoney,
            ),
            const Divider(height: 24),
            InfoRow('Latest month',
                latest == null ? '-' : '${monthLabel(latest.year, latest.month)}: ${rm(latest.revenue)}, ${latest.employees} staff'),
            InfoRow('Total logged', rm(app.companies.totalRevenue(c)), bold: true),
          ],
        ),
      ),
    ];
  }
}

/// "Log Monthly Progress" sheet (wireframe 4.1.3).
class _LogProgressSheet extends StatefulWidget {
  final Company company;
  const _LogProgressSheet({required this.company});

  @override
  State<_LogProgressSheet> createState() => _LogProgressSheetState();
}

class _LogProgressSheetState extends State<_LogProgressSheet> {
  final _revenue = TextEditingController();
  final _employees = TextEditingController();
  late DateTime _month;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  @override
  void dispose() {
    _revenue.dispose();
    _employees.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final months = [for (var i = 0; i < 12; i++) DateTime(now.year, now.month - i)];
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Log monthly progress - ${widget.company.name}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          DropdownButtonFormField<DateTime>(
            value: _month,
            decoration: deco('Month'),
            items: [for (final m in months) DropdownMenuItem(value: m, child: Text(monthLabel(m.year, m.month)))],
            onChanged: (v) => setState(() => _month = v ?? _month),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _revenue,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            decoration: deco('Revenue (RM)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _employees,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: deco('Employee count'),
          ),
          if (_error != null)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: AppColors.danger))),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final revenue = double.tryParse(_revenue.text.trim());
              final employees = int.tryParse(_employees.text.trim());
              if (revenue == null || employees == null) {
                setState(() => _error = 'Please enter revenue and employee count.');
                return;
              }
              final app = context.read<AppController>();
              final r = app.companies.logProgress(app.me.id, widget.company.id,
                  year: _month.year, month: _month.month, revenue: revenue, employees: employees);
              if (r.ok) {
                Navigator.pop(context, r);
              } else {
                setState(() => _error = r.message);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
