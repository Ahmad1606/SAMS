import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/result.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/widgets/file_field.dart';

/// New / edit post (REQ-401, 403, 404). [initial] pre-fills a promotion draft.
class BulletinFormScreen extends StatefulWidget {
  final String? bulletinId;
  final BulletinDraft? initial;
  const BulletinFormScreen({super.key, this.bulletinId, this.initial});

  @override
  State<BulletinFormScreen> createState() => _BulletinFormScreenState();
}

class _BulletinFormScreenState extends State<BulletinFormScreen> {
  late final BulletinDraft _d;
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _link = TextEditingController();
  String? _error;

  bool get _editing => widget.bulletinId != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.bulletinId == null ? null : context.read<AppController>().bulletinById(widget.bulletinId!);
    _d = existing != null ? BulletinDraft.from(existing) : (widget.initial ?? BulletinDraft());
    _title.text = _d.title;
    _body.text = _d.body;
    _link.text = _d.link;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _link.dispose();
    super.dispose();
  }

  void _save() {
    final app = context.read<AppController>();
    _d
      ..title = _title.text
      ..body = _body.text
      ..link = _link.text;
    final Result r = _editing
        ? app.bulletins.update(app.me.id, widget.bulletinId!, _d)
        : app.bulletins.create(app.me.id, _d);
    if (!r.ok) {
      setState(() => _error = r.message);
      return;
    }
    showResult(context, r);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final faculties = context.read<AppController>().faculties;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit post' : 'New post')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<BulletinCategory>(
            value: _d.category,
            decoration: deco('Category'),
            items: [for (final c in BulletinCategory.values) DropdownMenuItem(value: c, child: Text(c.label))],
            onChanged: (v) => setState(() => _d.category = v ?? _d.category),
          ),
          const SizedBox(height: 12),
          TextField(controller: _title, decoration: deco('Headline *')),
          const SizedBox(height: 12),
          TextField(controller: _body, maxLines: 6, decoration: deco('Body *')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            value: _d.audience,
            isExpanded: true,
            decoration: deco('Audience'),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('All UMPSA')),
              for (final f in faculties)
                DropdownMenuItem<String?>(value: f.code, child: Text('${f.code} - ${f.name}', overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _d.audience = v),
          ),
          const SizedBox(height: 12),
          TextField(controller: _link, keyboardType: TextInputType.url, decoration: deco('Link (optional)', hint: 'https://')),
          const SizedBox(height: 12),
          FileField(
            label: 'Cover image (optional, under 600 KB)',
            value: _d.cover,
            extensions: const ['jpg', 'jpeg', 'png', 'gif', 'webp'],
            onChanged: (f) => setState(() => _d.cover = f),
          ),
          if (_d.cover != null && _d.cover!.isImage) ...[AttachmentView(_d.cover!), const SizedBox(height: 8)],
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _d.pinned,
            onChanged: (v) => setState(() => _d.pinned = v ?? false),
            title: const Text('Pin to top of the bulletin'),
          ),
          if (!_editing)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _d.publishNow,
              onChanged: (v) => setState(() => _d.publishNow = v ?? false),
              title: const Text('Publish now (visible to all UMPSA students)'),
              subtitle: const Text('Untick to save as draft.', style: TextStyle(fontSize: 12)),
            ),
          const SizedBox(height: 8),
          if (_error != null) NoticeBanner(icon: Icons.error_outline, color: AppColors.danger, message: _error!),
          FilledButton(
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _save,
            child: Text(_editing ? 'Save changes' : (_d.publishNow ? 'Publish' : 'Save draft')),
          ),
        ],
      ),
    );
  }
}
