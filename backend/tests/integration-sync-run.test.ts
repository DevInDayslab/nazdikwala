import { describe, expect, it } from "bun:test";
import { randomUUID } from "node:crypto";
import postgres from "postgres";

import { createRepositories } from "../src/repositories/index.js";
import { drizzle } from "drizzle-orm/postgres-js";
import * as schema from "../src/db/schema/index.js";
import { isPgUniqueViolation } from "../src/utils/errors.js";
import { ensureIntegrationMigrations } from "./helpers/integration-migrations.js";

describe("integration sync run invariants", () => {
  const hasDatabase = Boolean(process.env.DATABASE_URL);

  it(
    "allows only one RUNNING sync run per integration_id",
    async () => {
    if (!hasDatabase) return;

    const sql = postgres(process.env.DATABASE_URL!, { max: 1 });
    await ensureIntegrationMigrations(sql);

    const integrationId = randomUUID();
    const vendorIntegrationId = randomUUID();
    const vendorId = randomUUID();
    const ownerUserId = randomUUID();

    await sql`
      INSERT INTO users (id, role, phone, is_active)
      VALUES (${ownerUserId}, 'VENDOR', ${`9${Date.now().toString().slice(-9)}`}, true)
    `;
    await sql`
      INSERT INTO vendors (
        id, owner_user_id, name, unique_nazdikwala_id, vendor_kind,
        latitude, longitude, locality
      ) VALUES (
        ${vendorId},
        ${ownerUserId},
        'Sync Run Isolation Shop',
        ${`TST${Date.now()}`},
        'SHOP',
        23.25,
        77.41,
        'Test'
      )
    `;
    await sql`
      INSERT INTO vendor_integrations (
        id, vendor_id, provider, status, settings, integration_id
      ) VALUES (
        ${vendorIntegrationId},
        ${vendorId},
        'BILLING_BABA',
        'CONNECTED',
        '{}'::jsonb,
        ${integrationId}
      )
    `;

    const db = drizzle(sql, { schema });
    const repos = createRepositories(db);

    await repos.integrationSync.createSyncRun({
      integrationId,
      vendorIntegrationId,
      runType: "INITIAL_RECONCILE",
      entityType: "PRODUCT_ITEM",
      phase: "MATCH",
    });

    let secondRejected = false;
    try {
      await repos.integrationSync.createSyncRun({
        integrationId,
        vendorIntegrationId,
        runType: "INITIAL_RECONCILE",
        entityType: "PRODUCT_ITEM",
        phase: "MATCH",
      });
    } catch (error) {
      secondRejected = isPgUniqueViolation(error);
    }
    expect(secondRejected).toBe(true);

    const running = await repos.integrationSync.findRunningSyncRun(integrationId);
    expect(running?.status).toBe("RUNNING");

    await sql`DELETE FROM integration_sync_runs WHERE integration_id = ${integrationId}`;
    await sql`DELETE FROM vendor_integrations WHERE id = ${vendorIntegrationId}`;
    await sql`DELETE FROM vendors WHERE id = ${vendorId}`;
    await sql`DELETE FROM users WHERE id = ${ownerUserId}`;
    await sql.end({ timeout: 5 });
  },
    { timeout: 30_000 },
  );
});
