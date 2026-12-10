# Publishing Android updates

The app checks `https://github.com/svet-ai/gamehub/releases/latest/download/version.json` when it
starts and from **Profile → Check for updates**. When a newer version exists it shows the release
notes and an **Update now** button, downloads the APK with a progress bar, verifies its SHA-256 and
opens Android's package installer, where the user confirms. Account, results and progress are kept:
an update installs over the existing app with the same application id (`kz.elanplair.elanplair_up`).

## One-time setup (manual)

1. **Create the release signing key once and keep it forever.** Android only installs an update that
   is signed with the same key as the installed app. If the key is lost, users must uninstall and
   reinstall.

   ```bash
   keytool -genkeypair -v -keystore release.jks -keyalg RSA -keysize 4096 -validity 10000 -alias elanplair
   base64 -w0 release.jks > release.jks.b64
   ```

   Store `release.jks` and its passwords in a password manager. Never commit them.

2. Add GitHub Actions secrets (Settings → Secrets and variables → Actions):
   `ANDROID_KEYSTORE_BASE64` (contents of `release.jks.b64`), `ANDROID_KEYSTORE_PASSWORD`,
   `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, plus `SUPABASE_URL` and `SUPABASE_ANON_KEY`.
   The release job refuses to run without the keystore.

3. Optional repository **variables**: `MIN_SUPPORTED_VERSION_CODE` (older versions are forced to
   update) and `UPDATE_MANDATORY=true` (force every update).

4. The repository (or at least its releases) must be readable without login, because the app
   downloads `version.json` and the APK anonymously. If the repository is private, host the files
   elsewhere and build with `--dart-define=UPDATE_MANIFEST_URL=https://…/version.json`.

## Releasing a version

1. Draft a GitHub Release with a tag like `v1.2.3` and publish it. Release notes may be translated:

   ```
   General notes (shown when no translation exists)
   [kk]
   Қазақша сипаттама
   [ru]
   Описание на русском
   [en]
   English notes
   ```

   Add `[mandatory]` anywhere in the notes to force the update.

2. The workflow builds a signed APK with version name `1.2.3` and version code `1002003`
   (`major·1,000,000 + minor·1,000 + patch`, always increasing), and attaches to the release:
   `elanplair-up-1.2.3.apk`, `elanplair-up-1.2.3.apk.sha256` and `version.json`.

## version.json

```json
{
  "version_name": "1.2.3",
  "version_code": 1002003,
  "apk_url": "https://github.com/svet-ai/gamehub/releases/download/v1.2.3/elanplair-up-1.2.3.apk",
  "release_notes": {"kk": "…", "ru": "…", "en": "…", "default": "…"},
  "min_supported_version_code": 0,
  "mandatory": false,
  "sha256": "64 hex characters"
}
```

## Safety

* Only `https` URLs are accepted; a file whose SHA-256 does not match is deleted and never installed.
* The APK is stored in the app's private cache and shared with the installer through a FileProvider
  limited to that folder.
* Android asks the user to allow "Install unknown apps" for ELANPLAIR-UP the first time; the app
  explains this and opens the right settings page. Android verifies the signature on every update.
* In-app updates are for APKs distributed through GitHub. Builds published on Google Play should be
  updated through Play instead (Play does not allow self-updating apps).
