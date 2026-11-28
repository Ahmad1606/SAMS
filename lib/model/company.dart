import 'package:sams/model/attachment.dart';

/// Registration stages from PUPUK submission to SSM registration (REQ-107).
enum CompanyStatus { submitted, underReview, returned, endorsed, ssmProcessing, ssmRegistered }

extension CompanyStatusLabel on CompanyStatus {
  String get label {
    switch (this) {
      case CompanyStatus.submitted:
        return 'Submitted';
      case CompanyStatus.underReview:
        return 'PUPUK review';
      case CompanyStatus.returned:
        return 'Returned for revision';
      case CompanyStatus.endorsed:
        return 'PUPUK approved';
      case CompanyStatus.ssmProcessing:
        return 'SSM processing';
      case CompanyStatus.ssmRegistered:
        return 'SSM registered';
    }
  }
}

class Partner {
  final String matric;
  final String name;
  double share; // percent
  final bool isOwner;

  Partner({required this.matric, required this.name, required this.share, this.isOwner = false});
}

class StatusEvent {
  final CompanyStatus status;
  final DateTime date;
  final String? remark;
  final String? by;

  const StatusEvent({required this.status, required this.date, this.remark, this.by});
}

/// Monthly business progress (REQ-301).
class ProgressEntry {
  final int year;
  final int month;
  double revenue;
  int employees;
  DateTime loggedAt;

  ProgressEntry({
    required this.year,
    required this.month,
    required this.revenue,
    required this.employees,
    required this.loggedAt,
  });

  int get key => year * 100 + month;
}

class Company {
  final String id;
  final String ownerId;
  String name;
  String type;
  String category;
  String nature;
  String address;
  final List<Partner> partners;
  Attachment? businessPlan;
  Attachment? icCopy;
  final List<Attachment> otherDocs;
  bool declaration;
  CompanyStatus status;
  String? remark;
  String? ssmNumber;
  final List<StatusEvent> history;
  final List<ProgressEntry> progress;

  Company({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.type,
    required this.category,
    required this.nature,
    required this.address,
    required this.partners,
    this.businessPlan,
    this.icCopy,
    List<Attachment>? otherDocs,
    this.declaration = false,
    this.status = CompanyStatus.submitted,
    this.remark,
    this.ssmNumber,
    List<StatusEvent>? history,
    List<ProgressEntry>? progress,
  })  : otherDocs = otherDocs ?? [],
        history = history ?? [],
        progress = progress ?? [];

  DateTime get submittedAt => history.isEmpty ? DateTime.now() : history.first.date;

  DateTime? dateOf(CompanyStatus s) {
    for (final e in history.reversed) {
      if (e.status == s) return e.date;
    }
    return null;
  }

  bool involves(String userId) => ownerId == userId || partners.any((p) => p.matric == userId);

  List<ProgressEntry> get sortedProgress => [...progress]..sort((a, b) => a.key.compareTo(b.key));
}

/// Editable copy of the registration form (3 steps).
class CompanyDraft {
  String name = '';
  String type = 'Sole proprietorship';
  String category = 'Technology';
  String nature = '';
  String address = '';
  List<Partner> partners = [];
  Attachment? businessPlan;
  Attachment? icCopy;
  List<Attachment> otherDocs = [];
  bool declaration = false;

  CompanyDraft();

  factory CompanyDraft.from(Company c) => CompanyDraft()
    ..name = c.name
    ..type = c.type
    ..category = c.category
    ..nature = c.nature
    ..address = c.address
    ..partners = c.partners
        .map((p) => Partner(matric: p.matric, name: p.name, share: p.share, isOwner: p.isOwner))
        .toList()
    ..businessPlan = c.businessPlan
    ..icCopy = c.icCopy
    ..otherDocs = [...c.otherDocs]
    ..declaration = false;

  double get totalShare => partners.fold(0.0, (s, p) => s + p.share);
}
