import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import { randomUUID } from "node:crypto";
import postgres from "postgres";
import type { FastifyInstance } from "fastify";

import { buildApp } from "../src/app.js";
import { PARTNER_NONCE_HEADER } from "../src/middleware/partner-hmac.js";
import { signPartnerPayload } from "../src/utils/partner-hmac.js";
import {
  installBillingBabaFetchMock,
  resetBillingBabaMock,
  seedBillingBabaChallenge,
  setBillingBabaPartnerPingHttpStatus,
} from "../src/mocks/billing-baba-fetch-mock.js";
import { ensureIntegrationMigrations } from "./helpers/integration-migrations.js";

const TEST_CREDENTIALS_KEY = Buffer.alloc(32, 11).toString("base64");
const BB_API_BASE = "http://billing-baba.test/api/v1";
const BB_PLATFORM_SECRET = "test-bb-platform-secret-rotate-ping";

describe(
  "billing baba vendor rotate and partner ping",
  () => {
    let app: FastifyInstance;
    const hasDatabase = Boolean(process.env.DATABASE_URL);
    const originalFetch = globalThis.fetch;
    let vendorCounter = 0;

    function nextVendorPhone() {
      vendorCounter += 1;
      return `9${String(Date.now() * 1000 + vendorCounter).slice(-9)}`;
    }

    function installMockFetch() {
      globalThis.fetch = installBillingBabaFetchMock(
        BB_API_BASE,
      ) as unknown as typeof fetch;
    }

    beforeAll(
      async () => {
        process.env.NODE_ENV = "test";
        process.env.API_ENV = "local";
        process.env.JWT_SECRET = "test-secret";
        process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
        process.env.MSG91_AUTH_KEY = "test-msg91-key";
        process.env.BILLING_BABA_API = BB_API_BASE;
        process.env.BILLING_BABA_API_BASE_URL = BB_API_BASE;
        process.env.BILLING_BABA_FETCH_MOCK = "1";
        process.env.INTEGRATION_CREDENTIALS_KEY = TEST_CREDENTIALS_KEY;
        process.env.INTEGRATION_SECRET_ENCRYPTION_KEY = TEST_CREDENTIALS_KEY;
        process.env.INTEGRATION_PLATFORM_SECRET = BB_PLATFORM_SECRET;
        delete process.env.BILLING_BABA_VENDOR_ROTATE_ENABLED;
        installMockFetch();

        if (hasDatabase && process.env.DATABASE_URL) {
          const client = postgres(process.env.DATABASE_URL, { max: 1 });
          await ensureIntegrationMigrations(client);
          await client.end();
        }

        app = buildApp();
        await app.ready();
      },
      { timeout: 120_000 },
    );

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
      await app.inject({
        method: "POST",
        url: "/v1/vendors",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          name: `BB Rotate Shop ${randomUUID().slice(0, 8)}`,
          latitude: 23.2599,
          longitude: 77.4126,
          locality: "Integration Colony",
          vendorKind: "SHOP",
          supportsDelivery: true,
          deliveryFee: 20,
          upiId: "shop@upi",
        },
      });
    }

    async function completeLink(token: string) {
      resetBillingBabaMock();
      installMockFetch();
      const challengeId = randomUUID();
      seedBillingBabaChallenge(challengeId, "654321");
      const idempotencyKey = randomUUID();
      const response = await app.inject({
        method: "POST",
        url: "/v1/vendors/me/integrations/billing-baba/link/complete",
        headers: {
          authorization: `Bearer ${token}`,
          "idempotency-key": idempotencyKey,
        },
        payload: {
          schema_version: 1,
          link_challenge_id: challengeId,
          challenge_code: "654321",
          idempotency_key: idempotencyKey,
        },
      });
      expect(response.statusCode).toBe(200);
      return response.json() as { integration_id: string };
    }

    async function partnerCheck(
      integrationId: string,
      secret: string,
      path: string,
    ) {
      const payload = JSON.stringify({ schema_version: 1 });
      const { timestamp, signature, nonce } = signPartnerPayload(secret, payload);
      return app.inject({
        method: "POST",
        url: path,
        headers: {
          "content-type": "application/json",
          "x-integration-timestamp": timestamp,
          "x-integration-signature": signature,
          [PARTNER_NONCE_HEADER]: nonce,
          "x-integration-integration-id": integrationId,
        },
        payload,
      });
    }

    it(
      "vendor partner ping succeeds against mocked Billing Baba",
      async () => {
        if (!hasDatabase) return;

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);
        await completeLink(token);

        const ping = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/partner/ping",
          headers: { authorization: `Bearer ${token}` },
          payload: { schema_version: 1 },
        });
        expect(ping.statusCode).toBe(200);
        expect((ping.json() as { ok: boolean }).ok).toBe(true);
      },
      { timeout: 60_000 },
    );

    it(
      "maps mocked Billing Baba partner ping failures to vendor error codes",
      async () => {
        if (!hasDatabase) return;

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);
        await completeLink(token);

        setBillingBabaPartnerPingHttpStatus(401);
        const rejected = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/partner/ping",
          headers: { authorization: `Bearer ${token}` },
          payload: { schema_version: 1 },
        });
        expect(rejected.statusCode).toBe(401);
        expect((rejected.json() as { code: string }).code).toBe(
          "BILLING_BABA_PEER_CREDENTIALS_REJECTED",
        );

        setBillingBabaPartnerPingHttpStatus(404);
        const notReady = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/partner/ping",
          headers: { authorization: `Bearer ${token}` },
          payload: { schema_version: 1 },
        });
        expect(notReady.statusCode).toBe(503);
        expect((notReady.json() as { code: string }).code).toBe(
          "BILLING_BABA_PEER_NOT_READY",
        );

        setBillingBabaPartnerPingHttpStatus(503);
        const unreachable = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/partner/ping",
          headers: { authorization: `Bearer ${token}` },
          payload: { schema_version: 1 },
        });
        expect(unreachable.statusCode).toBe(503);
        expect((unreachable.json() as { code: string }).code).toBe(
          "BILLING_BABA_PEER_UNREACHABLE",
        );

        setBillingBabaPartnerPingHttpStatus(200);
      },
      { timeout: 60_000 },
    );

    it(
      "credentials rotate returns partner_secret once and replays without it",
      async () => {
        if (!hasDatabase) return;

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);
        await completeLink(token);

        const idempotencyKey = randomUUID();
        const first = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/credentials/rotate",
          headers: {
            authorization: `Bearer ${token}`,
            "idempotency-key": idempotencyKey,
          },
          payload: {
            schema_version: 1,
            idempotency_key: idempotencyKey,
          },
        });
        expect(first.statusCode).toBe(200);
        const firstBody = first.json() as {
          partner_secret?: string;
          grace_expires_at?: string;
        };
        expect(firstBody.partner_secret).toBeString();
        expect(firstBody.grace_expires_at).toBeString();

        const replay = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/credentials/rotate",
          headers: {
            authorization: `Bearer ${token}`,
            "idempotency-key": idempotencyKey,
          },
          payload: {
            schema_version: 1,
            idempotency_key: idempotencyKey,
          },
        });
        expect(replay.statusCode).toBe(200);
        const replayBody = replay.json() as { partner_secret?: string };
        expect(replayBody.partner_secret).toBeUndefined();
      },
      { timeout: 60_000 },
    );

    it(
      "accepts old and new partner secrets during grace on inbound routes",
      async () => {
        if (!hasDatabase) return;

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);
        const linked = await completeLink(token);
        const integrationId = linked.integration_id;

        const row = await app.repos!.integration.findByIntegrationId(integrationId);
        expect(row).not.toBeNull();
        const oldInbound = await app.services!.billingBaba.decryptInboundPartnerSecret(
          row!,
        );
        const oldShared = await app.services!.billingBaba.decryptPartnerSecret(row!);
        expect(oldInbound).toBeString();
        expect(oldShared).toBeString();

        const rotateKey = randomUUID();
        const rotated = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/credentials/rotate",
          headers: {
            authorization: `Bearer ${token}`,
            "idempotency-key": rotateKey,
          },
          payload: {
            schema_version: 1,
            idempotency_key: rotateKey,
          },
        });
        expect(rotated.statusCode).toBe(200);
        const newSecret = (rotated.json() as { partner_secret: string }).partner_secret;
        expect(newSecret).toBeString();

        const webhookOld = await partnerCheck(
          integrationId,
          oldInbound!,
          "/v1/webhooks/billing-baba/_self-check",
        );
        expect(webhookOld.statusCode).toBe(200);

        const webhookNew = await partnerCheck(
          integrationId,
          newSecret,
          "/v1/webhooks/billing-baba/_self-check",
        );
        expect(webhookNew.statusCode).toBe(200);

        const integrationPingOld = await partnerCheck(
          integrationId,
          oldShared!,
          "/v1/integrations/billing-baba/partner/ping",
        );
        expect(integrationPingOld.statusCode).toBe(200);

        const integrationPingNew = await partnerCheck(
          integrationId,
          newSecret,
          "/v1/integrations/billing-baba/partner/ping",
        );
        expect(integrationPingNew.statusCode).toBe(200);
      },
      { timeout: 60_000 },
    );
  },
);

describe("billing baba vendor rotate feature flag", () => {
  it("defaults rotate off in production api env", async () => {
    const { resolveBillingBabaVendorRotateEnabled } = await import(
      "../src/config/billing-baba-vendor-rotate.js"
    );
    expect(resolveBillingBabaVendorRotateEnabled("production")).toBe(false);
    expect(resolveBillingBabaVendorRotateEnabled("local")).toBe(true);
  });
});