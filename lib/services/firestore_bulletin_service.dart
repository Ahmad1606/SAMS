
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:sams/model/models.dart';
import 'package:sams/model/repository/bulletin_repository.dart';

/// Firebase implementation of BulletinRepository.
///
/// Uses the existing Firestore collection:
/// bulletins/{bulletinId}
class FirestoreBulletinService implements BulletinRepository {
  final FirebaseFirestore _fs;

  FirestoreBulletinService(this._fs);

  static const bulletinsCollection = 'bulletins';

  CollectionReference<Map<String, dynamic>> get _bulletins =>
      _fs.collection(bulletinsCollection);

  @override
  String get label => 'Firebase (${_fs.app.options.projectId})';

  @override
  String newBulletinId() => _bulletins.doc().id;

  /// Listen to all bulletins in real time.
  @override
  Stream<List<Bulletin>> watchBulletins() =>
      _bulletins.snapshots().map((snapshot) {
        final bulletins = <Bulletin>[];

        for (final doc in snapshot.docs) {
          try {
            bulletins.add(
              bulletinFromMap(doc.id, doc.data()),
            );
          } catch (e) {
            debugPrint(
              'Skipping invalid bulletin ${doc.id}: $e',
            );
          }
        }

        return bulletins;
      });

  /// Create or update a bulletin.
  ///
  /// Merge preserves existing fields that are not part of the
  /// current Flutter model, such as legacy mediaUrl.
  @override
  Future<void> saveBulletin(Bulletin bulletin) async {
    await _bulletins.doc(bulletin.id).set(
      bulletinToMap(bulletin),
      SetOptions(merge: true),
    );
  }

  /// Delete a bulletin by its Firestore document ID.
  @override
  Future<void> deleteBulletin(String bulletinId) async {
    await _bulletins.doc(bulletinId).delete();
  }
}

// ------------------------------------------------------------
// Firestore mapping

/// Convert the Flutter Bulletin model into Firestore fields.
Map<String, dynamic> bulletinToMap(Bulletin bulletin) {
  return {
    'title': bulletin.title,
    'description': bulletin.body,
    'category': bulletin.category.name,
    'audience': bulletin.audience,
    'pinned': bulletin.pinned,
    'link': bulletin.link,
    'status': bulletin.status.name,
    'authorId': bulletin.authorId,
    'createdAt': Timestamp.fromDate(bulletin.createdAt),
    'updatedAt': Timestamp.fromDate(bulletin.updatedAt),
    'publicationDate': bulletin.publishedAt == null
        ? null
        : Timestamp.fromDate(bulletin.publishedAt!),
  };
}

/// Convert Firestore data into the Flutter Bulletin model.
///
/// Supports older Firestore values such as:
/// category: "Bulletins"
/// status: "Unpublished"
Bulletin bulletinFromMap(
    String id,
    Map<String, dynamic> data,
    ) {
  final now = DateTime.now();

  return Bulletin(
    id: id,
    title: data['title'] as String? ?? '',
    body: data['description'] as String? ?? '',
    category: _categoryFromFirestore(data['category']),
    audience: _nullableString(data['audience']),
    pinned: data['pinned'] as bool? ?? false,
    link: _nullableString(data['link']),
    status: _statusFromFirestore(data['status']),
    authorId: data['authorId'] as String? ?? '',
    createdAt: _date(data['createdAt'], fallback: now),
    updatedAt: _date(data['updatedAt'], fallback: now),
    publishedAt: data['publicationDate'] == null
        ? null
        : _date(data['publicationDate'], fallback: now),
  );
}

// ------------------------------------------------------------
// Field conversion helpers

DateTime _date(
    Object? value, {
      required DateTime fallback,
    }) {
  if (value is Timestamp) {
    return value.toDate();
  }

  if (value is DateTime) {
    return value;
  }

  return fallback;
}

String? _nullableString(Object? value) {
  if (value == null) return null;

  final result = value.toString().trim();

  return result.isEmpty ? null : result;
}

/// Handles both enum names and older display labels.
BulletinCategory _categoryFromFirestore(Object? value) {
  final category = value?.toString().trim().toLowerCase();

  switch (category) {
    case 'promotion':
      return BulletinCategory.promotion;

    case 'bulletin':
    case 'bulletins':
      return BulletinCategory.bulletin;

    case 'achievement':
      return BulletinCategory.achievement;

    case 'programme':
    case 'program':
      return BulletinCategory.programme;

    default:
      throw FormatException(
        'Unknown bulletin category: $value',
      );
  }
}

/// Handles lowercase enum values and older capitalised values.
BulletinStatus _statusFromFirestore(Object? value) {
  final status = value?.toString().trim().toLowerCase();

  switch (status) {
    case 'draft':
      return BulletinStatus.draft;

    case 'published':
    case 'live':
      return BulletinStatus.published;

    case 'unpublished':
      return BulletinStatus.unpublished;

    default:
      throw FormatException(
        'Unknown bulletin status: $value',
      );
  }
}
