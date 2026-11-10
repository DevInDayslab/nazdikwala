import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import { randomUUID } from "node:crypto";
import postgres from "postgres";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";
import {
  installBillingBabaFetchMock,
  resetBillingBabaMock,
  seedBillingBabaCatalogItems,
  seedBillingBabaChallenge,
  setBillingBabaCatalogFailMode,
} from "./helpers/billing-baba-mock.js";
import { ensureIntegrationMigrations } from "./helpers/integration-migrations.js";
import { PlatformSecretService } from "../src/integrations/platform-secret.service.js";
import { getDb } from "../src/db/index.js";
import { integrationPlatformSecrets } from "../src/db/schema/integration-platform.js";

const BB_PLATFORM_SECRET = "test-bb-platform-secret-for-reconcile";

const TEST_CREDENTIALS_KEY = Buffer.alloc(32, 9).toString("base64");
const BB_API_BASE = "http://billing-baba.test/api/v1";

async function waitForReconcile(
  app: FastifyInstance,
  token: string,
  timeoutMs = 45_000,
) {
  const deadline = Date.now() + timeoutMs;
  while (Date.now() < deadline) {
    const res = await app.inject({
      method: "GET",
      url: "/v1/vendors/me/integrations/billing-baba/reconciliation",
      headers: { authorization: `Bearer ${token}` },
    });
    const body = res.json() as { reconciliation_status?: string };
    if (
      body.reconciliation_status === "COMPLETED" ||
      body.reconciliation_status === "FAILED"
    ) {
      return body;
    }
    await new Promise((r) => setTimeout(r, 100));
  }
  throw new Error("reconcile wait timeout");
}

describe(
  "billing baba integration phase B reconcile",
  () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const originalFetch = globalThis.fetch;
  const uniqueSuffix = Date.now().toString().slice(-4);
  let vendorCounter = 0;

  function nextVendorPhone() {
    vendorCounter += 1;
    return `9${String(Date.now() + vendorCounter).slice(-9)}`;
  }

  function installMockFetch() {
    globalThis.fetch = installBillingBabaFetchMock(
      BB_API_BASE,
    ) as unknown as typeof fetch;
  }

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";
    process.env.BILLING_BABA_API = BB_API_BASE;
    process.env.BILLING_BABA_API_BASE_URL = BB_API_BASE;
    process.env.BILLING_BABA_OUTBOUND_PLATFORM_SECRET = BB_PLATFORM_SECRET;
    process.env.INTEGRATION_SECRET_ENCRYPTION_KEY = TEST_CREDENTIALS_KEY;
    process.env.BILLING_BABA_INTEGRATION_PLATFORM_SECRET = BB_PLATFORM_SECRET;
    process.env.BILLING_BABA_FETCH_MOCK = "1";
    process.env.INTEGRATION_CREDENTIALS_KEY = TEST_CREDENTIALS_KEY;
    installMockFetch();

    if (hasDatabase && process.env.DATABASE_URL) {
      const client = postgres(process.env.DATABASE_URL, { max: 1 });
      await ensureIntegrationMigrations(client);
      await client.end();
    }

    app = buildApp();
    await app.ready();
    if (hasDatabase && app.config.integration && app.config.databaseUrl) {
      const db = getDb(app.config.databaseUrl);
      if (db) {
        await db.delete(integrationPlatformSecrets);
      }
      const platform = new PlatformSecretService(
        app.config.integration,
        app.config.databaseUrl,
      );
      await platform.seedOutboundToBillingBabaPlatformSecret(
        BB_PLATFORM_SECRET,
      );
    }
  }, { timeout: 120_000 });

  afterAll(async () => {
    globalThis.fetch = originalFetch;
    if (app) {
      await app.close();
    }
  });

  async function loginVendor(phone: string) {
    const verifyResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone, otp: "123456" },
    });
    expect(verifyResponse.statusCode).toBe(200);
    return (verifyResponse.json() as { accessToken: string }).accessToken;
  }

  async function ensureVendor(token: string) {
    const createVendorResponse = await app.inject({
      method: "POST",
      url: "/v1/vendors",
      headers: { authorization: `Bearer ${token}` },
      payload: {
        name: `BB Reconcile Shop ${uniqueSuffix}-${vendorCounter}`,
        latitude: 23.2599,
        longitude: 77.4126,
        locality: "Reconcile Colony",
        vendorKind: "SHOP",
        supportsDelivery: true,
        deliveryFee: 20,
        upiId: "shop@upi",
      },
    });
    expect(createVendorResponse.statusCode).toBe(200);
    return (createVendorResponse.json() as { id: string }).id;
  }

  async function completeLink(token: string) {
    const challengeId = randomUUID();
    const idempotencyKey = randomUUID();
    seedBillingBabaChallenge(challengeId, "123456");
    return app.inject({
      method: "POST",
      url: "/v1/vendors/me/integrations/billing-baba/link/complete",
      headers: {
        authorization: `Bearer ${token}`,
        "idempotency-key": idempotencyKey,
      },
      payload: {
        schema_version: 1,
        link_challenge_id: challengeId,
        challenge_code: "123456",
        idempotency_key: idempotencyKey,
      },
    });
  }

  async function seedCatalogPair(
    client: postgres.Sql,
    vendorId: string,
    barcode: string,
    bbItemId: string,
  ) {
    const masterId = randomUUID();
    const productId = randomUUID();
    await client`
      INSERT INTO master_products (id, name, barcode, sku, kind, is_active)
      VALUES (${masterId}, ${`Master ${barcode}`}, ${barcode}, ${`SKU-${barcode}`}, 'product', true)
    `;
    await client`
      INSERT INTO products (
        id, vendor_id, name, price, mrp, master_product_id, is_active, is_available
      ) VALUES (
        ${productId}, ${vendorId}, ${`Product ${barcode}`}, 10.00, 12.00, ${masterId}, true, true
      )
    `;
    seedBillingBabaCatalogItems([
      {
        id: bbItemId,
        name: `BB ${barcode}`,
        barcode,
        sku: `SKU-${barcode}`,
        sale_price: "10.0000",
        base_unit: "piece",
        updated_at: new Date().toISOString(),
        status: "active",
      },
    ]);
    return { productId, masterId };
  }

  it(
    "barcode match creates ACTIVE mapping after link",
    async () => {
      if (!hasDatabase) return;

      resetBillingBabaMock();
      setBillingBabaCatalogFailMode("none");
      installMockFetch();

      const token = await loginVendor(nextVendorPhone());
      const vendorId = await ensureVendor(token);
      const barcode = `890${uniqueSuffix}${String(vendorCounter).padStart(2, "0")}`;
      const bbItemId = randomUUID();

      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      await seedCatalogPair(client, vendorId, barcode, bbItemId);
      await client.end();

      const linkRes = await completeLink(token);
      expect(linkRes.statusCode).toBe(200);

      const status = await waitForReconcile(app, token);
      expect(status.reconciliation_status).toBe("COMPLETED");

      const mappings = await app.inject({
        method: "GET",
        url: "/v1/vendors/me/integrations/billing-baba/entity-mappings",
        headers: { authorization: `Bearer ${token}` },
      });
      const data = (mappings.json() as { data: Array<Record<string, unknown>> })
        .data;
      const active = data.find((row) => row.mapping_status === "ACTIVE");
      expect(active?.match_method).toBe("BARCODE_EXACT");
      expect(active?.billing_baba_item_id).toBe(bbItemId);
    },
    { timeout: 60_000 },
  );

  it(
    "manual map rejects duplicate BB item binding",
    async () => {
      if (!hasDatabase) return;

      resetBillingBabaMock();
      setBillingBabaCatalogFailMode("none");
      installMockFetch();

      const token = await loginVendor(nextVendorPhone());
      const vendorId = await ensureVendor(token);
      const sharedBb = randomUUID();
      const barcodeA = `891${uniqueSuffix}${String(vendorCounter).padStart(2, "0")}`;
      const barcodeB = `892${uniqueSuffix}${String(vendorCounter).padStart(2, "0")}`;

      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      await seedCatalogPair(client, vendorId, barcodeA, sharedBb);
      const masterId = randomUUID();
      const productId = randomUUID();
      await client`
        INSERT INTO master_products (id, name, barcode, sku, kind, is_active)
        VALUES (${masterId}, 'Master B', ${barcodeB}, ${`SKU-${barcodeB}`}, 'product', true)
      `;
      await client`
        INSERT INTO products (
          id, vendor_id, name, price, mrp, master_product_id, is_active, is_available
        ) VALUES (
          ${productId}, ${vendorId}, 'Product B', 10.00, 12.00, ${masterId}, true, true
        )
      `;
      await client.end();

      await completeLink(token);
      await waitForReconcile(app, token);

      const mappingsRes = await app.inject({
        method: "GET",
        url: "/v1/vendors/me/integrations/billing-baba/entity-mappings?mapping_status=UNMAPPED",
        headers: { authorization: `Bearer ${token}` },
      });
      const unmapped = (mappingsRes.json() as {
        data: Array<{ entity_mapping_id: string }>;
      }).data[0];
      expect(unmapped).toBeDefined();

      const patchRes = await app.inject({
        method: "PATCH",
        url: `/v1/vendors/me/integrations/billing-baba/entity-mappings/${unmapped!.entity_mapping_id}`,
        headers: {
          authorization: `Bearer ${token}`,
          "idempotency-key": randomUUID(),
        },
        payload: {
          schema_version: 1,
          mapping_status: "ACTIVE",
          billing_baba_item_id: sharedBb,
          nazdikwala_product_id: productId,
          idempotency_key: randomUUID(),
        },
      });
      expect(patchRes.statusCode).toBe(409);
      expect((patchRes.json() as { code?: string }).code).toBe(
        "MAPPING_ALREADY_EXISTS",
      );
    },
    { timeout: 60_000 },
  );

  it(
    "BB catalog failure marks reconcile failed",
    async () => {
      if (!hasDatabase) return;

      resetBillingBabaMock();
      setBillingBabaCatalogFailMode("503");
      installMockFetch();

      const token = await loginVendor(nextVendorPhone());
      await ensureVendor(token);

      const linkRes = await completeLink(token);
      expect(linkRes.statusCode).toBe(200);

      const status = await waitForReconcile(app, token, 60_000);
      expect(status.reconciliation_status).toBe("FAILED");

      const health = await app.inject({
        method: "GET",
        url: "/v1/vendors/me/integrations/billing-baba/status",
        headers: { authorization: `Bearer ${token}` },
      });
      expect((health.json() as { link_health?: string }).link_health).not.toBe(
        "ok",
      );
    },
    { timeout: 90_000 },
  );

  it(
    "vendor B cannot patch vendor A mapping",
    async () => {
      if (!hasDatabase) return;

      resetBillingBabaMock();
      setBillingBabaCatalogFailMode("none");
      installMockFetch();

      const tokenA = await loginVendor(nextVendorPhone());
      const vendorA = await ensureVendor(tokenA);
      const barcode = `893${uniqueSuffix}${String(vendorCounter).padStart(2, "0")}`;
      const bbItemId = randomUUID();
      const client = postgres(process.env.DATABASE_URL!, { max: 1 });
      await seedCatalogPair(client, vendorA, barcode, bbItemId);
      await client.end();

      await completeLink(tokenA);
      await waitForReconcile(app, tokenA);

      const mappingsA = await app.inject({
        method: "GET",
        url: "/v1/vendors/me/integrations/billing-baba/entity-mappings",
        headers: { authorization: `Bearer ${tokenA}` },
      });
      const mappingId = (
        mappingsA.json() as { data: Array<{ entity_mapping_id: string }> }
      ).data[0]!.entity_mapping_id;

      const tokenB = await loginVendor(nextVendorPhone());
      await ensureVendor(tokenB);

      const patchRes = await app.inject({
        method: "PATCH",
        url: `/v1/vendors/me/integrations/billing-baba/entity-mappings/${mappingId}`,
        headers: {
          authorization: `Bearer ${tokenB}`,
          "idempotency-key": randomUUID(),
        },
        payload: {
          schema_version: 1,
          mapping_status: "DISABLED",
          idempotency_key: randomUUID(),
        },
      });
      expect(patchRes.statusCode).toBe(404);
    },
    { timeout: 60_000 },
  );
  },
);
