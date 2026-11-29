import 'dart:async';

import 'package:sams/core/result.dart';
import 'package:sams/model/repository/data_store.dart';
import 'package:sams/model/repository/bulletin_repository.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/notification_controller.dart';

/// Synchronisation state for the Bulletin module.
enum BulletinSyncState {
  offline,
  connecting,
  online,
  error,
}

/// Manage Bulletin and Media Promotion (SAMS-UC-400, REQ-401..410).
class BulletinController {
  final DataStore db;
  final NotificationController notifier;
  final void Function() _changed;
  final BulletinRepository? repository;

  BulletinSyncState _syncState;
  String? _syncError;
  String? _saveError;

  StreamSubscription<List<Bulletin>>? _bulletinSub;

  static const saveTimeout = Duration(seconds: 15);

  BulletinController(
      this.db,
      this.notifier,
      this._changed, {
        this.repository,
        String? initialError,
      })  : _syncState = initialError != null
      ? BulletinSyncState.error
      : BulletinSyncState.offline,
        _syncError = initialError;

  BulletinSyncState get syncState => _syncState;

  String? get syncError => _syncError;

  String? get saveError => _saveError;

  bool get isCloud => repository != null;

  // ------------------------------------------------------------
  // Synchronisation

  /// Connects to Firestore and listens for bulletin changes.
  ///
  /// Existing Firestore documents are preserved.
  /// No demo bulletins are uploaded automatically.
  Future<void> connect() async {
    final repo = repository;
    if (repo == null) return;

    await _bulletinSub?.cancel();

    _setSync(BulletinSyncState.connecting);

    try {
      _bulletinSub = repo.watchBulletins().listen(
            (list) {
          db.bulletins
            ..clear()
            ..addAll(list);

          _setSync(BulletinSyncState.online);
        },
        onError: (Object e) {
          _setSync(
            BulletinSyncState.error,
            'Firestore error: $e',
          );
        },
      );
    } catch (e) {
      _setSync(
        BulletinSyncState.error,
        'Unable to connect to Firestore: $e',
      );
    }
  }

  Future<void> dispose() async {
    await _bulletinSub?.cancel();
  }

  void clearSaveError() {
    _saveError = null;
    _changed();
  }

  void _setSync(BulletinSyncState state, [String? error]) {
    _syncState = state;
    _syncError = error;
    _changed();
  }

  /// Saves a bulletin to Firestore.
  ///
  /// When no repository is configured, the controller continues
  /// using the local demo DataStore.
  Future<String?> _save(Bulletin bulletin) async {
    final repo = repository;
    if (repo == null) return null;

    try {
      await repo.saveBulletin(bulletin).timeout(saveTimeout);

      if (_saveError != null) {
        _saveError = null;
        _changed();
      }

      return null;
    } on TimeoutException {
      _saveError =
      'Firestore did not answer in time. Check your internet connection and try again.';
    } catch (e) {
      _saveError = 'Firestore refused the save: $e';
    }

    _changed();
    return _saveError;
  }

  Future<String?> _deleteFromCloud(String bulletinId) async {
    final repo = repository;
    if (repo == null) return null;

    try {
      await repo.deleteBulletin(bulletinId).timeout(saveTimeout);

      if (_saveError != null) {
        _saveError = null;
        _changed();
      }

      return null;
    } on TimeoutException {
      _saveError =
      'Firestore did not answer in time. Check your internet connection and try again.';
    } catch (e) {
      _saveError = 'Firestore refused the deletion: $e';
    }

    _changed();
    return _saveError;
  }

  // ------------------------------------------------------------
  // Queries

  List<Bulletin> _sorted(Iterable<Bulletin> items) => items.toList()
    ..sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.displayDate.compareTo(a.displayDate);
    });

  /// SAMS-REQ-402: all bulletins for the administrator.
  List<Bulletin> all({BulletinStatus? status}) =>
      _sorted(db.bulletins.where(
            (b) => status == null || b.status == status,
      ));

  /// SAMS-REQ-407 / 409 / 410:
  /// published bulletins visible to a user.
  List<Bulletin> publishedFor(
      AppUser user, {
        BulletinCategory? category,
        bool facultyOnly = false,
      }) {
    return _sorted(db.bulletins.where((b) {
      if (b.status != BulletinStatus.published) return false;
      if (category != null && b.category != category) return false;

      if (user.role == UserRole.admin) return true;

      if (facultyOnly) {
        return b.audience == user.faculty;
      }

      return b.audience == null || b.audience == user.faculty;
    }));
  }

  bool canView(AppUser user, Bulletin b) =>
      user.role == UserRole.admin ||
          (b.status == BulletinStatus.published &&
              (b.audience == null || b.audience == user.faculty));

  // ------------------------------------------------------------
  // Validation

  String? validate(BulletinDraft d) {
    if (d.title.trim().isEmpty) {
      return 'Headline is required.';
    }

    if (d.body.trim().isEmpty) {
      return 'Body is required.';
    }

    final link = d.link.trim();

    if (link.isNotEmpty &&
        !RegExp(r'^https?://').hasMatch(link)) {
      return 'Link must start with http:// or https://';
    }

    return null;
  }

  // ------------------------------------------------------------
  // Create

  /// SAMS-REQ-401 / 404
  Future<Result> create(String adminId, BulletinDraft d) async {
    if (!_isAdmin(adminId)) {
      return const Result.fail(
        'Only the PUPUK Administrator can create bulletins.',
      );
    }

    final error = validate(d);
    if (error != null) return Result.fail(error);

    final now = DateTime.now();

    final id = repository?.newBulletinId() ?? db.nextId('B');

    final bulletin = Bulletin(
      id: id,
      title: d.title.trim(),
      body: d.body.trim(),
      category: d.category,
      audience: d.audience,
      pinned: d.pinned,
      link: d.link.trim().isEmpty ? null : d.link.trim(),
      status: d.publishNow
          ? BulletinStatus.published
          : BulletinStatus.draft,
      authorId: adminId,
      createdAt: now,
      updatedAt: now,
      publishedAt: d.publishNow ? now : null,
    );

    final saveError = await _save(bulletin);
    if (saveError != null) {
      return Result.fail(saveError);
    }

    if (repository == null) {
      db.bulletins.add(bulletin);
    }

    if (d.publishNow && bulletin.pinned) {
      _notifyPinned(bulletin);
    }

    _changed();

    return Result.ok(
      d.publishNow
          ? 'Bulletin published.'
          : 'Bulletin saved as draft.',
    );
  }

  // ------------------------------------------------------------
  // Update

  /// SAMS-REQ-403
  Future<Result> update(
      String adminId,
      String bulletinId,
      BulletinDraft d,
      ) async {
    if (!_isAdmin(adminId)) {
      return const Result.fail(
        'Only the PUPUK Administrator can edit bulletins.',
      );
    }

    final existing = db.bulletinById(bulletinId);

    if (existing == null) {
      return const Result.fail('Bulletin not found.');
    }

    final error = validate(d);
    if (error != null) return Result.fail(error);

    final updated = Bulletin(
      id: existing.id,
      title: d.title.trim(),
      body: d.body.trim(),
      category: d.category,
      audience: d.audience,
      pinned: d.pinned,
      link: d.link.trim().isEmpty ? null : d.link.trim(),
      status: existing.status,
      authorId: existing.authorId,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
      publishedAt: existing.publishedAt,
    );

    final saveError = await _save(updated);
    if (saveError != null) {
      return Result.fail(saveError);
    }

    if (repository == null) {
      _replaceLocal(updated);
    }

    _changed();

    return const Result.ok('Changes saved.');
  }

  // ------------------------------------------------------------
  // Publish

  /// SAMS-REQ-405
  Future<Result> publish(
      String adminId,
      String bulletinId,
      ) async {
    if (!_isAdmin(adminId)) {
      return const Result.fail(
        'Only the PUPUK Administrator can publish bulletins.',
      );
    }

    final existing = db.bulletinById(bulletinId);

    if (existing == null) {
      return const Result.fail('Bulletin not found.');
    }

    if (existing.status == BulletinStatus.published) {
      return const Result.fail('Bulletin is already published.');
    }

    final now = DateTime.now();

    final updated = Bulletin(
      id: existing.id,
      title: existing.title,
      body: existing.body,
      category: existing.category,
      audience: existing.audience,
      pinned: existing.pinned,
      link: existing.link,
      status: BulletinStatus.published,
      authorId: existing.authorId,
      createdAt: existing.createdAt,
      updatedAt: now,
      publishedAt: now,
    );

    final saveError = await _save(updated);
    if (saveError != null) {
      return Result.fail(saveError);
    }

    if (repository == null) {
      _replaceLocal(updated);
    }

    if (updated.pinned) {
      _notifyPinned(updated);
    }

    _changed();

    return const Result.ok('Bulletin published.');
  }

  // ------------------------------------------------------------
  // Unpublish

  /// SAMS-REQ-405 (UC-400 A2)
  Future<Result> unpublish(
      String adminId,
      String bulletinId,
      ) async {
    if (!_isAdmin(adminId)) {
      return const Result.fail(
        'Only the PUPUK Administrator can unpublish bulletins.',
      );
    }

    final existing = db.bulletinById(bulletinId);

    if (existing == null) {
      return const Result.fail('Bulletin not found.');
    }

    if (existing.status != BulletinStatus.published) {
      return const Result.fail('Bulletin is not published.');
    }

    final updated = Bulletin(
      id: existing.id,
      title: existing.title,
      body: existing.body,
      category: existing.category,
      audience: existing.audience,
      pinned: existing.pinned,
      link: existing.link,
      status: BulletinStatus.unpublished,
      authorId: existing.authorId,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
      publishedAt: existing.publishedAt,
    );

    final saveError = await _save(updated);
    if (saveError != null) {
      return Result.fail(saveError);
    }

    if (repository == null) {
      _replaceLocal(updated);
    }

    _changed();

    return const Result.ok('Bulletin unpublished.');
  }

  // ------------------------------------------------------------
  // Delete

  /// SAMS-REQ-406 (UC-400 A1)
  Future<Result> delete(
      String adminId,
      String bulletinId,
      ) async {
    if (!_isAdmin(adminId)) {
      return const Result.fail(
        'Only the PUPUK Administrator can delete bulletins.',
      );
    }

    final existing = db.bulletinById(bulletinId);

    if (existing == null) {
      return const Result.fail('Bulletin not found.');
    }

    final deleteError = await _deleteFromCloud(bulletinId);
    if (deleteError != null) {
      return Result.fail(deleteError);
    }

    if (repository == null) {
      db.bulletins.removeWhere((b) => b.id == bulletinId);
    }

    _changed();

    return const Result.ok('Bulletin deleted.');
  }

  // ------------------------------------------------------------
  // Promotion draft

  /// REQ-410: draft promotion text for a verified achievement
  /// or SSM company.
  BulletinDraft promotionFor({
    required String headline,
    required String body,
  }) =>
      BulletinDraft()
        ..title = headline
        ..body = body
        ..category = BulletinCategory.achievement
        ..publishNow = false;

  // ------------------------------------------------------------
  // Helpers

  void _replaceLocal(Bulletin updated) {
    final index = db.bulletins.indexWhere(
          (b) => b.id == updated.id,
    );

    if (index >= 0) {
      db.bulletins[index] = updated;
    } else {
      db.bulletins.add(updated);
    }
  }

  void _notifyPinned(Bulletin bulletin) {
    for (final user in db.members.where(
          (u) =>
      bulletin.audience == null ||
          u.faculty == bulletin.audience,
    )) {
      notifier.send(
        user.id,
        'New from PUPUK: ${bulletin.category.label}',
        bulletin.title,
      );
    }
  }

  bool _isAdmin(String id) =>
      db.users[id]?.role == UserRole.admin;
}
