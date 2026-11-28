import 'package:sams/core/config.dart';
import 'package:sams/core/format.dart';
import 'package:sams/core/result.dart';
import 'package:sams/model/repository/data_store.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/notification_controller.dart';

/// Manage User and Company Registration (SAMS-UC-100, REQ-103..112, 114)
/// and monthly business progress (REQ-301).
class CompanyController {
  final DataStore db;
  final NotificationController notifier;
  final void Function() _changed;

  CompanyController(this.db, this.notifier, this._changed);

  // ------------------------------------------------------------ Queries
  List<Company> companiesOf(String userId) =>
      db.companies.where((c) => c.involves(userId)).toList()
        ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

  /// SAMS-REQ-110: by status and search by company name.
  List<Company> search({String query = '', CompanyStatus? status, Set<CompanyStatus>? statuses}) {
    final q = query.trim().toLowerCase();
    return db.companies
        .where((c) => status == null || c.status == status)
        .where((c) => statuses == null || statuses.contains(c.status))
        .where((c) => q.isEmpty || c.name.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
  }

  /// SAMS-REQ-114: companies of students / staff in a faculty.
  List<Company> companiesInFaculty(String faculty) => db.companies
      .where((c) => db.users[c.ownerId]?.faculty == faculty)
      .toList()
    ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

  List<AppUser> membersOfFaculty(String faculty) =>
      db.members.where((u) => u.faculty == faculty).toList()..sort((a, b) => a.name.compareTo(b.name));

  int countRegistered() => db.companies.where((c) => c.status == CompanyStatus.ssmRegistered).length;

  int countInProgress() => db.companies.where((c) => c.status != CompanyStatus.ssmRegistered).length;

  // --------------------------------------------------------- Validation
  /// Step 1 - SAMS-REQ-103 / 104.
  String? validateDetails(CompanyDraft d, {String? excludeId}) {
    if (d.name.trim().isEmpty) return 'Business name is required.';
    if (d.type.trim().isEmpty) return 'Business type is required.';
    if (d.category.trim().isEmpty) return 'Business category is required.';
    if (d.nature.trim().isEmpty) return 'Nature of business is required.';
    if (d.address.trim().isEmpty) return 'Business address is required.';
    final name = d.name.trim().toLowerCase();
    final taken = db.companies.any((c) => c.id != excludeId && c.name.trim().toLowerCase() == name);
    if (taken) return 'The business name "${d.name.trim()}" is already registered.';
    return null;
  }

  /// Step 2 - SAMS-REQ-105 (shares must total 100%).
  String? validatePartners(CompanyDraft d) {
    if (d.partners.isEmpty) return 'Add at least one owner.';
    final seen = <String>{};
    for (final p in d.partners) {
      if (p.matric.trim().isEmpty) return 'Every partner needs a matric / staff number.';
      if (p.name.trim().isEmpty) return 'Every partner needs a name.';
      if (p.share <= 0) return 'Each share must be more than 0%.';
      if (!seen.add(p.matric.trim().toUpperCase())) return 'Partner ${p.matric} is listed twice.';
    }
    if (d.type == 'Sole proprietorship' && d.partners.length > 1) {
      return 'A sole proprietorship can only have one owner.';
    }
    if (d.type == 'Partnership' && d.partners.length < 2) {
      return 'A partnership needs at least two partners.';
    }
    final total = d.totalShare;
    if ((total - 100).abs() > 0.01) {
      return 'Shares must total 100%. Current total: ${total.toStringAsFixed(total == total.roundToDouble() ? 0 : 1)}%.';
    }
    return null;
  }

  /// Step 3 - SAMS-REQ-106.
  String? validateDocuments(CompanyDraft d) {
    if (d.businessPlan == null) return 'Please upload your business plan.';
    if (d.icCopy == null) return 'Please upload your IC copy.';
    if (!d.declaration) return 'Please tick the declaration.';
    return null;
  }

  // ------------------------------------------------------------ Actions
  /// SAMS-REQ-103..107: submit to PUPUK.
  Result submit(String userId, CompanyDraft d) {
    final user = db.users[userId];
    if (user == null || !user.isMember) {
      return const Result.fail('Only students and staff can register a company.');
    }
    final error = validateDetails(d) ?? validatePartners(d) ?? validateDocuments(d);
    if (error != null) return Result.fail(error);

    final company = Company(
      id: db.nextId('CO'),
      ownerId: userId,
      name: d.name.trim(),
      type: d.type,
      category: d.category,
      nature: d.nature.trim(),
      address: d.address.trim(),
      partners: d.partners,
      businessPlan: d.businessPlan,
      icCopy: d.icCopy,
      otherDocs: d.otherDocs,
      declaration: true,
      history: [StatusEvent(status: CompanyStatus.submitted, date: DateTime.now())],
    );
    db.companies.add(company);
    notifier.sendToRole(UserRole.admin, 'New company application',
        '${user.name} submitted ${company.name} for PUPUK review.');
    _notifyApplicants(company, 'Application submitted',
        '${company.name} was submitted to PUPUK. You can follow its status in the timeline.');
    return Result.ok(company.id);
  }

  /// SAMS-REQ-109: upload revision & resubmit.
  Result resubmit(String userId, String companyId, CompanyDraft d) {
    final c = db.companyById(companyId);
    if (c == null) return const Result.fail('Application not found.');
    if (c.ownerId != userId) return const Result.fail('Only the applicant can resubmit.');
    if (c.status != CompanyStatus.returned) {
      return const Result.fail('Only applications returned for revision can be resubmitted.');
    }
    final error = validateDetails(d, excludeId: c.id) ?? validatePartners(d) ?? validateDocuments(d);
    if (error != null) return Result.fail(error);

    c
      ..name = d.name.trim()
      ..type = d.type
      ..category = d.category
      ..nature = d.nature.trim()
      ..address = d.address.trim()
      ..businessPlan = d.businessPlan
      ..icCopy = d.icCopy
      ..declaration = true;
    c.partners
      ..clear()
      ..addAll(d.partners);
    c.otherDocs
      ..clear()
      ..addAll(d.otherDocs);
    _move(c, CompanyStatus.submitted, by: userId);
    notifier.sendToRole(UserRole.admin, 'Application resubmitted', '${c.name} was revised and resubmitted.');
    return const Result.ok('Revision submitted. Status changed back to "Submitted".');
  }

  /// SAMS-REQ-111: "Start review".
  Result startReview(String adminId, String companyId) => _adminMove(
      adminId, companyId, {CompanyStatus.submitted}, CompanyStatus.underReview,
      'Application under review', (c) => 'PUPUK has started reviewing ${c.name}.');

  /// SAMS-REQ-111: "Endorse for SSM".
  Result endorse(String adminId, String companyId) => _adminMove(
      adminId, companyId, {CompanyStatus.underReview}, CompanyStatus.endorsed,
      'Endorsed by PUPUK', (c) => '${c.name} was approved by PUPUK and endorsed for SSM registration.');

  /// SAMS-REQ-111 / UC-100 A3: "Return for revision" with a remark.
  Result returnForRevision(String adminId, String companyId, String remark) {
    if (remark.trim().isEmpty) return const Result.fail('A remark is required when returning an application.');
    final r = _adminMove(adminId, companyId, {CompanyStatus.submitted, CompanyStatus.underReview},
        CompanyStatus.returned, 'Application returned', (c) => '${c.name} needs revision: ${remark.trim()}',
        remark: remark.trim(), type: NotifType.warning);
    return r;
  }

  /// UC-100 step 9: "Mark as submitted to SSM".
  Result markSubmittedToSsm(String adminId, String companyId) => _adminMove(
      adminId, companyId, {CompanyStatus.endorsed}, CompanyStatus.ssmProcessing,
      'Submitted to SSM', (c) => '${c.name} has been submitted to SSM for registration.');

  /// SAMS-REQ-112: record the 12-digit SSM number.
  Result confirmSsm(String adminId, String companyId, String ssmNumber) {
    final number = ssmNumber.replaceAll(RegExp(r'[\s-]'), '');
    if (!RegExp('^\\d{${AppConfig.ssmNumberLength}}\$').hasMatch(number)) {
      return const Result.fail('The SSM registration number must be exactly 12 digits.');
    }
    if (db.companies.any((c) => c.ssmNumber == number && c.id != companyId)) {
      return const Result.fail('This SSM number is already recorded for another company.');
    }
    final c = db.companyById(companyId);
    if (c != null && c.status == CompanyStatus.ssmProcessing) c.ssmNumber = number;
    return _adminMove(adminId, companyId, {CompanyStatus.ssmProcessing}, CompanyStatus.ssmRegistered,
        'SSM registered', (c) => '${c.name} is now registered with SSM ($number). Congratulations!',
        type: NotifType.success);
  }

  /// SAMS-REQ-301 (UC-300 A3): log monthly revenue and employees.
  Result logProgress(String userId, String companyId,
      {required int year, required int month, required double revenue, required int employees}) {
    final c = db.companyById(companyId);
    if (c == null) return const Result.fail('Company not found.');
    if (!c.involves(userId)) return const Result.fail('You can only log progress for your own company.');
    if (c.status != CompanyStatus.ssmRegistered) {
      return const Result.fail('Progress can only be logged for an SSM-registered company.');
    }
    if (revenue < 0) return const Result.fail('Revenue cannot be negative.');
    if (employees < 0) return const Result.fail('Employee count cannot be negative.');
    final now = DateTime.now();
    if (year * 100 + month > now.year * 100 + now.month) {
      return const Result.fail('You cannot log progress for a future month.');
    }
    final existing = c.progress.where((p) => p.year == year && p.month == month).firstOrNull;
    if (existing != null) {
      existing
        ..revenue = revenue
        ..employees = employees
        ..loggedAt = now;
    } else {
      c.progress.add(ProgressEntry(year: year, month: month, revenue: revenue, employees: employees, loggedAt: now));
    }
    _changed();
    return Result.ok('Progress for ${monthLabel(year, month)} saved.');
  }

  double totalRevenue(Company c) => c.progress.fold(0.0, (s, p) => s + p.revenue);

  // ------------------------------------------------------------ helpers
  Result _adminMove(String adminId, String companyId, Set<CompanyStatus> from, CompanyStatus to,
      String title, String Function(Company) body,
      {String? remark, NotifType type = NotifType.info}) {
    final admin = db.users[adminId];
    if (admin == null || admin.role != UserRole.admin) {
      return const Result.fail('Only the PUPUK Administrator can change the status.');
    }
    final c = db.companyById(companyId);
    if (c == null) return const Result.fail('Application not found.');
    if (!from.contains(c.status)) {
      return Result.fail('This action is not available while the status is "${c.status.label}".');
    }
    if (remark != null) c.remark = remark;
    _move(c, to, by: adminId, remark: remark);
    _notifyApplicants(c, title, body(c), type: type); // REQ-108
    return Result.ok('Status changed to "${to.label}".');
  }

  void _move(Company c, CompanyStatus to, {String? by, String? remark}) {
    c.status = to;
    c.history.add(StatusEvent(status: to, date: DateTime.now(), by: by, remark: remark));
    _changed();
  }

  void _notifyApplicants(Company c, String title, String body, {NotifType type = NotifType.info}) {
    final ids = {c.ownerId, ...c.partners.map((p) => p.matric)};
    for (final id in ids) {
      notifier.send(id, title, body, type: type);
    }
  }
}
