# ELANPLAIR-UP website: installation

This archive is the complete ELANPLAIR-UP website: the web version of the app (the same screens,
features and languages as the Android app: kk / ru / en), the PHP API and the MySQL database
schema. The website and the Android app use the same accounts and the same data.

```
ELANPLAIR-UP-WEBSITE/
├── public_html/              upload the CONTENTS of this folder into your website folder
│   ├── index.html, main.dart.js, flutter*.js, assets/, canvaskit/, icons/   the website
│   ├── .htaccess             website rules (keep it; it is a hidden file)
│   └── api/                  the PHP API
│       ├── index.php, .htaccess, install.html
│       └── _private/         not reachable from the web (.htaccess denies it)
│           ├── lib/          PHP code + config.example.php
│           ├── migrations/   database schema (applied automatically)
│           ├── bank/         question bank imported into MySQL
│           └── backups/      database backups made before every update
├── database/001_init.sql     the same schema, if you prefer to import it in phpMyAdmin
└── README.md
```

## Requirements

- PHP 8.1 or newer with `pdo_mysql`, `mbstring`, `json`, `zlib` (standard on most hosting)
- MySQL 5.7+ / 8 or MariaDB 10.3+
- Apache with `.htaccess` enabled (mod_rewrite) and HTTPS for your domain

## 1. Create the database

In the hosting control panel, create a MySQL database and a database user with all privileges on
it. Write down: host (often `localhost`), database name, user, password.

## 2. Create the configuration file

In `public_html/api/_private/lib/`, copy `config.example.php` to `config.php` and fill in:

| Setting | Value |
|---|---|
| `db_host`, `db_port`, `db_name`, `db_user`, `db_password` | from step 1 |
| `install_token` | a long random value you make up (at least 24 characters, letters and digits) |
| `admin_username`, `admin_initial_password` | the first administrator; created once, must change the password at the first sign-in |
| `allowed_origins` | `['https://your-domain']` (optional) |

Keep `config.php` private: do not send it to anyone or put it in GitHub.

## 3. Upload with FTP

Use an FTP client that supports encryption (for example FileZilla: protocol **SFTP**, or
**FTP – Require explicit FTP over TLS**). Do not use plain, unencrypted FTP.

1. Connect to your hosting and open the website folder (usually `public_html`, or the folder of
   your domain).
2. Upload **everything inside** `ELANPLAIR-UP-WEBSITE/public_html/` into that folder, keeping the
   folders. Show hidden files in your FTP client so the `.htaccess` files are uploaded too.
3. Existing files with other names are not touched. If an older ELANPLAIR-UP version is there,
   download a copy of its `api/` folder and `index.html` first as a backup; the new files replace them.

## 4. Set up the database

Open `https://your-domain/api/install.html`, enter the `install_token` from `config.php` and press
the button. It backs up the database, creates the tables, creates the first administrator and
imports the question bank, then shows how many questions each subject has. Run it again after
every website update; it only applies what is new.

(Alternative: import `database/001_init.sql` in phpMyAdmin first. The install page still needs to
run once for the administrator and the questions.)

## 5. Check

- `https://your-domain/` shows the sign-in page (Kazakh / Russian / English switch at the top).
- `https://your-domain/api/system/health` shows `"ok":true,"db":true`.
- `https://your-domain/api/_private/migrations/001_init.sql` must NOT download (403 or 404).
  If it does, your hosting ignores `.htaccess`; contact the hosting support.
- Sign in as the administrator, change the temporary password, open the admin panel.

### After the first administrator sign-in

- In `config.php`, empty `admin_initial_password` (set it to `''`). It is used only once, when no
  administrator exists, and is never needed again.
- Change `install_token` to a new random value. You only need it again to run the install page
  after a website update.
- In the admin panel, give a second trusted person the administrator role (Accounts > account >
  Role), so the panel stays reachable if one password is lost. The server never lets you remove
  or block the last administrator.
- There is no public sign-up and no way to become an administrator from the website or the app:
  only an administrator can create accounts or change roles, and the server checks this on every
  request.

## Android app

The Android app connects to this website when it is built with your address:
`flutter build apk --release --dart-define=API_BASE_URL=https://your-domain/api --dart-define=SITE_URL=https://your-domain --dart-define=UPDATE_MANIFEST_URL=https://your-domain/download/version.json`
(the GitHub Actions workflow does this when the `SITE_URL` setting is set). Put the APK and its
`version.json` in `public_html/download/` (`elanplair-up.apk`) so the website's
"Download the Android app" button and the in-app updater find it.

## Security notes

- Passwords are stored only as Argon2id/bcrypt hashes; administrator rights are checked by the server.
- The API refuses plain `http://`; use HTTPS.
- `install.html` does nothing without the `install_token`; you can change the token in
  `config.php` at any time.

## If the page stays dark blue

- The site now loads its files relative to its own address, so it works both at the domain root
  and in a subfolder (for example `https://example.kz/elan/`). Older packages only worked at the
  domain root and showed just the dark background anywhere else.
- If a file is missing, the page now says so and names the file (for example `main.dart.js`).
  Upload that file again; a large file that was cut off during upload is the usual cause.
- Open the site with `https://`. Over plain `http://` the page opens but signing in is refused,
  because passwords must never travel unencrypted.
- After uploading a new version, refresh the page with Ctrl+F5 (or clear the browser cache).
