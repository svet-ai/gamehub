#!/usr/bin/env bash
# Runs migrations, seed and RLS/RPC tests against a throwaway PostgreSQL database.
# Usage: PGHOST=... PGPORT=... PGUSER=postgres supabase/tests/run.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
DB=${TEST_DB:-elanplair_test}
psql -q -v ON_ERROR_STOP=1 -d postgres -c "drop database if exists $DB" -c "create database $DB"
for f in supabase/tests/supabase_stub.sql supabase/migrations/*.sql supabase/seed.sql supabase/tests/rls_test.sql; do
  psql -q -v ON_ERROR_STOP=1 -d "$DB" -f "$f"
done
