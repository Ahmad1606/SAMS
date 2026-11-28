import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/config.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/widgets/file_field.dart';
import 'package:sams/screen/company/company_detail_screen.dart';

/// Three-step company registration (SAMS-REQ-103..106) and
/// "Upload revision & resubmit" (SAMS-REQ-109) when [companyId] is given.
class RegisterCompanyScreen extends StatefulWidget {
  final String? companyId;
  const RegisterCompanyScreen({super.key, this.companyId});

  @override
  State<RegisterCompanyScreen> createState() => _RegisterCompanyScreenState();
}

class _RegisterCompanyScreenState extends State<RegisterCompanyScreen> {
  late final CompanyDraft _d;
  int _step = 0;
  String? _error;
  final _name = TextEditingController();
  final _nature = TextEditingController();
  final _address = TextEditingController();

  bool get _isResubmit => widget.companyId != null;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppController>();
    final existing = widget.companyId == null ? null : app.companyById(widget.companyId!);
    if (existing != null) {
      _d = CompanyDraft.from(existing);
    } else {
      final me = app.me;
      _d = CompanyDraft()..partners = [Partner(matric: me.id, name: me.name, share: 100, isOwner: true)];
    }
    _name.text = _d.name;
    _nature.text = _d.nature;
    _address.text = _d.address;
  }

  @override
  void dispose() {
    _name.dispose();
    _nature.dispose();
    _address.dispose();
    super.dispose();
  }

  void _syncText() {
    _d
      ..name = _name.text
      ..nature = _nature.text
      ..address = _address.text;
  }

  void _next() {
    final svc = context.read<AppController>().companies;
    _syncText();
    final error = switch (_step) {
      0 => svc.validateDetails(_d, excludeId: widget.companyId),
      1 => svc.validatePartners(_d),
      _ => null,
    };
    setState(() {
      _error = error;
      if (error == null && _step < 2) _step++;
    });
  }

  Future<void> _submit() async {
    final app = context.read<AppController>();
    _syncText();
    final docError = app.companies.validateDocuments(_d);
    if (docError != null) {
      setState(() => _error = docError);
      return;
    }
    final r = _isResubmit
        ? app.companies.resubmit(app.me.id, widget.companyId!, _d)
        : app.companies.submit(app.me.id, _d);
    if (!r.ok) {
      setState(() => _error = r.message);
      return;
    }
    final id = _isResubmit ? widget.companyId! : r.message;
    await messageDialog(context,
        title: _isResubmit ? 'Revision submitted' : 'Submitted to PUPUK',
        message: _isResubmit
            ? 'Your application is back with PUPUK for review.'
            : 'Your application was saved as "Submitted". Follow its progress on the status timeline.');
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => CompanyDetailScreen(companyId: id)));
  }

  Future<void> _partnerDialog([int? index]) async {
    final app = context.read<AppController>();
    final existing = index == null ? null : _d.partners[index];
    final matric = TextEditingController(text: existing?.matric ?? '');
    final name = TextEditingController(text: existing?.name ?? '');
    final share = TextEditingController(text: existing == null ? '' : _fmtShare(existing.share));
    final result = await showDialog<Partner>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add partner' : 'Edit partner'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: matric,
              enabled: !(existing?.isOwner ?? false),
              textCapitalization: TextCapitalization.characters,
              decoration: deco('Matric / staff number'),
              onChanged: (v) {
                final u = app.userById(v.trim().toUpperCase());
                if (u != null) name.text = u.name;
              },
            ),
            const SizedBox(height: 10),
            TextField(controller: name, enabled: !(existing?.isOwner ?? false), decoration: deco('Full name')),
            const SizedBox(height: 10),
            TextField(
              controller: share,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: deco('Share (%)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(
              ctx,
              Partner(
                matric: matric.text.trim().toUpperCase(),
                name: name.text.trim(),
                share: double.tryParse(share.text.trim()) ?? 0,
                isOwner: existing?.isOwner ?? false,
              ),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null) return;
    setState(() {
      if (index == null) {
        _d.partners.add(result);
      } else {
        _d.partners[index] = result;
      }
      _error = null;
    });
  }

  String _fmtShare(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    const titles = ['Business', 'Owners', 'Documents'];
    return Scaffold(
      appBar: AppBar(title: Text(_isResubmit ? 'Revise application' : 'Register company')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: i <= _step ? AppColors.primary : AppColors.surface2,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('${i + 1}. ${titles[i]}',
                            style: TextStyle(fontSize: 12, color: i == _step ? AppColors.text : AppColors.muted)),
                      ],
                    ),
                  ),
                  if (i < 2) const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_isResubmit && context.read<AppController>().companyById(widget.companyId!)?.remark != null)
                  NoticeBanner(
                    icon: Icons.info_outline,
                    color: AppColors.warning,
                    message: 'PUPUK remark: ${context.read<AppController>().companyById(widget.companyId!)!.remark}',
                  ),
                if (_step == 0) ..._stepDetails(),
                if (_step == 1) ..._stepOwners(),
                if (_step == 2) ..._stepDocuments(),
                if (_error != null)
                  NoticeBanner(icon: Icons.error_outline, color: AppColors.danger, message: _error!),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (_step > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      _step--;
                      _error = null;
                    }),
                    child: const Text('Back'),
                  ),
                ),
              if (_step > 0) const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: _step < 2 ? _next : _submit,
                  child: Text(switch (_step) {
                    0 => 'Next: owners',
                    1 => 'Next: documents',
                    _ => _isResubmit ? 'Upload revision & resubmit' : 'Submit to PUPUK',
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _stepDetails() => [
        const Text('Business details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Use the exact name you plan to register with SSM.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 14),
        TextField(controller: _name, decoration: deco('Business name *')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _d.type,
          decoration: deco('Business type *'),
          items: [for (final t in AppConfig.businessTypes) DropdownMenuItem(value: t, child: Text(t))],
          onChanged: (v) => setState(() => _d.type = v ?? _d.type),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _d.category,
          decoration: deco('Category *'),
          items: [for (final t in AppConfig.businessCategories) DropdownMenuItem(value: t, child: Text(t))],
          onChanged: (v) => setState(() => _d.category = v ?? _d.category),
        ),
        const SizedBox(height: 12),
        TextField(controller: _nature, decoration: deco('Nature of business *', hint: 'e.g. Campus food delivery')),
        const SizedBox(height: 12),
        TextField(controller: _address, maxLines: 2, decoration: deco('Business address *')),
      ];

  List<Widget> _stepOwners() {
    final total = _d.totalShare;
    final ok = (total - 100).abs() <= 0.01;
    return [
      const Text('Owners and shares', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(_d.type == 'Sole proprietorship'
              ? 'A sole proprietorship has one owner with 100% share.'
              : 'Add every partner with their matric number. Shares must total 100%.',
          style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      const SizedBox(height: 12),
      for (var i = 0; i < _d.partners.length; i++)
        Panel(
          onTap: () => _partnerDialog(i),
          child: Row(
            children: [
              UserAvatar(_d.partners[i].name.isEmpty ? '?' : _d.partners[i].name),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_d.partners[i].name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('${_d.partners[i].matric}  |  ${_d.partners[i].isOwner ? 'Owner' : 'Partner'}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
              Text('${_fmtShare(_d.partners[i].share)}%', style: const TextStyle(fontWeight: FontWeight.bold)),
              if (!_d.partners[i].isOwner)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() => _d.partners.removeAt(i)),
                ),
            ],
          ),
        ),
      OutlinedButton.icon(
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Add partner'),
        onPressed: _d.type == 'Sole proprietorship' ? null : () => _partnerDialog(),
      ),
      const SizedBox(height: 12),
      Text('Total shares: ${_fmtShare(total)}%',
          style: TextStyle(fontWeight: FontWeight.bold, color: ok ? AppColors.success : AppColors.danger)),
    ];
  }

  List<Widget> _stepDocuments() => [
        const Text('Documents', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('PDF or image files.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 12),
        FileField(
          label: 'Business plan',
          required: true,
          value: _d.businessPlan,
          extensions: const ['pdf', 'doc', 'docx'],
          onChanged: (f) => setState(() => _d.businessPlan = f),
        ),
        FileField(
          label: 'IC copy (all owners)',
          required: true,
          value: _d.icCopy,
          extensions: const ['pdf', 'jpg', 'jpeg', 'png'],
          onChanged: (f) => setState(() => _d.icCopy = f),
        ),
        FileField(
          label: 'Other supporting document (optional)',
          value: _d.otherDocs.isEmpty ? null : _d.otherDocs.first,
          onChanged: (f) => setState(() => _d.otherDocs = f == null ? [] : [f]),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _d.declaration,
          onChanged: (v) => setState(() => _d.declaration = v ?? false),
          title: const Text('I confirm the information is true and I authorise PUPUK to submit it to SSM for registration.',
              style: TextStyle(fontSize: 13)),
        ),
        const SizedBox(height: 8),
        Panel(
          color: AppColors.surface2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Summary', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              InfoRow('Name', _d.name),
              InfoRow('Type', _d.type),
              InfoRow('Category', _d.category),
              InfoRow('Owners', '${_d.partners.length}'),
            ],
          ),
        ),
      ];
}
