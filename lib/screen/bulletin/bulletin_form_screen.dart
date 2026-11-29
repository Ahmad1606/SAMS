
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/result.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';

/// New / edit post (REQ-401, 403, 404).
/// [initial] pre-fills a promotion draft.
class BulletinFormScreen extends StatefulWidget {
  final String? bulletinId;
  final BulletinDraft? initial;

  const BulletinFormScreen({
    super.key,
    this.bulletinId,
    this.initial,
  });

  @override
  State<BulletinFormScreen> createState() =>
      _BulletinFormScreenState();
}

class _BulletinFormScreenState extends State<BulletinFormScreen> {
  late final BulletinDraft _d;

  final _title = TextEditingController();
  final _body = TextEditingController();
  final _link = TextEditingController();

  String? _error;
  bool _saving = false;

  bool get _editing => widget.bulletinId != null;

  @override
  void initState() {
    super.initState();

    final existing = widget.bulletinId == null
        ? null
        : context
        .read<AppController>()
        .bulletinById(widget.bulletinId!);

    _d = existing != null
        ? BulletinDraft.from(existing)
        : (widget.initial ?? BulletinDraft());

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

  Future<void> _save() async {
    if (_saving) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final app = context.read<AppController>();

    _d
      ..title = _title.text
      ..body = _body.text
      ..link = _link.text;

    try {
      final Result result = _editing
          ? await app.bulletins.update(
        app.me.id,
        widget.bulletinId!,
        _d,
      )
          : await app.bulletins.create(app.me.id, _d);

      if (!mounted) return;

      if (!result.ok) {
        setState(() {
          _error = result.message;
          _saving = false;
        });
        return;
      }

      showResult(context, result);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to save bulletin: $e';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final faculties = context.read<AppController>().faculties;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit post' : 'New post'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<BulletinCategory>(
            value: _d.category,
            decoration: deco('Category'),
            items: [
              for (final c in BulletinCategory.values)
                DropdownMenuItem(
                  value: c,
                  child: Text(c.label),
                ),
            ],
            onChanged: _saving
                ? null
                : (v) => setState(
                  () => _d.category = v ?? _d.category,
            ),
          ),

          const SizedBox(height: 12),

          TextField(
            controller: _title,
            enabled: !_saving,
            decoration: deco('Headline *'),
          ),

          const SizedBox(height: 12),

          TextField(
            controller: _body,
            enabled: !_saving,
            maxLines: 6,
            decoration: deco('Body *'),
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String?>(
            value: _d.audience,
            isExpanded: true,
            decoration: deco('Audience'),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('All UMPSA'),
              ),
              for (final f in faculties)
                DropdownMenuItem<String?>(
                  value: f.code,
                  child: Text(
                    '${f.code} - ${f.name}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _saving
                ? null
                : (v) => setState(() => _d.audience = v),
          ),

          const SizedBox(height: 12),

          TextField(
            controller: _link,
            enabled: !_saving,
            keyboardType: TextInputType.url,
            decoration: deco(
              'Link (optional)',
              hint: 'https://',
            ),
          ),

          const SizedBox(height: 12),

          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _d.pinned,
            onChanged: _saving
                ? null
                : (v) => setState(
                  () => _d.pinned = v ?? false,
            ),
            title: const Text('Pin to top of the bulletin'),
          ),

          if (!_editing)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _d.publishNow,
              onChanged: _saving
                  ? null
                  : (v) => setState(
                    () => _d.publishNow = v ?? false,
              ),
              title: const Text(
                'Publish now (visible to all UMPSA students)',
              ),
              subtitle: const Text(
                'Untick to save as draft.',
                style: TextStyle(fontSize: 12),
              ),
            ),

          const SizedBox(height: 8),

          if (_error != null)
            NoticeBanner(
              icon: Icons.error_outline,
              color: AppColors.danger,
              message: _error!,
            ),

          FilledButton(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            )
                : Text(
              _editing
                  ? 'Save changes'
                  : (_d.publishNow ? 'Publish' : 'Save draft'),
            ),
          ),
        ],
      ),
    );
  }
}
