#!/usr/bin/env bash
# Deploys the website (Flutter web build), the PHP API and the latest APK to the hosting.
# Used by the "deploy" job of .github/workflows/build-apk.yml. All credentials come from
# environment variables (GitHub secrets); nothing secret is printed or written to the repository.
#
# Required: FTP_HOST FTP_PORT FTP_USER FTP_PASSWORD DEPLOY_DIR SITE_URL
#           DB_HOST DB_NAME DB_USER DB_PASSWORD
# Optional: DB_PORT (3306), ADMIN_USERNAME ADMIN_INITIAL_PASSWORD (first administrator, created
#           once), FTP_TLS_FINGERPRINT (SHA-256 of the FTPS certificate, if the hosting uses a
#           certificate that cannot be verified), FTP_SSH_HOSTKEY (SFTP host key line),
#           WEB_DIR (build/web), APK_DIR (dist), DRY_RUN=1 (assemble only, no upload)
set -euo pipefail

missing() { local m=""; for v in "$@"; do [ -n "${!v:-}" ] || m="$m $v"; done; echo "${m# }"; }
summary() { echo "$*"; [ -n "${GITHUB_STEP_SUMMARY:-}" ] && echo "$*" >> "$GITHUB_STEP_SUMMARY" || true; }
m="$(missing FTP_HOST FTP_PORT FTP_USER FTP_PASSWORD)"
if [ -n "$m" ]; then
  summary "### Deployment stopped: missing secrets: $m"
  echo "::error::Missing deployment secrets: $m (Settings > Secrets and variables > Actions)"; exit 1
fi
rest="$(missing SITE_URL DEPLOY_DIR DB_HOST DB_NAME DB_USER DB_PASSWORD)"
SITE_URL="${SITE_URL%/}"
if [ -n "$SITE_URL" ]; then
  case "$SITE_URL" in https://*) ;; *) echo "::error::SITE_URL must start with https://"; exit 1 ;; esac
fi
WEB_DIR="${WEB_DIR:-build/web}"
APK_DIR="${APK_DIR:-dist}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT

# ---------------------------------------------------------------- 1. secure protocol only
proto=""
if [ "${DRY_RUN:-}" = 1 ]; then proto=dry-run; banner=""; tls=""; else
banner="$(timeout 20 bash -c "exec 3<>/dev/tcp/$FTP_HOST/$FTP_PORT && head -n1 <&3" 2>/dev/null | tr -d '\r' || true)"
if [[ "$banner" == SSH-* ]]; then
  proto=sftp
elif [[ "$banner" == 220* ]]; then
  # Plain FTP greeting: allowed only if the server upgrades to TLS (AUTH TLS, "explicit FTPS").
  tls="$(timeout 30 openssl s_client -starttls ftp -connect "$FTP_HOST:$FTP_PORT" -servername "$FTP_HOST" -verify_return_error </dev/null 2>&1 || true)"
  if echo "$tls" | grep -q 'BEGIN CERTIFICATE\|Cipher is'; then proto=ftps; fi
else
  # No greeting in clear text: maybe implicit FTPS (TLS from the first byte).
  tls="$(timeout 30 openssl s_client -connect "$FTP_HOST:$FTP_PORT" -servername "$FTP_HOST" </dev/null 2>&1 || true)"
  if echo "$tls" | grep -q 'BEGIN CERTIFICATE\|Cipher is'; then proto=ftps-implicit; fi
fi
fi
if [ -z "$proto" ]; then
  summary "### Deployment stopped: $FTP_HOST:$FTP_PORT offers no SFTP or FTPS"
  echo "::error::The hosting does not support SFTP or FTPS on port $FTP_PORT. The password is never sent over plain FTP."
  exit 1
fi
summary "### Hosting $FTP_HOST:$FTP_PORT: connection over $proto"

lftp_tls=""
if [ "$proto" = ftps ] || [ "$proto" = ftps-implicit ]; then
  cert_ok=yes
  echo "$tls" | grep -q 'Verify return code: 0 (ok)' || cert_ok=no
  fp="$( (echo "$tls" | sed -n '/BEGIN CERTIFICATE/,/END CERTIFICATE/p' | openssl x509 -noout -fingerprint -sha256 2>/dev/null || true) | sed 's/.*=//; s/://g' | tr 'A-F' 'a-f')"
  if [ "$cert_ok" = no ]; then
    want="$(echo "${FTP_TLS_FINGERPRINT:-}" | tr -d ': ' | tr 'A-F' 'a-f')"
    if [ -n "$want" ] && [ "$want" = "$fp" ]; then
      echo "Certificate not verifiable, but it matches FTP_TLS_FINGERPRINT."
      lftp_tls="set ssl:verify-certificate/$fp no;"
    else
      summary "Certificate of $FTP_HOST could not be verified. SHA-256 fingerprint: \`$fp\`"
      echo "::error::The FTPS certificate cannot be verified. If the hosting confirms the fingerprint above, save it as the FTP_TLS_FINGERPRINT secret."
      exit 1
    fi
  fi
fi

case "$proto" in
  sftp)
    mkdir -p ~/.ssh
    if [ -n "${FTP_SSH_HOSTKEY:-}" ]; then echo "$FTP_SSH_HOSTKEY" >> ~/.ssh/known_hosts
    else ssh-keyscan -p "$FTP_PORT" "$FTP_HOST" >> ~/.ssh/known_hosts 2>/dev/null; fi
    url="sftp://$FTP_HOST:$FTP_PORT" ;;
  ftps) url="ftp://$FTP_HOST:$FTP_PORT" ;;
  ftps-implicit) url="ftps://$FTP_HOST:$FTP_PORT" ;;
  *) url="" ;;
esac
settings="set net:max-retries 2; set net:timeout 60; set ftp:ssl-force true; set ftp:ssl-protect-data true; set ftp:ssl-protect-list true; $lftp_tls"
lftp_run() { LFTP_PASSWORD="$FTP_PASSWORD" lftp --env-password -u "$FTP_USER" "$url" -e "$settings $1; bye"; }

if [ -n "$url" ]; then
  # Sign-in check and the folders on the hosting (to find the website folder).
  if ! listing="$(lftp_run 'cls -1 --classify' 2>&1)"; then
    summary "Sign-in or listing failed: \`$(echo "$listing" | tail -n 3 | tr '\n' ' ')\`"
    echo "::error::Could not sign in to the hosting: $(echo "$listing" | tail -n 3 | tr '\n' ' ')"; exit 1
  fi
  summary "Signed in. Folders at the top level: \`$(echo "$listing" | tr '\n' ' ')\`"
  if [ -z "${DEPLOY_DIR:-}" ] && echo "$listing" | grep -qx 'public_html/'; then
    DEPLOY_DIR=public_html; summary "Website folder: public_html (found automatically)"
    rest="$(missing SITE_URL DEPLOY_DIR DB_HOST DB_NAME DB_USER DB_PASSWORD)"
  fi
  if [ -n "${DEPLOY_DIR:-}" ]; then
    sub="$(lftp_run "cls -1 --classify '${DEPLOY_DIR%/}'" 2>&1 | head -n 60 || true)"
    summary "Contents of ${DEPLOY_DIR}: \`$(echo "$sub" | tr '\n' ' ')\`"
  fi
fi
if [ -n "$rest" ]; then
  summary "### Deployment stopped before uploading: missing settings: $rest"
  echo "::error::Missing deployment settings: $rest (Settings > Secrets and variables > Actions)"; exit 1
fi

# ---------------------------------------------------------------- 2. assemble the site
mkdir -p "$out/site"
"$root/server/build.sh" "$out/site" >/dev/null
INSTALL_TOKEN="$(openssl rand -hex 32)" # new for every deployment, never stored anywhere else
export INSTALL_TOKEN
python3 - "$out/site/api/_private/lib/config.php" <<'PY'
import base64, json, os, sys
from urllib.parse import urlparse
e = os.environ
site = urlparse(e["SITE_URL"])
cfg = {
    "db_host": e["DB_HOST"], "db_port": int(e.get("DB_PORT") or 3306), "db_name": e["DB_NAME"],
    "db_user": e["DB_USER"], "db_password": e["DB_PASSWORD"],
    "install_token": e["INSTALL_TOKEN"],
    "admin_username": e.get("ADMIN_USERNAME", ""), "admin_initial_password": e.get("ADMIN_INITIAL_PASSWORD", ""),
    "allowed_origins": [f"{site.scheme}://{site.netloc}"], "require_https": True,
}
blob = base64.b64encode(json.dumps(cfg).encode()).decode()
paths = ("'bank_dir' => __DIR__ . '/../bank', 'migrations_dir' => __DIR__ . '/../migrations', "
         "'backup_dir' => __DIR__ . '/../backups'")
php = ("<?php\n// Written by the deploy workflow from GitHub secrets. Do not edit or commit.\n"
       f"return array_merge(json_decode(base64_decode('{blob}'), true), [{paths}]);\n")
open(sys.argv[1], "w").write(php)
PY
chmod 600 "$out/site/api/_private/lib/config.php"
mkdir -p "$out/site/api/_private/backups"
printf 'Require all denied\nDeny from all\n' > "$out/site/api/_private/backups/.htaccess"

mkdir -p "$out/web"
cp -r "$WEB_DIR"/. "$out/web/"
# Single-page app: unknown paths load index.html; the API and real files are served as they are.
cp "$root/server/web.htaccess" "$out/web/.htaccess"

apk="$(ls "$APK_DIR"/*.apk 2>/dev/null | head -n1 || true)"
if [ -n "$apk" ]; then
  mkdir -p "$out/web/download"
  VERSION_NAME="$(python3 "$root/tools/version.py" name)"; VERSION_CODE="$(python3 "$root/tools/version.py" build)"
  name="elanplair-up-$VERSION_NAME-$VERSION_CODE.apk"
  cp "$apk" "$out/web/download/$name"
  cp "$apk" "$out/web/download/elanplair-up.apk"
  SHA="$(sha256sum "$apk" | cut -d' ' -f1)"
  (cd "$out/web/download" && echo "$SHA  $name" > "$name.sha256")
  NOTES="$(python3 "$root/tools/version.py" notes)"
  APK_URL="$SITE_URL/download/$name" APK="$name" SHA="$SHA" VERSION_NAME="$VERSION_NAME" VERSION_CODE="$VERSION_CODE" \
    NOTES="$NOTES" TAG="v$VERSION_NAME" REPO="${GITHUB_REPOSITORY:-}" python3 "$root/tools/make_version_json.py" > "$out/web/download/version.json"
  summary "APK $VERSION_NAME (build $VERSION_CODE), SHA-256 \`$SHA\`"
fi

if [ "${DRY_RUN:-}" = 1 ]; then
  echo "Dry run: assembled in $out (not uploaded)"; find "$out" -maxdepth 3 | head -50; trap - EXIT; exit 0
fi

# ---------------------------------------------------------------- 3. upload (never deletes)
upload() { # $1 local dir, $2 remote dir
  LFTP_PASSWORD="$FTP_PASSWORD" lftp --env-password -u "$FTP_USER" "$url" -e \
    "$settings mkdir -p -f '$2'; mirror -R --no-perms --parallel=4 --verbose=1 '$1' '$2'; bye"
}
dir="${DEPLOY_DIR%/}"
# The API first (and the database update), then the website that uses it.
upload "$out/site/api" "$dir/api"

# ---------------------------------------------------------------- 4. database update
res="$(curl -sS --max-time 600 -X POST "$SITE_URL/api/system/install" -H "Content-Type: application/json" \
  -H "X-Install-Token: $INSTALL_TOKEN" -d '{}' || true)"
python3 - "$res" <<'PY' || { echo "::error::Database update failed: the API did not answer as expected"; exit 1; }
import json, os, sys
r = json.loads(sys.argv[1])
if "error" in r:
    print("::error::install: " + r["error"]); sys.exit(1)
lines = ["", "#### Database", f"- migrations applied: {', '.join(r['migration']['applied']) or 'none (up to date)'}",
         f"- backup before migration: {'yes' if r['migration']['backup'] else 'not needed'}",
         f"- first administrator: {'created (must change the password at first login)' if r['admin'].get('created') else 'already exists' if not r['admin'].get('missing') else 'NOT created: ADMIN_USERNAME / ADMIN_INITIAL_PASSWORD missing'}",
         "", "#### Question bank in MySQL", "| Subject | Rows | Unique | In all languages | Target |", "|---|---:|---:|---:|---:|"]
for s in r["report"]:
    lines.append(f"| {s['subject_id']} | {s['rows']} | {s['unique_questions']} | {s['complete']} | {s['target']} |")
imp = r.get("import") or []
bad = sum(x["invalid"] + x["duplicates"] for x in imp)
lines.append(f"\nImported from the app files: {sum(x['imported'] for x in imp)}, rejected: {bad}, disabled (no longer in files): {sum(x.get('disabled_stale', 0) for x in imp)}")
text = "\n".join(lines)
print(text)
if os.environ.get("GITHUB_STEP_SUMMARY"):
    open(os.environ["GITHUB_STEP_SUMMARY"], "a").write(text + "\n")
PY

upload "$out/web" "$dir"

# ---------------------------------------------------------------- 5. checks
fail=0
code() { curl -s -o /dev/null -w '%{http_code}' --max-time 30 "$1"; }
[ "$(code "$SITE_URL/")" = 200 ] && curl -s "$SITE_URL/" | grep -q flutter_bootstrap || { echo "::error::$SITE_URL/ does not serve the website"; fail=1; }
curl -s "$SITE_URL/api/system/health" | grep -q '"db":true' || { echo "::error::API health check failed"; fail=1; }
for p in api/_private/migrations/001_init.sql api/_private/bank/catalog.json api/_private/lib/config.php; do
  c="$(code "$SITE_URL/$p")"
  if [ "$c" = 200 ] && [ "$p" != api/_private/lib/config.php ]; then echo "::error::$p is readable from the web (HTTP $c): the hosting ignores .htaccess"; fail=1; fi
done
[ -z "$apk" ] || [ "$(code "$SITE_URL/download/version.json")" = 200 ] || { echo "::error::download/version.json missing"; fail=1; }
[ "$fail" = 0 ] && summary "Website, API and download checked: OK"
exit "$fail"
