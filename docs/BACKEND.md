# Backend deployment (Supabase)

## 1. Create the project

1. Create a project at https://supabase.com (region close to Kazakhstan, e.g. Frankfurt).
2. **Authentication → Sign In / Providers**: turn **off** "Allow new users to sign up", turn off
   anonymous sign-ins, and turn off "Confirm email". (The same values are in `supabase/config.toml`.)
3. Note the Project URL, the anon/publishable key and the service-role key (Settings → API).
   The service-role key stays on the server; never put it in the app or in GitHub Actions.

## 2. Push the database

```bash
npm i -g supabase            # or brew install supabase/tap/supabase
supabase login
supabase link --project-ref <project-ref>
supabase db push             # applies supabase/migrations/*
psql "<connection string>" -f supabase/seed.sql   # catalog, lessons and the starter question bank
```

`seed.sql` is idempotent (upserts), so it can be re-run after rebuilding the bank.

Migrations include the question history used for the 7-day rotation (`question_history`,
`record_question_views`) and the admin bank progress report (`admin_bank_progress`).

## 3. Deploy the Edge Functions

```bash
supabase secrets set \
  USERNAME_EMAIL_DOMAIN=users.elanplair.invalid \
  BOOTSTRAP_TOKEN="$(openssl rand -hex 32)" \
  ADMIN_BOOTSTRAP_USERNAME=<admin username> \
  ADMIN_BOOTSTRAP_PASSWORD=<temporary admin password>

supabase functions deploy bootstrap-admin --no-verify-jwt
supabase functions deploy change-password
supabase functions deploy admin-users
```

`SUPABASE_URL`, `SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY` are provided to functions
automatically. Keep the BOOTSTRAP_TOKEN value somewhere safe for step 4 of the admin guide.

## 4. Point the app at the backend

Add `SUPABASE_URL` and `SUPABASE_ANON_KEY` as GitHub Actions secrets (see README) and re-run the
workflow, or pass them with `--dart-define` when building locally.

## Security model (summary)

* No sign-up path exists: Auth sign-up is disabled and accounts are created only by the
  `admin-users` function after it verifies the caller is an active admin who has changed the bootstrap password.
* Usernames map to internal addresses `<username>@USERNAME_EMAIL_DOMAIN`; passwords are hashed by Supabase Auth.
  The `profiles` table has no password column.
* Row Level Security is enabled on every table. Students read published content and only their own
  progress; they cannot change their role, status or permissions (no client write policy on `profiles`).
* `is_admin()` is true only for an active admin with `must_change_password = false`, so a leaked
  bootstrap password cannot be used for admin actions.
* Scores are recomputed on the server in `submit_attempt`; the client score is ignored.
* Blocking a user bans the Auth account, closes sessions and is enforced by RLS.
* Login events, sessions and every admin action are written to `auth_events` and `admin_audit_log`.
  No passwords or tokens are logged.

## Running the database tests locally

```bash
PGHOST=localhost PGPORT=5432 PGUSER=postgres bash supabase/tests/run.sh
```
