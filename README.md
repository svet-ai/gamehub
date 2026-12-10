# ELANPLAIR-UP — UNT (ЕНТ / ҰБТ) preparation app

Flutter app for **Android and iOS** (no website) with a **Supabase / PostgreSQL** backend.
Kazakh-first interface with full Kazakh, Russian and English support.

## What is inside

| Area | Highlights |
|---|---|
| Student app | Home, subjects, 12 profile combinations with careers, lessons, practice (by subject, topic, difficulty), full UNT simulation (120 tasks, 140 points, 240 min, official scoring), review with explanations, mistakes notebook, bookmarks, search, statistics and readiness, leaderboard, notifications, profile |
| Admin app (same app, admin role) | Dashboard (accounts, logins, learning analytics, charts), student management (create, edit, reset password, block, delete, permissions), login history and audit logs with search and date filters, question bank (search, filter, add, edit, import JSON/CSV with validation and duplicate detection, export), notifications |
| Security | No public sign-up, admin-only account creation, RLS on every table, server-side rescoring, admin rights disabled until the bootstrap password is changed, passwords only in Supabase Auth (bcrypt), no secrets in the app |
| Offline | Bundled question bank + cached downloads; attempts and bookmarks queue offline and sync idempotently |
| Question rotation | A question shown to a student is not shown again for 7 days; never-seen questions come first. History is stored in the database and survives logout, restarts and updates |
| Sessions | Login persists across app restarts, reboots and updates (tokens in Android Keystore / iOS Keychain, refreshed automatically). Only manual logout (with confirmation) or a server-side revocation ends it |
| Android updates | Checks GitHub Releases at start-up and from Profile → Check for updates, downloads the APK with progress, verifies SHA-256 and opens Android's installer |

## Repository layout

```
lib/                      Flutter app (models, logic, services, state, screens, widgets, l10n)
content/                  Authored question bank, catalog and lessons (source of truth)
tools/question_bank.py    Validate / build / import / export the bank (stdlib only)
assets/bank/              Generated offline bank bundled in the app
supabase/migrations/      Schema, RLS policies, RPC functions
supabase/functions/       Edge Functions: bootstrap-admin, change-password, admin-users
supabase/seed.sql         Generated catalog + lessons + questions
supabase/tests/           Database security tests (run in CI against PostgreSQL 16)
.github/workflows/build-apk.yml   CI: analyze, test, APK + AAB, unsigned iOS build
docs/                     Backend, admin and question bank guides
```

## Build the app

Requirements: Flutter 3.50.2 (stable), Java 17, Android SDK; Xcode for iOS.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon or publishable key>
flutter build appbundle --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
flutter build ios --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

The anon/publishable key is public by design and restricted by RLS. The service-role key is never
put in the app. Without the two defines the app starts in offline demo mode (no login).

### CI (GitHub Actions)

`.github/workflows/build-apk.yml` runs on every push and PR:

1. Question bank check and database security tests (PostgreSQL 16).
2. Flutter install, `pub get`, `analyze`, `test`, release **APK** and **AAB**, uploaded as artifacts
   `elanplair-up-apk` and `elanplair-up-aab`.
3. Unsigned iOS release build on macOS (`elanplair-up-ios-unsigned`).
4. When a GitHub Release is **published** (tag `v1.2.3`): a signed release APK, its `.sha256` and
   `version.json` are attached to the release for the in-app updater. See [docs/RELEASES.md](docs/RELEASES.md).

Repository secrets (Settings → Secrets and variables → Actions):

| Secret | Required | Purpose |
|---|---|---|
| `SUPABASE_URL` | yes, for a working app | Project URL |
| `SUPABASE_ANON_KEY` | yes, for a working app | Anon / publishable key |
| `USERNAME_EMAIL_DOMAIN` | no | Must match the Edge Function secret if you change it |
| `ANDROID_KEYSTORE_BASE64` | for Play Store | `base64 -w0 release.jks` |
| `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | for Play Store | Keystore details |

Without a keystore the release build is signed with the debug key: fine for installing and testing,
not for Play Store. Locally you can instead create `android/key.properties`
(`storeFile`, `storePassword`, `keyAlias`, `keyPassword`); it is git-ignored.

## Backend and admin setup

* [docs/BACKEND.md](docs/BACKEND.md) — deploy the database and Edge Functions.
* [docs/ADMIN_SETUP.md](docs/ADMIN_SETUP.md) — create the first administrator securely.
* [docs/QUESTION_BANK.md](docs/QUESTION_BANK.md) — formats, import/export, growing the bank.
* [docs/QUESTION_BANK_STATUS.md](docs/QUESTION_BANK_STATUS.md) — verified Advanced questions per subject vs. the 3,000 target (generated).
* [docs/RELEASES.md](docs/RELEASES.md) — publishing APK updates, signing key, version.json.

## Content status

The target is **3,000 unique Advanced questions per subject (48,000 in total)**. The bank currently
holds **319 validated questions (755 language rows)**, of which **115 are Advanced**; exact per-subject
counts are in [docs/QUESTION_BANK_STATUS.md](docs/QUESTION_BANK_STATUS.md) and on the admin dashboard.
**The target is not yet met.** Questions are written in Kazakh, Russian and English (language and
literature subjects are in their own language), plus 50 lesson rows. The database, app and import tools
are built for 10k+ questions per subject; admins add more from the app (JSON/CSV import) or through
`content/` + `tools/question_bank.py`.
