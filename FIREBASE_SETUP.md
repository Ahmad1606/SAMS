# Firebase setup: Manage Entrepreneurship Competition (SAMS-UC-200)

This module stores **competitions** and **team registrations** in **Cloud Firestore**.
Every user sees the same data live: when the PUPUK Administrator adds or closes a
competition, it updates on every phone and browser at once.
The other modules (company, KPI, bulletin) still use in-memory demo data.

You do steps 1 to 5 **once**. Teammates only do step 6.

---

## 1. Create the Firebase project

1. Go to https://console.firebase.google.com and sign in with a Google account.
2. Click **Create a project** (or **Add project**).
3. Name it, e.g. `sams-umpsa`, then click **Continue**.
4. Google Analytics is not needed, so you can turn it off. Click **Create project**.

## 2. Create the Firestore database

1. In the left menu, open **Build > Firestore Database > Create database**.
2. Location: **asia-southeast1 (Singapore)**, the closest to Malaysia. You can't change it later.
3. Choose **Start in production mode** and click **Create**.
4. Open the **Rules** tab, delete everything, paste the contents of [`firestore.rules`](firestore.rules) from this project, and click **Publish**.

## 3. Install the tools (one time per PC)

1. Install **Node.js LTS** from https://nodejs.org (needed for the Firebase CLI).
2. Open a **new** PowerShell window:
   ```
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```
3. If `flutterfire` is "not recognized", add this folder to your PATH and reopen PowerShell:
   `C:\Users\<you>\AppData\Local\Pub\Cache\bin`

## 4. Connect the app to your Firebase project

In PowerShell, inside the `sams` folder:

```
flutterfire configure --project=sams-umpsa --platforms=web,android,windows
```

(Use your own project id. It's shown in the Firebase console under Project settings.)

This **replaces** `lib/firebase_options.dart` (which is a placeholder now) and creates
`android/app/google-services.json`. Both files must be committed so teammates can
connect to the same database.

> If `flutterfire configure` rewrites `firebase.json` and the `"firestore"` section
> disappears, add it back:
> `"firestore": { "rules": "firestore.rules", "indexes": "firestore.indexes.json" }`

## 5. Run it

```
flutter pub get
flutter run -d chrome
```

On the first run the app uploads the demo competitions to the empty database
automatically. Open **Firestore Database > Data** in the console and you'll see the
`competitions` and `competition_entries` collections.

The Compete screen shows **"Live - synced with Firebase (sams-umpsa)"** when it works.

Try it: log in as **A0001** (admin) in one browser tab and add a competition.
In a second tab, log in as **CB23001** (student) and it appears right away.

## 6. Teammates

After you push `lib/firebase_options.dart`, `android/app/google-services.json`,
`firebase.json` and `firestore.rules` to GitHub, teammates only need:

```
git pull
flutter pub get
flutter run -d chrome
```

They don't need the Firebase CLI or `flutterfire` unless they change Firebase settings.
To let them open the Firebase console, add them under **Project settings > Users and permissions**.

---

## Data model

### `competitions/{competitionId}`

| Field | Type | Example |
|---|---|---|
| name | string | "Pitch@UMPSA Student Venture Day" |
| organizer | string | "PUPUK UMPSA" |
| description | string | "Five-minute pitch..." |
| level | string | `university` / `state` / `national` / `international` |
| entryDeadline | timestamp | 2026-12-16 |
| eventDate | timestamp | 2026-12-23 (must be on or after entryDeadline) |
| tags | array of string | ["FinTech", "Food"] (at least one, used for recommendations) |
| prize | string | "RM3,000 + incubation slot" |
| eligibility | string | `students` / `staff` / `both` |
| faculties | array of string | [] = all faculties, or ["FK", "FIM"] |
| entriesClosed | boolean | true when the admin pressed "Close entries" |
| createdAt, updatedAt | timestamp | |

### `competition_entries/{competitionId}_{userId}`

| Field | Type | Example |
|---|---|---|
| competitionId | string | "CP1023" |
| userId | string | "CB23001" (team leader) |
| projectId | string or null | "P1001" |
| teamName | string | "SewaBuku" |
| members | array of string | ["CB23012"] |
| registeredAt | timestamp | |

The document id `<competitionId>_<userId>` means a user can only register **once**
per competition. The database itself refuses a second registration.

## What the security rules enforce

- Anyone can **read** competitions and registrations.
- A competition can only be saved with all required fields, a valid level and
  eligibility, at least one tag, and an event date on or after the deadline.
- Competitions can't be deleted.
- A registration can only be created if the competition exists, entries aren't closed,
  and the deadline hasn't passed. It can't be edited or deleted afterwards.

**Limitation:** SAMS login is not on Firebase Authentication yet (that belongs to the
UC-100 module), so the rules can't check *who* is writing. That's fine for a class
project. Once Firebase Auth is added, require `request.auth != null` and an admin role
for writes to `competitions`.

## How the code is organised

| File | Role |
|---|---|
| `lib/model/repository/competition_repository.dart` | Data layer: interface for what the module needs from a database |
| `lib/services/firestore_competition_service.dart` | Firebase service: Firestore implementation and the field mapping above |
| `lib/services/firebase_service.dart` | Firebase service: starts Firebase; falls back to demo data if Firebase isn't configured |
| `lib/controller/competition_controller.dart` | Business logic layer: rules (REQ-201..209); saves changes and listens for live updates |
| `lib/main.dart` | Calls `FirebaseService.initialize()` and passes the Firestore service to the controllers |
| `lib/screen/competition/competition_widgets.dart` | Application layer: `CloudStatusBanner` shows Live / Connecting / Demo mode / Error |
| `test/competition_sync_test.dart` | Tests the sync with a fake database (no internet needed) |
| `firestore.rules` | Security rules (paste into the console or `firebase deploy --only firestore:rules`) |

## Troubleshooting

| Problem | Fix |
|---|---|
| Banner says "Firebase is not set up" | `lib/firebase_options.dart` is still the placeholder. Do step 4. |
| `PERMISSION_DENIED` in the banner | The rules aren't published, or the data breaks a rule. Re-publish `firestore.rules` (step 2.4). |
| `pub get` fails on firebase / cloud_firestore | Your Flutter is too old or too new for the version range. Paste the error to get the range adjusted. |
| Android build: "minSdkVersion 21 cannot be smaller than 23" | Already fixed: `android/app/build.gradle` uses `minSdk = 23`. |
| Windows build is very slow the first time | Firestore downloads its C++ SDK once. Use `-d chrome` while developing. |
| Old demo data keeps coming back | The app only uploads demo data when `competitions` is empty. Delete the collections in the console to start fresh. |
