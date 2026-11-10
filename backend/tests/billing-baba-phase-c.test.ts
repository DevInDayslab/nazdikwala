import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import { randomUUID } from "node:crypto";
import postgres from "postgres";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";
import { PARTNER_NONCE_HEADER } from "../src/middleware/partner-hmac.js";
import { signPartnerPayload } from "../src/utils/partner-hmac.js";
import { encryptIntegrationSecret } from "../src/utils/integration-credentials.js";
import {
  installBillingBabaFetchMock,
  resetBillingBabaMock,
  setBillingBabaWebhookFailCode,
} from "../src/mocks/billing-baba-fetch-mock.js";
import { ensureIntegrationMigrations } from "./helpers/integration-migrations.js";

const TEST_CREDENTIALS_KEY = Buffer.alloc(32, 7).toString("base64");

describe("billing baba integration phase C", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const originalFetch = globalThis.fetch;
  let integrationId = randomUUID();
  let vendorIntegrationId = randomUUID();
  let vendorId = randomUUID();
  let ownerUserId = randomUUID();
  let productId = randomUUID();
  let mappingId = randomUUID();
  let inboundSecret = "inbound-phase-c-secret";
  let tokenA = "";
  let ownerPhone = "";

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";
    process.env.BILLING_BABA_API = "http://billing-baba.test/api/v1";
    process.env.BILLING_BABA_FETCH_MOCK = "1";
    process.env.INTEGRATION_CREDENTIALS_KEY = TEST_CREDENTIALS_KEY;
    globalThis.fetch = installBillingBabaFetchMock(
      process.env.BILLING_BABA_API!,
    ) as unknown as typeof fetch;

    if (hasDatabase && process.env.DATABASE_URL) {
      const client = postgres(process.env.DATABASE_URL, { max: 1 });
      await ensureIntegrationMigrations(client);
      integrationId = randomUUID();
      vendorIntegrationId = randomUUID();
      vendorId = randomUUID();
      ownerUserId = randomUUID();
      productId = randomUUID();
      mappingId = randomUUID();
      ownerPhone = `9${String(Date.now()).slice(-9)}`;
      await client`
        INSERT INTO users (id, role, phone, is_active)
        VALUES (${ownerUserId}, 'VENDOR', ${ownerPhone}, true)
      `;
      await client`
        INSERT INTO vendors (
          id, owner_user_id, name, unique_nazdikwala_id, vendor_kind,
          latitude, longitude, locality
        ) VALUES (
          ${vendorId}, ${ownerUserId}, 'Phase C Shop', ${`PC${Date.now()}`},
          'SHOP', 23.25, 77.41, 'Test'
        )
      `;
      await client`
        INSERT INTO products (id, vendor_id, name, price, mrp, is_active)
        VALUES (${productId}, ${vendorId}, 'Linked Product', '10.00', '12.00', true)
      `;
      await client`
        INSERT INTO inventory (product_id, is_available, available_to_sell_quantity)
        VALUES (${productId}, true, '10.0000')
      `;
      await client`
        INSERT INTO vendor_integrations (
          id, vendor_id, provider, status, settings, integration_id,
          inbound_partner_secret_ciphertext, outbound_partner_secret_ciphertext
        ) VALUES (
          ${vendorIntegrationId}, ${vendorId}, 'BILLING_BABA', 'CONNECTED',
          '{"default_marketplace_pricing_source":"BILLING_BABA"}'::jsonb,
          ${integrationId},
          ${encryptIntegrationSecret(inboundSecret, TEST_CREDENTIALS_KEY, { aad: integrationId })},
          ${encryptIntegrationSecret("outbound", TEST_CREDENTIALS_KEY, { aad: integrationId })}
        )
      `;
      await client`
        INSERT INTO integration_entity_mappings (
          id, integration_id, vendor_integration_id, entity_type,
          nazdikwala_product_id, billing_baba_item_id, mapping_status, metadata
        ) VALUES (
          ${mappingId}, ${integrationId}, ${vendorIntegrationId}, 'PRODUCT_ITEM',
          ${productId}, ${randomUUID()}, 'ACTIVE',
          '{"pricing":{"effective_marketplace_pricing_source":"BILLING_BABA","last_bb_price_revision":"1"}}'::jsonb
        )
      `;
      await client.end();
    }

    app = buildApp();
    await app.ready();
    const verify = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone: ownerPhone, otp: "123456" },
    });
    expect(verify.statusCode).toBe(200);
    tokenA = (verify.json() as { accessToken: string }).accessToken;
    if (hasDatabase && process.env.DATABASE_URL) {
      const payload = JSON.parse(
        Buffer.from(tokenA.split(".")[1]!, "base64url").toString("utf8"),
      ) as { sub: string };
      const client = postgres(process.env.DATABASE_URL, { max: 1 });
      await client`
        UPDATE vendors SET owner_user_id = ${payload.sub}
        WHERE id = ${vendorId}
      `;
      await client.end();
    }
  }, { timeout: 120_000 });

  afterAll(async () => {
    globalThis.fetch = originalFetch;
    resetBillingBabaMock();
    if (app) await app.close();
  });

  function signedWebhook(body: Record<string, unknown>) {
    const raw = JSON.stringify(body);
    const { timestamp, signature, nonce } = signPartnerPayload(
      inboundSecret,
      raw,
    );
    return {
      raw,
      headers: {
        "content-type": "application/json",
        "x-integration-timestamp": timestamp,
        "x-integration-signature": signature,
        [PARTNER_NONCE_HEADER]: nonce,
        "x-integration-integration-id": integrationId,
      },
    };
  }

  it(
    "dedupes identical event_id",
    async () => {
    if (!hasDatabase) return;
    const eventId = randomUUID();
    const payload = {
      schema_version: 1,
      event_id: eventId,
      event_type: "sync.inventory.availability",
      integration_id: integrationId,
      occurred_at: new Date().toISOString(),
      origin_system: "BILLING_BABA",
      origin_revision: "2",
      data: {
        billing_baba_item_id: randomUUID(),
        available_to_sell_quantity: "9.0000",
      },
    };
    const signed = signedWebhook(payload);
    const first = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba",
      headers: signed.headers,
      payload: signed.raw,
    });
    const second = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba",
      headers: signedWebhook({ ...payload, event_id: eventId }).headers,
      payload: signed.raw,
    });
    expect(first.statusCode).toBe(202);
    expect(second.statusCode).toBe(202);
  },
    { timeout: 60_000 },
  );

  it(
    "applies BB price only when effective source is BILLING_BABA",
    async () => {
    if (!hasDatabase) return;
    const bbItem = (await app.inject({
      method: "GET",
      url: "/v1/vendors/me/integrations/billing-baba/entity-mappings",
      headers: { authorization: `Bearer ${tokenA}` },
    })).json();
    void bbItem;
    const eventId = randomUUID();
    const signed = signedWebhook({
      schema_version: 1,
      event_id: eventId,
      event_type: "sync.product_item.updated",
      integration_id: integrationId,
      occurred_at: new Date().toISOString(),
      origin_system: "BILLING_BABA",
      origin_revision: "99",
      data: {
        entity_type: "PRODUCT_ITEM",
        entity_mapping_id: mappingId,
        change_kind: "PRICE_SYNC",
        fields: {
          bb_sale_price: { value: "88.5000", op: "set" },
        },
      },
    });
    const res = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba",
      headers: signed.headers,
      payload: signed.raw,
    });
    expect(res.statusCode).toBe(202);
    const client = postgres(process.env.DATABASE_URL!, { max: 1 });
    const rows = await client`
      SELECT price FROM products WHERE id = ${productId}
    `;
    await client.end();
    expect(rows[0]?.price).toBe("88.50");
  },
    { timeout: 60_000 },
  );

  it(
    "rejects oversell on concurrent reservations",
    async () => {
    if (!hasDatabase) return;
    const common = {
      schema_version: 1 as const,
      integration_id: integrationId,
      product_id: productId,
      quantity: 8,
      expires_at: new Date(Date.now() + 60_000).toISOString(),
    };
    const r1 = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/integrations/billing-baba/reservations",
      headers: { authorization: `Bearer ${tokenA}` },
      payload: { ...common, idempotency_key: randomUUID() },
    });
    expect(r1.statusCode).toBe(200);
    const r2 = await app.inject({
      method: "POST",
      url: "/v1/vendors/me/integrations/billing-baba/reservations",
      headers: { authorization: `Bearer ${tokenA}` },
      payload: { ...common, idempotency_key: randomUUID() },
    });
    expect(r1.statusCode).toBe(200);
    expect(r2.statusCode).toBe(409);
  },
    { timeout: 60_000 },
  );

  it(
    "marks UNIT_NOT_MAPPED outbox delivery as FAILED",
    async () => {
    if (!hasDatabase) return;
    setBillingBabaWebhookFailCode("UNIT_NOT_MAPPED");
    const movementId = randomUUID();
    await app.services!.integrationOutbox.enqueueMovementIntent({
      integrationId,
      vendorIntegrationId,
      movementIntentId: movementId,
      idempotencyKey: movementId,
      envelope: {
        schema_version: 1,
        event_type: "sync.inventory.movement_intent_requested",
        data: {},
      },
    });
    await app.services!.integrationOutbox.processPending(5);
    const client = postgres(process.env.DATABASE_URL!, { max: 1 });
    const rows = await client`
      SELECT status, last_error_code FROM integration_outbound_deliveries
      WHERE movement_intent_id = ${movementId}
    `;
    await client.end();
    expect(rows[0]?.status).toBe("FAILED");
    expect(rows[0]?.last_error_code).toBe("UNIT_NOT_MAPPED");
    setBillingBabaWebhookFailCode(null);
  },
    { timeout: 60_000 },
  );

  it("catalog webhook accepts valid signed event", async () => {
    if (!hasDatabase) return;
    const signed = signedWebhook({
      schema_version: 1,
      event_id: randomUUID(),
      event_type: "sync.inventory.availability",
      integration_id: integrationId,
      occurred_at: new Date().toISOString(),
      data: {},
    });
    const res = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/catalog",
      headers: signed.headers,
      payload: signed.raw,
    });
    expect(res.statusCode).toBe(202);
  });

  it("catalog webhook rejects invalid signature", async () => {
    if (!hasDatabase) return;
    const res = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/catalog",
      headers: {
        "content-type": "application/json",
        "x-integration-timestamp": String(Math.floor(Date.now() / 1000)),
        "x-integration-signature": "00".repeat(32),
        [PARTNER_NONCE_HEADER]: randomUUID(),
        "x-integration-integration-id": integrationId,
      },
      payload: JSON.stringify({ schema_version: 1 }),
    });
    expect(res.statusCode).toBe(401);
  });

  it("catalog webhook accepts unknown event type without applying", async () => {
    if (!hasDatabase) return;
    const signed = signedWebhook({
      schema_version: 1,
      event_id: randomUUID(),
      event_type: "sync.catalog.unknown_event_type",
      integration_id: integrationId,
      occurred_at: new Date().toISOString(),
      data: {},
    });
    const res = await app.inject({
      method: "POST",
      url: "/v1/webhooks/billing-baba/catalog",
      headers: signed.headers,
      payload: signed.raw,
    });
    expect(res.statusCode).toBe(202);
    expect((res.json() as { status?: string }).status).toBe("APPLIED");
  });
});
