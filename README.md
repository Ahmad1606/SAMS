# SAMS – SA Management System (PUPUK, UMPSA)

A Flutter mobile app built from **SRS_SAMS 1.1.26** (Group 6). It runs PUPUK's
entrepreneurship activities in one app, for four roles: **Student, Staff,
Faculty Coordinator and PUPUK Administrator**.

| Module | Use case | What's in the app |
|---|---|---|
| Manage User & Company Registration | SAMS-UC-100 | Login by role, profile interests and projects, 3-step company registration (business, then owners and shares, then documents), status timeline, PUPUK review (start review, endorse, return with remark, submit to SSM, confirm 12-digit SSM no.), resubmission, user deactivation, coordinator view of faculty companies |
| Manage Entrepreneurship Competition | SAMS-UC-200 | Admin create, edit and close entries; browse with Open / Closing soon / Closed status; detail page; recommendations by interests, project category, eligibility and deadline; team registration; matching student projects; coordinator view of faculty entries |
| Manage KPI & Progress | SAMS-UC-300 | My KPI ring and breakdown, submit achievement with evidence, coordinator verify or reject with reason, monthly revenue and employee log for SSM companies, interactive dashboard (KPI by faculty, points by category, monthly trend), KPI targets, alert threshold and alerts |
| Manage Bulletin & Media Promotion | SAMS-UC-400 | Admin create, edit, publish, unpublish, delete, pin, audience and cover image; feed for students, staff and coordinators; detail page; "Promote" posts from verified achievements and SSM-registered companies |

Notifications are sent on every status change, recommendation, verification and alert.

## Getting started

Requires Flutter 3.24 or newer (Dart 3.5+). Check with `flutter --version`.

```
git clone <repo-url>
cd sams
flutter pub get
flutter run -d chrome
```

You can also run `flutter run -d windows`, or `flutter run` with an Android phone or emulator connected.
Package versions are locked in `pubspec.lock`. Use `flutter pub get`, not `flutter pub upgrade`, so everyone stays on the same versions.

Run the tests with `flutter test`.

## Firebase (Manage Entrepreneurship Competition)

Competitions and team registrations are stored in **Cloud Firestore**. Follow
[`FIREBASE_SETUP.md`](FIREBASE_SETUP.md) once to connect your own Firebase project.
Until then, the app runs on demo data and the Compete screen shows "Demo mode".

## Demo accounts (password `pass123`)

Pick the matching role on the login screen, or tap an account under **Demo accounts** to fill it in.

| Role | ID | Name | Notes |
|---|---|---|---|
| Student | CB23001 | Ahmad Ali bin Hassan (FK) | SSM company with progress, company under review, pending claim |
| Student | CB23002 | Siti Nurhaliza binti Omar (FK) | Newly submitted company |
| Student | CB23012 | Tan Wei Ling (FIM) | Application returned for revision |
| Student | CB22107 | Arvind a/l Kumar (FTKEE) | Company at SSM processing |
| Student | CB23050 | Nurul Izzah binti Rahman (FIST) | Rejected claim |
| Staff | S04117 | Dr. Hafiz bin Ismail (FIM) | SSM-registered company with progress |
| Faculty Coordinator | C1001 / C1002 / C1003 | FK / FIM / FTKEE | Verify tab has pending claims |
| PUPUK Administrator | A0001 / A0002 | Admin / Director | |

## KPI point rules

| Item (verified only) | Points |
|---|---|
| Programme participation | 2 |
| Competition participant or finalist | 3 |
| Award or podium: University / State / National / International | 5 / 8 / 12 / 20 |
| SSM-registered company (owner and each partner) | 10 |

The personal goal is 50 points per academic year. Faculty attainment is the faculty's points divided by its target. Faculties below the alert threshold (default 50%) are flagged.

## Architecture (3 layers)

```
+-----------------------------------------------------------+
| 1. APPLICATION LAYER            lib/screen                |
|    all screens (by module) + screen/widgets               |
+-----------------------------+-----------------------------+
                              | calls
+-----------------------------v-----------------------------+
| 2. BUSINESS LOGIC LAYER         lib/controller            |
|    app_controller + user, company, competition, kpi,      |
|    bulletin, notification controllers (SAMS-REQ rules)    |
+-----------------------------+-----------------------------+
                              | reads / writes
+-----------------------------v-----------------------------+
| 3. DATA LAYER                   lib/model                 |
|    models (AppUser, Company, Competition, ...)            |
|    model/repository: interface, in-memory store, seed data|
+-----------------------------+-----------------------------+
                              | implemented by
+-----------------------------v-----------------------------+
|    SERVICES                     lib/services              |
|    Firebase start-up + Cloud Firestore storage            |
+-----------------------------------------------------------+
     lib/core (config, theme, formatting, Result) is shared
```

Rules (checked automatically by `test/architecture_test.dart`):
- A layer only imports the layers **below** it.
- Screens never read the data store. They call controllers, for example `app.competitions.register(...)` or `app.userById(id)`.
- `controller` and `model` contain no Flutter widgets.
- All Firebase code is in `lib/services`. Screens, controllers and models never import Firebase; `main.dart` starts `FirebaseService` and passes the Firestore service to the controllers.

## Project structure

```
lib/
  main.dart                   starts Firebase and wires the layers together
  firebase_options.dart       generated by `flutterfire configure`
  core/                       config, theme, formatting, Result type (shared)
  screen/                     APPLICATION LAYER
    auth/ shell/ home/ company/ competition/ kpi/ bulletin/ admin/ common/
    widgets/                  charts, file picker field, status timeline, dialogs
  controller/                 BUSINESS LOGIC LAYER
    app_controller.dart       root controller (wires the others, lookups for screens)
    user_controller.dart  company_controller.dart  competition_controller.dart
    kpi_controller.dart   bulletin_controller.dart notification_controller.dart
  services/                   FIREBASE SERVICES
    firebase_service.dart                  starts Firebase, creates the Firestore services
    firestore_competition_service.dart     Cloud Firestore storage for competitions
  model/                      DATA LAYER
    user.dart company.dart competition.dart kpi.dart bulletin.dart notification.dart attachment.dart
    models.dart               exports all models
    repository/
      competition_repository.dart            interface (implemented in lib/services)
      data_store.dart                        in-memory database (other modules)
      seed_data.dart                         demo data
test/
  controllers_test.dart       business-rule tests named after SAMS-REQ IDs (useful for STD/STR)
  competition_sync_test.dart  Firebase sync tests with a fake database
  architecture_test.dart      enforces the 3-layer rules
  widget_test.dart            login and navigation smoke test
```

## Notes

- **Data:** competitions use Firebase (see above). Other modules keep their data in `DataStore`, which resets when the app restarts. Screens only talk to the controllers, so those modules can move to Firebase the same way later.
- **File uploads** (business plan, IC copy, evidence, cover image) use the `file_picker` package. Files are kept in memory with the record.
