#!/usr/bin/env bash
# Builds ELANPLAIR-UP-WEBSITE.zip for uploading by hand (FTP client or the hosting's file manager).
# Usage: tools/deploy/package_zip.sh OUTPUT.zip   (needs Flutter; no secrets are included)
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
zip_out="$(realpath -m "${1:?output zip}")"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
pkg="$work/ELANPLAIR-UP-WEBSITE"
cd "$root"
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --dart-define=API_BASE_URL=/api >/dev/null
mkdir -p "$pkg/public_html" "$pkg/database"
cp -r build/web/. "$pkg/public_html/"
rm -f "$pkg/public_html/.last_build_id" "$pkg/public_html"/*.map
cp server/web.htaccess "$pkg/public_html/.htaccess"
server/build.sh "$pkg/public_html" >/dev/null
cp server/config.example.php "$pkg/public_html/api/_private/lib/config.example.php"
mkdir -p "$pkg/public_html/api/_private/backups"
printf 'Require all denied\nDeny from all\n' > "$pkg/public_html/api/_private/backups/.htaccess"
cp server/migrations/*.sql "$pkg/database/"
cp tools/deploy/WEBSITE_README.md "$pkg/README.md"
python3 tools/version.py show > "$pkg/VERSION.txt"
# Never ship a real configuration.
if find "$pkg" -name config.php | grep -q .; then echo "config.php must not be packaged" >&2; exit 1; fi
rm -f "$zip_out"
(cd "$work" && zip -qr -X "$zip_out" ELANPLAIR-UP-WEBSITE)
echo "$zip_out: $(du -h "$zip_out" | cut -f1), $(cd "$work" && find ELANPLAIR-UP-WEBSITE -type f | wc -l) files"
