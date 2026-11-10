import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import type postgres from "postgres";

const INTEGRATION_MIGRATIONS = [
  "0031_vendor_integrations_phase_a.sql",
  "0032_integration_phase_b.sql",
  "0033_integration_partner_credentials.sql",
  "0034_integration_phase_c.sql",
  "0035_integration_phase_d.sql",
] as const;

async function applySqlFile(client: postgres.Sql, fileName: string) {
  const sql = readFileSync(
    resolve(import.meta.dir, `../../drizzle/${fileName}`),
    "utf8",
  );
  for (const statement of sql.split("--> statement-breakpoint")) {
    const trimmed = statement.trim();
    if (trimmed) {
      await client.unsafe(trimmed);
    }
  }
}

export async function ensureIntegrationMigrations(client: postgres.Sql) {
  const phaseA = await client<{ column_name: string }[]>`
    SELECT column_name FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'vendor_integrations'
      AND column_name = 'integration_id' LIMIT 1
  `;
  if (phaseA.length === 0) {
    await applySqlFile(client, INTEGRATION_MIGRATIONS[0]);
  }

  const phaseB = await client<{ table_name: string }[]>`
    SELECT table_name FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'integration_entity_mappings' LIMIT 1
  `;
  if (phaseB.length === 0) {
    await applySqlFile(client, INTEGRATION_MIGRATIONS[1]);
  }

  const outboundCol = await client<{ column_name: string }[]>`
    SELECT column_name FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'vendor_integrations'
      AND column_name = 'outbound_partner_secret_ciphertext' LIMIT 1
  `;
  if (outboundCol.length === 0) {
    await applySqlFile(client, INTEGRATION_MIGRATIONS[2]);
  }

  const eventsTable = await client<{ table_name: string }[]>`
    SELECT table_name FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'integration_events' LIMIT 1
  `;
  if (eventsTable.length === 0) {
    await applySqlFile(client, INTEGRATION_MIGRATIONS[3]);
  }

  const orderMappingCol = await client<{ column_name: string }[]>`
    SELECT column_name FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'integration_entity_mappings'
      AND column_name = 'nazdikwala_order_id' LIMIT 1
  `;
  if (orderMappingCol.length === 0) {
    await applySqlFile(client, INTEGRATION_MIGRATIONS[4]);
  }

  const peerNotReady = await client<{ enumlabel: string }[]>`
    SELECT e.enumlabel
    FROM pg_enum e
    JOIN pg_type t ON e.enumtypid = t.oid
    WHERE t.typname = 'integration_outbound_status'
      AND e.enumlabel = 'PEER_NOT_READY'
    LIMIT 1
  `;
  if (peerNotReady.length === 0) {
    await applySqlFile(client, "0038_integration_outbound_peer_not_ready.sql");
  }
}
