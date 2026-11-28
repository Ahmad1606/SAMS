import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:sams/model/models.dart';
import 'package:sams/model/repository/competition_repository.dart';

/// Firebase service for the Manage Entrepreneurship Competition module:
/// the Cloud Firestore implementation of [CompetitionRepository].
///
/// Collections
/// * `competitions/{competitionId}`
/// * `competition_entries/{competitionId}_{userId}`
///
/// See FIREBASE_SETUP.md for the full data model and security rules.
class FirestoreCompetitionService implements CompetitionRepository {
  final FirebaseFirestore _fs;

  FirestoreCompetitionService(this._fs);

  static const competitionsCollection = 'competitions';
  static const entriesCollection = 'competition_entries';

  CollectionReference<Map<String, dynamic>> get _competitions => _fs.collection(competitionsCollection);
  CollectionReference<Map<String, dynamic>> get _entries => _fs.collection(entriesCollection);

  @override
  String get label => 'Firebase (${_fs.app.options.projectId})';

  @override
  String newCompetitionId() => _competitions.doc().id;

  @override
  Stream<List<Competition>> watchCompetitions() => _competitions.snapshots().map((snap) {
        final list = <Competition>[];
        for (final doc in snap.docs) {
          try {
            list.add(competitionFromMap(doc.id, doc.data()));
          } catch (e) {
            debugPrint('Skipping invalid competition ${doc.id}: $e');
          }
        }
        return list;
      });

  @override
  Stream<List<CompetitionEntry>> watchEntries() => _entries.snapshots().map((snap) {
        final list = <CompetitionEntry>[];
        for (final doc in snap.docs) {
          try {
            list.add(entryFromMap(doc.id, doc.data()));
          } catch (e) {
            debugPrint('Skipping invalid entry ${doc.id}: $e');
          }
        }
        return list;
      });

  @override
  Future<void> saveCompetition(Competition c) => _competitions.doc(c.id).set(competitionToMap(c));

  @override
  Future<void> createEntry(CompetitionEntry e) =>
      _entries.doc(entryDocId(e.competitionId, e.userId)).set(entryToMap(e));

  @override
  Future<void> updateEntry(CompetitionEntry e) => _entries.doc(e.id).set(entryToMap(e));

  @override
  Future<void> deleteEntry(String entryId) => _entries.doc(entryId).delete();

  @override
  Future<bool> seedIfEmpty(List<Competition> competitions, List<CompetitionEntry> entries) async {
    // Each step is labelled so an error says exactly what Firestore refused.
    final QuerySnapshot<Map<String, dynamic>> existing;
    try {
      existing = await _competitions.limit(1).get();
    } catch (e) {
      throw FirestoreStepException('reading "$competitionsCollection"', e);
    }
    if (existing.docs.isNotEmpty) return false;

    try {
      final batch = _fs.batch();
      for (final c in competitions) {
        batch.set(_competitions.doc(c.id), competitionToMap(c));
      }
      await batch.commit();
    } catch (e) {
      throw FirestoreStepException('uploading demo competitions', e);
    }

    // Separate batch, so the entry rule can see the competitions above.
    if (entries.isNotEmpty) {
      try {
        final batch = _fs.batch();
        for (final e in entries) {
          batch.set(_entries.doc(entryDocId(e.competitionId, e.userId)), entryToMap(e));
        }
        await batch.commit();
      } catch (e) {
        throw FirestoreStepException('uploading demo registrations', e);
      }
    }
    return true;
  }
}

/// Error that names the Firestore step that failed.
class FirestoreStepException implements Exception {
  final String step;
  final Object cause;
  FirestoreStepException(this.step, this.cause);

  @override
  String toString() => 'Firestore refused $step: $cause';
}

// ------------------------------------------------------------------ mapping
Map<String, dynamic> competitionToMap(Competition c) => {
      'name': c.name,
      'organizer': c.organizer,
      'description': c.description,
      'level': c.level.name,
      'entryDeadline': Timestamp.fromDate(c.entryDeadline),
      'eventDate': Timestamp.fromDate(c.eventDate),
      'tags': c.tags,
      'prize': c.prize,
      'eligibility': c.eligibility.name,
      'faculties': c.faculties,
      'entriesClosed': c.entriesClosed,
      'createdAt': Timestamp.fromDate(c.createdAt),
      'updatedAt': Timestamp.fromDate(c.updatedAt),
    };

Competition competitionFromMap(String id, Map<String, dynamic> m) => Competition(
      id: id,
      name: m['name'] as String,
      organizer: m['organizer'] as String? ?? '',
      description: m['description'] as String? ?? '',
      level: EventLevel.values.byName(m['level'] as String),
      entryDeadline: _date(m['entryDeadline']),
      eventDate: _date(m['eventDate']),
      tags: _strings(m['tags']),
      prize: m['prize'] as String? ?? '',
      eligibility: Eligibility.values.byName(m['eligibility'] as String? ?? 'both'),
      faculties: _strings(m['faculties']),
      entriesClosed: m['entriesClosed'] as bool? ?? false,
      createdAt: _date(m['createdAt']),
      updatedAt: _date(m['updatedAt']),
    );

Map<String, dynamic> entryToMap(CompetitionEntry e) => {
      'competitionId': e.competitionId,
      'userId': e.userId,
      'teamName': e.teamName,
      'members': e.members,
      'registeredAt': Timestamp.fromDate(e.registeredAt),
      if (e.updatedAt != null) 'updatedAt': Timestamp.fromDate(e.updatedAt!),
    };

CompetitionEntry entryFromMap(String id, Map<String, dynamic> m) => CompetitionEntry(
      id: id,
      competitionId: m['competitionId'] as String,
      userId: m['userId'] as String,
      teamName: m['teamName'] as String? ?? '',
      members: _strings(m['members']),
      registeredAt: _date(m['registeredAt']),
      updatedAt: m['updatedAt'] == null ? null : _date(m['updatedAt']),
    );

DateTime _date(Object? v) {
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  // Pending server write or missing value.
  return DateTime.now();
}

List<String> _strings(Object? v) => v is List ? v.map((e) => '$e').toList() : <String>[];
