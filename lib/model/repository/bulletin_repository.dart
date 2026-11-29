
import 'package:sams/model/models.dart';

/// Storage interface for the Manage Bulletin and Media Promotion module
/// (SAMS-UC-400).
///
/// The application communicates with this interface instead of directly
/// accessing Firestore. FirestoreBulletinService provides the Firebase
/// implementation.
abstract class BulletinRepository {
  /// Short label identifying the database implementation.
  String get label;

  /// Generates a unique ID for a new bulletin document.
  String newBulletinId();

  /// Live stream of all bulletins.
  ///
  /// The stream updates whenever a bulletin is created, updated or deleted.
  Stream<List<Bulletin>> watchBulletins();

  /// Creates or updates a bulletin.
  Future<void> saveBulletin(Bulletin bulletin);

  /// Deletes a bulletin using its document ID.
  Future<void> deleteBulletin(String bulletinId);
}
