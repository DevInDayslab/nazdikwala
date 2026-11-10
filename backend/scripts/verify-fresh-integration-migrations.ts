/**
 * Applies 0031 → 0035 on a throwaway DB with pre-integration baseline tables only.
 * Run from backend/: bun run scripts/verify-fresh-integration-migrations.ts
 */
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import postgres from "postgres";

const MIGRATIONS = [
  "0031_vendor_integrations_phase_a.sql",
  "0032_integration_phase_b.sql",
  "0033_integration_partner_credentials.sql",
  "0034_integration_phase_c.sql",
  "0035_integration_phase_d.sql",
  "0036_integration_platform_secrets.sql",
  "0037_billing_baba_integration_auth.sql",
  "0038_integration_outbound_peer_not_ready.sql",
] as const;

function urlWithDb(databaseUrl: string, dbName: string) {
  const parsed = new URL(databaseUrl);
  parsed.pathname = `/${dbName}`;
  return parsed.toString();
}

async function applyFile(client: postgres.Sql, name: string) {
  const sql = readFileSync(resolve(import.meta.dir, `../drizzle/${name}`), "utf8");
  for (const statement of sql.split("--> statement-breakpoint")) {
    const trimmed = statement.trim();
    if (trimmed) {
      await client.unsafe(trimmed);
    }
  }
}

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) {
  console.error("DATABASE_URL is required");
  process.exit(1);
}

const dbName = `nw_int_mig_${Date.now()}`;
const admin = postgres(urlWithDb(databaseUrl, "postgres"), { max: 1 });
await admin.unsafe(`CREATE DATABASE ${dbName}`);
await admin.end();

const client = postgres(urlWithDb(databaseUrl, dbName), { max: 1 });

await client.unsafe(`
  CREATE TABLE vendor_integrations (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
    vendor_id uuid NOT NULL,
    provider varchar(64) NOT NULL,
    status varchar(32) NOT NULL DEFAULT 'DISCONNECTED',
    config jsonb,
    created_at timestamptz DEFAULT now() NOT NULL,
    updated_at timestamptz DEFAULT now() NOT NULL
  );
  CREATE TABLE products (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL
  );
  CREATE TABLE vendors (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL
  );
  CREATE TABLE inventory (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
    product_id uuid NOT NULL UNIQUE
  );
  CREATE TABLE orders (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL
  );
`);

for (const file of MIGRATIONS) {
  console.info(`Applying ${file}...`);
  await applyFile(client, file);
}

const checks = await client<{ name: string; ok: boolean }[]>`
  SELECT 'integration_entity_mappings' AS name,
         to_regclass('public.integration_entity_mappings') IS NOT NULL AS ok
  UNION ALL
  SELECT 'integration_sync_runs',
         to_regclass('public.integration_sync_runs') IS NOT NULL
  UNION ALL
  SELECT 'settings_not_config',
         EXISTS (
           SELECT 1 FROM information_schema.columns
           WHERE table_name = 'vendor_integrations' AND column_name = 'settings'
         )
         AND NOT EXISTS (
           SELECT 1 FROM information_schema.columns
           WHERE table_name = 'vendor_integrations' AND column_name = 'config'
         )
  UNION ALL
  SELECT 'outbound_secret_col',
         EXISTS (
           SELECT 1 FROM information_schema.columns
           WHERE table_name = 'vendor_integrations'
             AND column_name = 'outbound_partner_secret_ciphertext'
         )
  UNION ALL
  SELECT 'no_legacy_partner_secret',
         NOT EXISTS (
           SELECT 1 FROM information_schema.columns
           WHERE table_name = 'vendor_integrations'
             AND column_name = 'partner_secret_ciphertext'
         )
  UNION ALL
  SELECT 'running_uidx',
         EXISTS (
           SELECT 1 FROM pg_indexes
           WHERE indexname = 'integration_sync_runs_running_uidx'
         )
  UNION ALL
  SELECT 'integration_events',
         to_regclass('public.integration_events') IS NOT NULL
  UNION ALL
  SELECT 'integration_outbound',
         to_regclass('public.integration_outbound_deliveries') IS NOT NULL
  UNION ALL
  SELECT 'integration_reservations',
         to_regclass('public.integration_marketplace_reservations') IS NOT NULL
  UNION ALL
  SELECT 'inventory_bb_column',
         EXISTS (
           SELECT 1 FROM information_schema.columns
           WHERE table_name = 'inventory' AND column_name = 'available_to_sell_quantity'
         )
  UNION ALL
  SELECT 'order_mapping_col',
         EXISTS (
           SELECT 1 FROM information_schema.columns
           WHERE table_name = 'integration_entity_mappings'
             AND column_name = 'nazdikwala_order_id'
         )
  UNION ALL
  SELECT 'peer_not_ready_enum',
         EXISTS (
           SELECT 1
           FROM pg_enum e
           JOIN pg_type t ON e.enumtypid = t.oid
           WHERE t.typname = 'integration_outbound_status'
             AND e.enumlabel = 'PEER_NOT_READY'
         )
`;

await client.end();

const adminDrop = postgres(urlWithDb(databaseUrl, "postgres"), { max: 1 });
await adminDrop.unsafe(`DROP DATABASE ${dbName} WITH (FORCE)`);
await adminDrop.end();

const failed = checks.filter((row) => !row.ok);
if (failed.length > 0) {
  console.error("Fresh integration migration checks failed:", failed);
  process.exit(1);
}

console.info("Fresh integration migrations OK");
