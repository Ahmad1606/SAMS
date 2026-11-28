import 'package:sams/core/result.dart';
import 'package:sams/model/repository/data_store.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/notification_controller.dart';

/// Manage Bulletin and Media Promotion (SAMS-UC-400, REQ-401..410).
class BulletinController {
  final DataStore db;
  final NotificationController notifier;
  final void Function() _changed;

  BulletinController(this.db, this.notifier, this._changed);

  List<Bulletin> _sorted(Iterable<Bulletin> items) => items.toList()
    ..sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.displayDate.compareTo(a.displayDate);
    });

  /// SAMS-REQ-402: all bulletins for the administrator.
  List<Bulletin> all({BulletinStatus? status}) =>
      _sorted(db.bulletins.where((b) => status == null || b.status == status));

  /// SAMS-REQ-407 / 409 / 410: published bulletins visible to a user.
  List<Bulletin> publishedFor(AppUser user, {BulletinCategory? category, bool facultyOnly = false}) {
    return _sorted(db.bulletins.where((b) {
      if (b.status != BulletinStatus.published) return false;
      if (category != null && b.category != category) return false;
      if (user.role == UserRole.admin) return true;
      if (facultyOnly) return b.audience == user.faculty;
      return b.audience == null || b.audience == user.faculty;
    }));
  }

  bool canView(AppUser user, Bulletin b) =>
      user.role == UserRole.admin ||
      (b.status == BulletinStatus.published && (b.audience == null || b.audience == user.faculty));

  String? validate(BulletinDraft d) {
    if (d.title.trim().isEmpty) return 'Headline is required.';
    if (d.body.trim().isEmpty) return 'Body is required.';
    if (d.cover != null && d.cover!.size > 600 * 1024) return 'Cover image must be under 600 KB.';
    final link = d.link.trim();
    if (link.isNotEmpty && !RegExp(r'^https?://').hasMatch(link)) return 'Link must start with http:// or https://';
    return null;
  }

  /// SAMS-REQ-401 / 404
  Result create(String adminId, BulletinDraft d) {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can create bulletins.');
    final error = validate(d);
    if (error != null) return Result.fail(error);
    final now = DateTime.now();
    final b = Bulletin(
      id: db.nextId('B'),
      title: d.title.trim(),
      body: d.body.trim(),
      category: d.category,
      audience: d.audience,
      pinned: d.pinned,
      cover: d.cover,
      link: d.link.trim().isEmpty ? null : d.link.trim(),
      authorId: adminId,
      createdAt: now,
    );
    db.bulletins.add(b);
    if (d.publishNow) {
      _publish(b);
    } else {
      _changed();
    }
    return Result.ok(d.publishNow ? 'Bulletin published.' : 'Bulletin saved as draft.');
  }

  /// SAMS-REQ-403
  Result update(String adminId, String bulletinId, BulletinDraft d) {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can edit bulletins.');
    final b = db.bulletinById(bulletinId);
    if (b == null) return const Result.fail('Bulletin not found.');
    final error = validate(d);
    if (error != null) return Result.fail(error);
    b
      ..title = d.title.trim()
      ..body = d.body.trim()
      ..category = d.category
      ..audience = d.audience
      ..pinned = d.pinned
      ..cover = d.cover
      ..link = d.link.trim().isEmpty ? null : d.link.trim()
      ..updatedAt = DateTime.now();
    _changed();
    return const Result.ok('Changes saved.');
  }

  /// SAMS-REQ-405
  Result publish(String adminId, String bulletinId) {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can publish bulletins.');
    final b = db.bulletinById(bulletinId);
    if (b == null) return const Result.fail('Bulletin not found.');
    if (b.status == BulletinStatus.published) return const Result.fail('Bulletin is already published.');
    _publish(b);
    return const Result.ok('Bulletin published.');
  }

  /// SAMS-REQ-405 (UC-400 A2)
  Result unpublish(String adminId, String bulletinId) {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can unpublish bulletins.');
    final b = db.bulletinById(bulletinId);
    if (b == null) return const Result.fail('Bulletin not found.');
    if (b.status != BulletinStatus.published) return const Result.fail('Bulletin is not published.');
    b
      ..status = BulletinStatus.unpublished
      ..updatedAt = DateTime.now();
    _changed();
    return const Result.ok('Bulletin unpublished.');
  }

  /// SAMS-REQ-406 (UC-400 A1)
  Result delete(String adminId, String bulletinId) {
    if (!_isAdmin(adminId)) return const Result.fail('Only the PUPUK Administrator can delete bulletins.');
    final before = db.bulletins.length;
    db.bulletins.removeWhere((b) => b.id == bulletinId);
    if (db.bulletins.length == before) return const Result.fail('Bulletin not found.');
    _changed();
    return const Result.ok('Bulletin deleted.');
  }

  /// REQ-410: draft promotion text for a verified achievement or SSM company.
  BulletinDraft promotionFor({required String headline, required String body}) => BulletinDraft()
    ..title = headline
    ..body = body
    ..category = BulletinCategory.achievement
    ..publishNow = false;

  void _publish(Bulletin b) {
    final now = DateTime.now();
    b
      ..status = BulletinStatus.published
      ..publishedAt = now
      ..updatedAt = now;
    if (b.pinned) {
      for (final u in db.members.where((u) => b.audience == null || u.faculty == b.audience)) {
        notifier.send(u.id, 'New from PUPUK: ${b.category.label}', b.title);
      }
    }
    _changed();
  }

  bool _isAdmin(String id) => db.users[id]?.role == UserRole.admin;
}
