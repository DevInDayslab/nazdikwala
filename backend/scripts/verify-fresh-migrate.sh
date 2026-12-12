#!/usr/bin/env bash
# ponytail: regression guard — fails if fresh-db migrate breaks (O(1) smoke, not full schema diff).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DB_NAME="${FRESH_MIGRATE_DB_NAME:-nazdikwala_fresh_migrate_ci}"
unset DATABASE_URL
DB_URL="postgres://${PGUSER:-archio}@${PGHOST:-localhost}:${PGPORT:-5432}/${DB_NAME}"

if ! command -v dropdb >/dev/null 2>&1; then
  echo "verify-fresh-migrate: dropdb not found (install PostgreSQL client)" >&2
  exit 1
fi

psql -d postgres -v ON_ERROR_STOP=1 -c \
  "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '${DB_NAME}' AND pid <> pg_backend_pid();" \
  >/dev/null 2>&1 || true
dropdb --if-exists "$DB_NAME"
createdb "$DB_NAME"

(
  cd "$ROOT"
  DATABASE_URL="$DB_URL" bun src/db/migrate.ts
  DATABASE_URL="$DB_URL" bun src/db/migrate.ts
)

psql "$DB_URL" -v ON_ERROR_STOP=1 -c \
  "SELECT to_regclass('public.integration_platform_secrets'), to_regclass('public.vendor_integrations');" >/dev/null

count="$(psql "$DB_URL" -tAc 'SELECT COUNT(*) FROM drizzle.__drizzle_migrations;')"
echo "verify-fresh-migrate: OK (${count} migrations on ${DB_NAME})"
