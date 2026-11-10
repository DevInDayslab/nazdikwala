import crypto from "node:crypto";
import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import type { FastifyInstance } from "fastify";
import postgres from "postgres";
import { buildApp } from "../src/app.js";
import { getDb } from "../src/db/index.js";
import { integrationPlatformSecrets } from "../src/db/schema/integration-platform.js";
import { computeIntegrationHmac } from "../src/integrations/integration-crypto.js";
import { PlatformSecretService } from "../src/integrations/platform-secret.service.js";

const hasDatabase = Boolean(process.env.DATABASE_URL);
let migrationReady = false;

async function probeIntegrationPlatformTable(): Promise<boolean> {
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) {
    return false;
  }
  const sql = postgres(databaseUrl, { max: 1 });
  try {
    await sql`select 1 from integration_platform_secrets limit 1`;
    return true;
  } catch {
    return false;
  } finally {
    await sql.end();
  }
}

function signPlatform(secret: string, payload: unknown) {
  const body = JSON.stringify(payload);
  const timestamp = String(Math.floor(Date.now() / 1000));
  const signature = computeIntegrationHmac(secret, timestamp, body);
  return {
    body,
    headers: {
      "content-type": "application/json",
      "x-integration-timestamp": timestamp,
      "x-integration-signature": signature,
    },
  };
}

describe.skipIf(!hasDatabase)("Billing Baba platform authentication", () => {
  let app: FastifyInstance;
  const platformSecret = crypto.randomBytes(32).toString("hex");
  const encryptionKey = crypto.randomBytes(32).toString("base64");

  beforeAll(async () => {
    migrationReady = await probeIntegrationPlatformTable();
    if (!migrationReady) {
      if (process.env.REQUIRE_INTEGRATION_ACCEPTANCE === "1") {
        throw new Error(
          "integration_platform_secrets is missing; run NW migrations (0031+) on DATABASE_URL",
        );
      }
      return;
    }

    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";
    process.env.INTEGRATION_SECRET_ENCRYPTION_KEY = encryptionKey;
    process.env.BILLING_BABA_INTEGRATION_PLATFORM_SECRET = platformSecret;
    process.env.BILLING_BABA_API_BASE_URL = "http://billing-baba.test/api/v1";
    delete process.env.BILLING_BABA_OUTBOUND_PLATFORM_SECRET;

    const db = getDb(process.env.DATABASE_URL!);
    if (db) {
      await db.delete(integrationPlatformSecrets);
    }

    app = buildApp();
    await app.ready();
  });

  afterAll(async () => {
    if (app) {
      await app.close();
    }
  });

  it(
    "accepts Platform-HMAC on platform ping",
    async () => {
      if (!migrationReady) {
        return;
      }
      const signed = signPlatform(platformSecret, { schema_version: 1 });
      const response = await app.inject({
        method: "POST",
        url: "/v1/integrations/billing-baba/platform/ping",
        headers: signed.headers,
        payload: signed.body,
      });
      expect(response.statusCode).toBe(200);
      expect((response.json() as { data: { ok: boolean } }).data.ok).toBe(true);
    },
  );

  it(
    "rejects invalid platform signature",
    async () => {
      if (!migrationReady) {
        return;
      }
      const signed = signPlatform("wrong-secret", { schema_version: 1 });
      const response = await app.inject({
        method: "POST",
        url: "/v1/integrations/billing-baba/platform/ping",
        headers: signed.headers,
        payload: signed.body,
      });
      expect(response.statusCode).toBe(401);
    },
  );

  it(
    "provisions outbound signing secret in DB",
    async () => {
      if (!migrationReady) {
        return;
      }
      const integration = app.config.integration;
      expect(integration).not.toBeNull();
      const platform = new PlatformSecretService(
        integration!,
        app.config.databaseUrl,
      );
      const prev = process.env.BILLING_BABA_OUTBOUND_PLATFORM_SECRET;
      delete process.env.BILLING_BABA_OUTBOUND_PLATFORM_SECRET;
      await platform.seedOutboundToBillingBabaPlatformSecret(platformSecret);
      const primary = await platform.getPrimaryOutboundToBillingBabaSecret();
      expect(primary).toBe(platformSecret);
      if (prev !== undefined) {
        process.env.BILLING_BABA_OUTBOUND_PLATFORM_SECRET = prev;
      }
    },
    { timeout: 30_000 },
  );

  it(
    "keeps previous inbound secret during rotation overlap",
    async () => {
      if (!migrationReady) {
        return;
      }
      const integration = app.config.integration!;
      const platform = new PlatformSecretService(
        integration,
        app.config.databaseUrl,
      );
      const rotated = await platform.rotateInboundBillingBabaSecret();
      const secrets = await platform.getInboundBillingBabaVerificationSecrets();
      expect(secrets).toContain(rotated.platform_secret);
      expect(secrets).toContain(platformSecret);
    },
  );
});
