import 'package:sams/model/attachment.dart';

enum BulletinCategory { promotion, bulletin, achievement, programme }

extension BulletinCategoryLabel on BulletinCategory {
  String get label {
    switch (this) {
      case BulletinCategory.promotion:
        return 'Promotion';
      case BulletinCategory.bulletin:
        return 'Bulletin';
      case BulletinCategory.achievement:
        return 'Achievement';
      case BulletinCategory.programme:
        return 'Programme';
    }
  }
}

enum BulletinStatus { draft, published, unpublished }

extension BulletinStatusLabel on BulletinStatus {
  String get label {
    switch (this) {
      case BulletinStatus.draft:
        return 'Draft';
      case BulletinStatus.published:
        return 'Live';
      case BulletinStatus.unpublished:
        return 'Unpublished';
    }
  }
}

class Bulletin {
  final String id;
  String title;
  String body;
  BulletinCategory category;

  /// null = All UMPSA, otherwise a faculty code.
  String? audience;
  bool pinned;
  Attachment? cover;
  String? link;
  BulletinStatus status;
  final String authorId;
  final DateTime createdAt;
  DateTime updatedAt;
  DateTime? publishedAt;

  Bulletin({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.authorId,
    required this.createdAt,
    this.audience,
    this.pinned = false,
    this.cover,
    this.link,
    this.status = BulletinStatus.draft,
    DateTime? updatedAt,
    this.publishedAt,
  }) : updatedAt = updatedAt ?? createdAt;

  /// Publication date shown in lists (REQ-404).
  DateTime get displayDate => publishedAt ?? updatedAt;
}

class BulletinDraft {
  String title = '';
  String body = '';
  BulletinCategory category = BulletinCategory.promotion;
  String? audience;
  bool pinned = false;
  Attachment? cover;
  String link = '';
  bool publishNow = true;

  BulletinDraft();

  factory BulletinDraft.from(Bulletin b) => BulletinDraft()
    ..title = b.title
    ..body = b.body
    ..category = b.category
    ..audience = b.audience
    ..pinned = b.pinned
    ..cover = b.cover
    ..link = b.link ?? ''
    ..publishNow = b.status == BulletinStatus.published;
}
