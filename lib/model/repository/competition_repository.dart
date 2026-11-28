import 'package:sams/model/models.dart';

/// Storage for the Manage Entrepreneurship Competition module (SAMS-UC-200).
///
/// The app talks to this interface only. [FirestoreCompetitionRepository]
/// stores the data in Cloud Firestore; tests use an in-memory fake.
abstract class CompetitionRepository {
  /// Short label shown in the UI, e.g. "Firebase (sams-umpsa)".
  String get label;

  /// A new unique id for a competition document.
  String newCompetitionId();

  /// Live list of all competitions (updates whenever anyone changes one).
  Stream<List<Competition>> watchCompetitions();

  /// Live list of all team registrations.
  Stream<List<CompetitionEntry>> watchEntries();

  /// Create or overwrite a competition.
  Future<void> saveCompetition(Competition competition);

  /// Create a team registration. Fails if the user already registered.
  Future<void> createEntry(CompetitionEntry entry);

  /// Save changes to a team registration (team name, members).
  Future<void> updateEntry(CompetitionEntry entry);

  /// Remove a team registration (the leader withdraws).
  Future<void> deleteEntry(String entryId);

  /// Uploads the demo competitions when the database is still empty.
  /// Returns true when data was uploaded.
  Future<bool> seedIfEmpty(List<Competition> competitions, List<CompetitionEntry> entries);
}

/// One registration per user per competition: the document id is
/// `<competitionId>_<userId>`, so a second registration is impossible.
String entryDocId(String competitionId, String userId) => '${competitionId}_$userId';
