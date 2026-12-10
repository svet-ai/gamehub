#!/usr/bin/env bash
# Creates the first administrator by calling the bootstrap-admin Edge Function.
# The admin username/password are NOT passed here: they are read by the function from its secrets
# (ADMIN_BOOTSTRAP_USERNAME / ADMIN_BOOTSTRAP_PASSWORD). This script only proves you hold BOOTSTRAP_TOKEN.
#
# Usage:  SUPABASE_URL=https://<ref>.supabase.co BOOTSTRAP_TOKEN=<token> scripts/bootstrap_admin.sh
set -euo pipefail
: "${SUPABASE_URL:?set SUPABASE_URL, e.g. https://abcd.supabase.co}"
: "${BOOTSTRAP_TOKEN:?set BOOTSTRAP_TOKEN to the same value you stored as a function secret}"
curl -sS --fail-with-body -X POST "${SUPABASE_URL%/}/functions/v1/bootstrap-admin" \
  -H "x-bootstrap-token: ${BOOTSTRAP_TOKEN}" \
  -H "content-type: application/json" \
  -d '{}'
echo
