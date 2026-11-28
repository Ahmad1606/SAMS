import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/format.dart';
import 'package:sams/core/result.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/screen/common/notifications_screen.dart';
import 'package:sams/screen/common/profile_screen.dart';
import 'package:sams/controller/app_controller.dart';

// ------------------------------------------------------------ status colours
Color companyStatusColor(CompanyStatus s) {
  switch (s) {
    case CompanyStatus.submitted:
      return AppColors.info;
    case CompanyStatus.underReview:
      return AppColors.primary;
    case CompanyStatus.returned:
      return AppColors.danger;
    case CompanyStatus.endorsed:
      return AppColors.accent;
    case CompanyStatus.ssmProcessing:
      return AppColors.warning;
    case CompanyStatus.ssmRegistered:
      return AppColors.success;
  }
}

Color claimStatusColor(ClaimStatus s) {
  switch (s) {
    case ClaimStatus.pending:
      return AppColors.warning;
    case ClaimStatus.verified:
      return AppColors.success;
    case ClaimStatus.rejected:
      return AppColors.danger;
  }
}

Color availabilityColor(CompetitionAvailability a) {
  switch (a) {
    case CompetitionAvailability.open:
      return AppColors.success;
    case CompetitionAvailability.closingSoon:
      return AppColors.warning;
    case CompetitionAvailability.closed:
      return AppColors.muted;
  }
}

Color bulletinStatusColor(BulletinStatus s) {
  switch (s) {
    case BulletinStatus.draft:
      return AppColors.muted;
    case BulletinStatus.published:
      return AppColors.success;
    case BulletinStatus.unpublished:
      return AppColors.warning;
  }
}

// ------------------------------------------------------------------ widgets
class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool dense;

  const StatusChip(this.label, this.color, {super.key, this.dense = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 6 : 10, vertical: dense ? 2 : 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: dense ? 10 : 11)),
    );
  }
}

class TagChip extends StatelessWidget {
  final String label;
  final bool highlighted;
  const TagChip(this.label, {super.key, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.success.withOpacity(0.15) : AppColors.surface2,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: highlighted ? AppColors.success.withOpacity(0.4) : AppColors.border),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 11, color: highlighted ? AppColors.success : AppColors.text)),
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  const InfoRow(this.label, this.value, {super.key, this.valueColor, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13))),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    color: valueColor, fontSize: 13, fontWeight: bold ? FontWeight.bold : FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
      child: Row(
        children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: AppColors.muted.withOpacity(0.6)),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

class NoticeBanner extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color color;
  final Widget? action;

  const NoticeBanner({super.key, required this.icon, required this.message, required this.color, this.action});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: TextStyle(color: color, fontSize: 13))),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color ?? AppColors.surface,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

class StatBox extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const StatBox({super.key, required this.value, required this.label, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class UserAvatar extends StatelessWidget {
  final String name;
  final double radius;
  const UserAvatar(this.name, {super.key, this.radius = 18});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.accent,
      child: Text(initials(name),
          style: TextStyle(color: const Color(0xFF3B2A00), fontWeight: FontWeight.bold, fontSize: radius * 0.7)),
    );
  }
}

/// App bar actions: notifications bell + profile avatar.
class AppBarActions extends StatelessWidget {
  const AppBarActions({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final user = app.currentUser;
    if (user == null) return const SizedBox.shrink();
    final unread = app.notifications.unreadCount(user.id);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Notifications',
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
          icon: Badge(
            isLabelVisible: unread > 0,
            backgroundColor: AppColors.danger,
            label: Text('$unread'),
            child: const Icon(Icons.notifications_none),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
            child: UserAvatar(user.name, radius: 16),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ dialogs
void showResult(BuildContext context, Result r) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(r.message, style: const TextStyle(color: Colors.white)),
      backgroundColor: r.ok ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
      behavior: SnackBarBehavior.floating,
    ));
}

Future<bool> confirmDialog(BuildContext context,
    {required String title, required String message, String confirmLabel = 'Confirm', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return r ?? false;
}

Future<void> messageDialog(BuildContext context, {required String title, required String message, bool success = true}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(success ? Icons.check_circle : Icons.error_outline,
          size: 44, color: success ? AppColors.success : AppColors.danger),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
    ),
  );
}

/// Asks for a mandatory text (remark / reason). Returns null when cancelled.
Future<String?> textInputDialog(BuildContext context,
    {required String title, required String label, String? hint, String confirmLabel = 'Submit', bool danger = true, String? initial}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TextInputDialog(
        title: title, label: label, hint: hint, confirmLabel: confirmLabel, danger: danger, initial: initial),
  );
}

class _TextInputDialog extends StatefulWidget {
  final String title;
  final String label;
  final String? hint;
  final String confirmLabel;
  final bool danger;
  final String? initial;

  const _TextInputDialog(
      {required this.title, required this.label, this.hint, required this.confirmLabel, required this.danger, this.initial});

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _c = TextEditingController(text: widget.initial ?? '');
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _c,
        autofocus: true,
        maxLines: 3,
        decoration: deco(widget.label, hint: widget.hint, error: _error),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: widget.danger
              ? FilledButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white)
              : null,
          onPressed: () {
            if (_c.text.trim().isEmpty) {
              setState(() => _error = 'This field is required');
              return;
            }
            Navigator.pop(context, _c.text.trim());
          },
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Multi-select of interest / category tags.
class TagSelector extends StatelessWidget {
  final List<String> options;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  const TagSelector({super.key, required this.options, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final t in options)
          FilterChip(
            label: Text(t, style: const TextStyle(fontSize: 12)),
            selected: selected.contains(t),
            onSelected: (v) {
              final next = [...selected];
              v ? next.add(t) : next.remove(t);
              onChanged(next);
            },
          ),
      ],
    );
  }
}
