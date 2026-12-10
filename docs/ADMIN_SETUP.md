# First administrator setup

The administrator's username and password are **never** stored in the repository or the app.
They live only in Supabase function secrets, and the password is temporary.

1. Set the secrets (see BACKEND.md step 3), using the username and temporary password you chose:

   ```bash
   supabase secrets set ADMIN_BOOTSTRAP_USERNAME=<username> ADMIN_BOOTSTRAP_PASSWORD=<temporary password>
   supabase secrets set BOOTSTRAP_TOKEN="$(openssl rand -hex 32)"   # at least 24 characters
   ```

2. Call the bootstrap function once:

   ```bash
   SUPABASE_URL=https://<project-ref>.supabase.co BOOTSTRAP_TOKEN=<token> scripts/bootstrap_admin.sh
   # → {"ok":true,"username":"...","must_change_password":true}
   ```

   It refuses to run if any administrator already exists (HTTP 409) or the token is wrong (401).

3. Open the app and log in with that username and temporary password. The app forces a password
   change (8+ characters, letters and digits). Admin rights stay disabled on the server until this is done.

4. Remove the bootstrap secrets so they cannot be reused:

   ```bash
   supabase secrets unset ADMIN_BOOTSTRAP_PASSWORD BOOTSTRAP_TOKEN
   ```

5. Create students and more admins from **Admin → Users**. Each new account gets a temporary password
   and must change it at first login.

Lost admin password: another admin can reset it in the app. If no admin can log in, reset it in the
Supabase dashboard (Authentication → Users), then set `must_change_password = true` on that profile.
