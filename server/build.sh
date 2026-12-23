#!/usr/bin/env bash
# Assembles the API for upload: OUT/api/{index.php,.htaccess,_private/{lib,migrations,bank}}.
# Usage: server/build.sh OUT_DIR   (run from anywhere; the config file is written separately)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(dirname "$here")"
out="${1:?output directory}"
mkdir -p "$out/api/_private/lib" "$out/api/_private/migrations" "$out/api/_private/bank/questions"
cp "$here/api/index.php" "$here/api/.htaccess" "$here/api/install.html" "$out/api/"
cp "$here/api/_private/.htaccess" "$out/api/_private/"
cp "$here"/lib/*.php "$out/api/_private/lib/"
cp "$here"/migrations/*.sql "$out/api/_private/migrations/"
cp "$root/assets/bank/catalog.json" "$out/api/_private/bank/"
cp "$root"/assets/bank/questions/*.json "$out/api/_private/bank/questions/"
for d in lib migrations bank; do printf 'Require all denied\nDeny from all\n' > "$out/api/_private/$d/.htaccess"; done
echo "API assembled in $out/api"
