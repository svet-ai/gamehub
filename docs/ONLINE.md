# ELANPLAIR-UP online: website + Android app + one database

The Android app and the website are the same Flutter code. Both talk to one PHP API, which stores
everything in one MySQL database. A student signs in with the same username and password on both
and sees the same results, progress, bookmarks, mistakes, notes and notifications.

```
Android app ─┐                       ┌─ MySQL (users, sessions, results, questions, ...)
             ├── https ── PHP API ───┤
Website  ────┘   (same site, /api)   └─ backups before every database update
```

## What is where

| Part | Folder |
|---|---|
| API (PHP 8.1+, PDO MySQL, no framework) | `server/lib/*.php`, front controller `server/api/index.php` |
| Database migrations | `server/migrations/*.sql` (applied in order, recorded in `schema_migrations`) |
| API tests (real MySQL/MariaDB) | `server/tests/api_test.php` |
| App online client | `lib/services/api_client.dart`, `sync_service.dart`, online parts of `auth_service.dart`, `admin_service.dart`, `account_requests.dart`, `state/app_state.dart` |
| App integration test (two app copies, real API) | `test/online_sync_test.dart` |
| Website build | `flutter build web` (same `lib/`), `web/` holds index.html, icons, manifest |
| Deployment | `tools/deploy/deploy.sh`, job `deploy` in `.github/workflows/build-apk.yml` |

## Database tables (migration `001_init`)

| Table | Holds |
|---|---|
| `users` | accounts: role (student/admin), status, permissions, UNT level and target score, `password_hash` (Argon2id or bcrypt), `legacy_hash` (PBKDF2 from an offline device until the first online login) |
| `sessions` | one row per signed-in device; only the SHA-256 of the session token is stored |
| `auth_events`, `audit_log` | login history and every administrator action |
| `failed_logins` | lockout after 5 wrong passwords per username (and 30 per network address) |
| `account_requests` | "Request an account" from the login screen; the chosen password is kept only as a hash and removed after the decision |
| `notifications`, `notification_reads` | announcements (to everyone or one student) and who read them |
| `user_documents` | learning data per student: `attempts`, `bookmarks`, `mistakes`, `question_history`, `study` (JSON with a revision number) |
| `test_results` | one row per finished test (from `attempts`), for statistics and the leaderboard; a repeated upload adds nothing |
| `subjects`, `questions`, `question_deletions` | the question bank; `dup_key` is unique, so duplicate questions cannot be stored |
| `app_meta`, `schema_migrations` | question bank revision, applied migrations |

## Sync and conflicts

Every change is saved on the device first. The app uploads it with the revision it started from.
If no other device changed the same data in between, the upload replaces it (so a removed bookmark
stays removed). Otherwise the server merges: results are joined by id, bookmarks are joined,
mistakes keep the newest entry, question history keeps the latest time, notes and plans are joined
by id (newest wins). Without a connection, uploads wait and are retried (5 s, 20 s, 80 s, ... up to
10 minutes); they also run at the next start or login. The app opens with the saved session and
profile when offline.

Questions: the questions bundled in the app are imported with revision 0. Administrator changes
get a new revision, and devices download only changes after the revision they know. A bundled
question that is removed from the files is switched off (not deleted), so saved results stay
readable.

## Security

- Passwords: `password_hash()` (Argon2id where available). PBKDF2 hashes imported from offline
  devices are verified once and replaced. Plain passwords are never stored or logged.
- Sessions: 256-bit random tokens, stored hashed; ended by logout, blocking, password change or
  reset; sliding expiry of 180 days. The token on the phone is in Android Keystore-backed storage.
- Roles are checked by the server on every administrator route; a student cannot reach them even
  with a modified app. A temporary password must be changed before anything else works.
- All input is validated; all SQL uses prepared statements; JSON documents are size-limited.
- The API refuses plain http (`require_https`). Code, migrations, the question files, backups and
  the configuration are in `api/_private/`, denied by `.htaccess`; the deploy checks they cannot be
  downloaded.
- No credentials are in the repository: the deploy writes `api/_private/lib/config.php` from
  GitHub secrets, with a new install token for every deployment.

## Deployment (GitHub Actions)

Set these under **Settings > Secrets and variables > Actions**:

| Secret | Value |
|---|---|
| `FTP_HOST`, `FTP_PORT`, `FTP_USER`, `FTP_PASSWORD` | hosting connection |
| `DB_HOST`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` (`DB_PORT` optional) | MySQL from the hosting panel |
| `ADMIN_USERNAME`, `ADMIN_INITIAL_PASSWORD` | first administrator, created only if there is none; must change the password at first login |
| `FTP_TLS_FINGERPRINT` (optional) | only if the FTPS certificate cannot be verified and the hosting confirmed its fingerprint |

| Variable (or secret) | Value |
|---|---|
| `SITE_URL` | `https://your-domain` (the APK is built to use `SITE_URL/api`) |
| `DEPLOY_DIR` | the web root on the hosting, for example `public_html` |

Then publish a GitHub Release (or run the workflow by hand). The `deploy` job:

1. Connects only over SFTP or FTPS (explicit or implicit) with a verified certificate. If the host
   offers neither, it stops: the password is never sent over plain FTP.
2. Uploads the API, then calls `system/install`, which makes a backup of all tables, applies new
   migrations, creates the first administrator if needed and imports the question files.
3. Uploads the website and `download/` (APK, `version.json` with SHA-256 for the in-app updater).
   Nothing on the hosting is deleted; unrelated files stay as they are.
4. Checks the website, the API health and that private files are not readable.

The step summary shows the database report with the real number of questions per subject.

## Moving from the offline version

- Students: the first online login on a phone that has their offline account (same username and
  password) uploads that phone's results, bookmarks and notes and merges them with the account.
- Administrator: **Admin > Import / export** shows "Upload data from the offline version" on a
  device that still has offline accounts. It uploads those accounts (password hashes only) and their
  learning data; students then sign in everywhere with their old passwords. Nothing is deleted on
  the device or on the server.

## Running the tests locally

```
# MariaDB/MySQL with an empty database whose name contains "test"
TEST_DB_PASSWORD=... php server/tests/api_test.php
TEST_DB_PASSWORD=... flutter test test/online_sync_test.dart
```
