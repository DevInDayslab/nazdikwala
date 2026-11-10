import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import { randomUUID } from "node:crypto";
import postgres from "postgres";

import { buildApp } from "../src/app.js";
import { getConfig } from "../src/config/index.js";
import { IntegrationError } from "../src/utils/errors.js";
import type { FastifyInstance } from "fastify";
import { PARTNER_NONCE_HEADER } from "../src/middleware/partner-hmac.js";
import { signPartnerPayload } from "../src/utils/partner-hmac.js";
import {
  getRecordedPlatformPosts,
  installBillingBabaFetchMock,
  resetBillingBabaMock,
  seedBillingBabaChallenge,
} from "./helpers/billing-baba-mock.js";
import { ensureIntegrationMigrations } from "./helpers/integration-migrations.js";
import { PlatformSecretService } from "../src/integrations/platform-secret.service.js";
import { getDb } from "../src/db/index.js";
import { integrationPlatformSecrets } from "../src/db/schema/integration-platform.js";

const TEST_CREDENTIALS_KEY = Buffer.alloc(32, 9).toString("base64");
const BB_API_BASE = "http://billing-baba.test/api/v1";
const BB_PLATFORM_SECRET = "test-bb-platform-secret-for-phase-a";

describe(
  "billing baba integration phase A",
  () => {
    let app: FastifyInstance;
    const hasDatabase = Boolean(process.env.DATABASE_URL);
    const originalFetch = globalThis.fetch;
    const uniqueSuffix = Date.now().toString().slice(-4);
    let vendorCounter = 0;

    function nextVendorPhone() {
      vendorCounter += 1;
      const suffix = String(Date.now() * 1000 + vendorCounter).slice(-9);
      return `9${suffix}`;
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
        delete process.env.BILLING_BABA_OUTBOUND_PLATFORM_SECRET;
        delete process.env.BILLING_BABA_INTEGRATION_PLATFORM_SECRET;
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
        }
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
      const createVendorResponse = await app.inject({
        method: "POST",
        url: "/v1/vendors",
        headers: { authorization: `Bearer ${token}` },
        payload: {
          name: `BB Link Shop ${uniqueSuffix}-${randomUUID().slice(0, 8)}`,
          latitude: 23.2599,
          longitude: 77.4126,
          locality: "Integration Colony",
          vendorKind: "SHOP",
          supportsDelivery: true,
          deliveryFee: 20,
          upiId: "shop@upi",
        },
      });
      expect(createVendorResponse.statusCode).toBe(200);
    }

    async function completeLinkFor(
      token: string,
      challengeId: string,
      code: string,
      idempotencyKey = randomUUID(),
    ) {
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
          challenge_code: code,
          idempotency_key: idempotencyKey,
        },
      });
    }

    it(
      "completes link with authorize + complete",
      async () => {
        if (!hasDatabase) return;

        resetBillingBabaMock();
        installMockFetch();

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);

        const challengeId = randomUUID();
        seedBillingBabaChallenge(challengeId, "123456");

        const completeResponse = await completeLinkFor(
          token,
          challengeId,
          "123456",
        );

        expect(completeResponse.statusCode).toBe(200);
        const body = completeResponse.json() as {
          status: string;
          integration_id: string;
          partner_credentials_issued: boolean;
        };
        expect(body.status).toBe("CONNECTED");
        expect(body.integration_id).toBeString();
        expect(body.partner_credentials_issued).toBe(true);
      },
      { timeout: 30_000 },
    );

    it(
      "rejects invalid challenge",
      async () => {
        if (!hasDatabase) return;

        resetBillingBabaMock();
        installMockFetch();

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);

        const challengeId = randomUUID();
        seedBillingBabaChallenge(challengeId, "123456");

        const response = await completeLinkFor(token, challengeId, "000000");

        expect(response.statusCode).toBe(401);
        expect((response.json() as { code: string }).code).toBe(
          "LINK_CHALLENGE_INVALID",
        );
      },
      { timeout: 60_000 },
    );

    it(
      "replays idempotent link completion",
      async () => {
        if (!hasDatabase) return;

        resetBillingBabaMock();
        installMockFetch();

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);

        const challengeId = randomUUID();
        const idempotencyKey = randomUUID();
        seedBillingBabaChallenge(challengeId, "654321");

        const first = await completeLinkFor(
          token,
          challengeId,
          "654321",
          idempotencyKey,
        );
        expect(first.statusCode).toBe(200);

        const second = await completeLinkFor(
          token,
          challengeId,
          "654321",
          idempotencyKey,
        );
        expect(second.statusCode).toBe(200);
        expect(second.json()).toEqual(first.json());
      },
      { timeout: 60_000 },
    );

    it(
      "rejects second link when already connected",
      async () => {
        if (!hasDatabase) return;

        resetBillingBabaMock();
        installMockFetch();

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);

        const challengeId = randomUUID();
        seedBillingBabaChallenge(challengeId, "111111");

        const first = await completeLinkFor(token, challengeId, "111111");
        expect(first.statusCode).toBe(200);

        const again = await completeLinkFor(
          token,
          randomUUID(),
          "222222",
        );
        expect(again.statusCode).toBe(409);
        expect((again.json() as { code: string }).code).toBe(
          "INTEGRATION_ALREADY_LINKED",
        );
      },
      { timeout: 60_000 },
    );

    it(
      "reconnect preserves integration_id after error",
      async () => {
        if (!hasDatabase) return;

        resetBillingBabaMock();
        installMockFetch();

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);

        const failChallenge = randomUUID();
        seedBillingBabaChallenge(failChallenge, "333333");

        const failed = await completeLinkFor(token, failChallenge, "000000");
        expect(failed.statusCode).toBe(401);

        const okChallenge = randomUUID();
        seedBillingBabaChallenge(okChallenge, "444444");
        const ok = await completeLinkFor(token, okChallenge, "444444");
        expect(ok.statusCode).toBe(200);
        expect((ok.json() as { integration_id: string }).integration_id).toBeString();
      },
      { timeout: 60_000 },
    );

    it(
      "partner hmac self-check accepts valid signed payload",
      async () => {
        if (!hasDatabase) return;

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);
        resetBillingBabaMock();
        installMockFetch();

        const challengeId = randomUUID();
        seedBillingBabaChallenge(challengeId, "999999");
        const idempotencyKey = randomUUID();
        const linked = await completeLinkFor(
          token,
          challengeId,
          "999999",
          idempotencyKey,
        );
        expect(linked.statusCode).toBe(200);

        const integrationId = (linked.json() as { integration_id: string })
          .integration_id;
        const row =
          await app.repos!.integration.findByIntegrationId(integrationId);
        expect(row?.inboundPartnerSecretCiphertext).toBeString();

        const secret = await app.services!.billingBaba.decryptInboundPartnerSecret(
          row!,
        );
        expect(secret).toBeString();

        const payload = JSON.stringify({ ping: true });
        const { timestamp, signature, nonce } = signPartnerPayload(
          secret!,
          payload,
        );

        const response = await app.inject({
          method: "POST",
          url: "/v1/webhooks/billing-baba/_self-check",
          headers: {
            "content-type": "application/json",
            "x-integration-timestamp": timestamp,
            "x-integration-signature": signature,
            [PARTNER_NONCE_HEADER]: nonce,
            "x-integration-integration-id": integrationId,
          },
          payload: payload,
        });

        expect(response.statusCode).toBe(200);
        expect((response.json() as { accepted: boolean }).accepted).toBe(true);
      },
      { timeout: 60_000 },
    );

    it(
      "rejects replayed partner nonce",
      async () => {
        if (!hasDatabase) return;

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);
        resetBillingBabaMock();
        installMockFetch();

        const challengeId = randomUUID();
        seedBillingBabaChallenge(challengeId, "888888");
        const linked = await completeLinkFor(token, challengeId, "888888");
        expect(linked.statusCode).toBe(200);

        const integrationId = (linked.json() as { integration_id: string })
          .integration_id;
        const row =
          await app.repos!.integration.findByIntegrationId(integrationId);
        const secret = await app.services!.billingBaba.decryptInboundPartnerSecret(
          row!,
        );

        const payload = JSON.stringify({ ping: true });
        const { timestamp, signature, nonce } = signPartnerPayload(
          secret!,
          payload,
        );
        const headers = {
          "content-type": "application/json",
          "x-integration-timestamp": timestamp,
          "x-integration-signature": signature,
          [PARTNER_NONCE_HEADER]: nonce,
          "x-integration-integration-id": integrationId,
        };

        const first = await app.inject({
          method: "POST",
          url: "/v1/webhooks/billing-baba/_self-check",
          headers,
          payload,
        });
        expect(first.statusCode).toBe(200);

        const replay = await app.inject({
          method: "POST",
          url: "/v1/webhooks/billing-baba/_self-check",
          headers,
          payload,
        });
        expect(replay.statusCode).toBe(401);
        expect((replay.json() as { code: string }).code).toBe(
          "INTEGRATION_NONCE_REPLAY",
        );
      },
      { timeout: 60_000 },
    );

    it(
      "rejects webhooks when inbound credential is revoked",
      async () => {
        if (!hasDatabase) return;

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);
        resetBillingBabaMock();
        installMockFetch();

        const challengeId = randomUUID();
        seedBillingBabaChallenge(challengeId, "777777");
        const linked = await completeLinkFor(token, challengeId, "777777");
        expect(linked.statusCode).toBe(200);

        const integrationId = (linked.json() as { integration_id: string })
          .integration_id;
        const row =
          await app.repos!.integration.findByIntegrationId(integrationId);
        await app.repos!.integration.updateById(row!.id, {
          inboundPartnerSecretRevokedAt: new Date(),
        });

        const secret = await app.services!.billingBaba.decryptInboundPartnerSecret(
          row!,
        );
        const payload = JSON.stringify({ ping: true });
        const { timestamp, signature, nonce } = signPartnerPayload(
          secret!,
          payload,
        );

        const response = await app.inject({
          method: "POST",
          url: "/v1/webhooks/billing-baba/_self-check",
          headers: {
            "content-type": "application/json",
            "x-integration-timestamp": timestamp,
            "x-integration-signature": signature,
            [PARTNER_NONCE_HEADER]: nonce,
            "x-integration-integration-id": integrationId,
          },
          payload,
        });

        expect(response.statusCode).toBe(401);
        expect((response.json() as { code: string }).code).toBe(
          "INTEGRATION_CREDENTIAL_REVOKED",
        );
      },
      { timeout: 60_000 },
    );

    it(
      "reconnect returns RECONNECT_REQUIRES_RELINK without state change",
      async () => {
        if (!hasDatabase) return;

        resetBillingBabaMock();
        installMockFetch();

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);

        const challengeId = randomUUID();
        seedBillingBabaChallenge(challengeId, "121212");
        const linked = await completeLinkFor(token, challengeId, "121212");
        expect(linked.statusCode).toBe(200);

        const disconnect = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/disconnect",
          headers: { authorization: `Bearer ${token}` },
          payload: {
            schema_version: 1,
            idempotency_key: randomUUID(),
          },
        });
        expect(disconnect.statusCode).toBe(200);
        expect(
          getRecordedPlatformPosts().some((p) =>
            p.includes("platform/disconnect"),
          ),
        ).toBe(true);

        const before =
          await app.repos!.integration.findByIntegrationId(
            (linked.json() as { integration_id: string }).integration_id,
          );
        expect(before?.status).toBe("DISCONNECTED");

        const disconnectAgain = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/disconnect",
          headers: { authorization: `Bearer ${token}` },
          payload: {
            schema_version: 1,
            idempotency_key: randomUUID(),
          },
        });
        expect(disconnectAgain.statusCode).toBe(200);
        const againJson = disconnectAgain.json() as { already_disconnected?: boolean };
        expect(againJson.already_disconnected).toBe(true);

        const reconnect = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/reconnect",
          headers: {
            authorization: `Bearer ${token}`,
            "idempotency-key": randomUUID(),
          },
          payload: {
            schema_version: 1,
            idempotency_key: randomUUID(),
          },
        });
        expect(reconnect.statusCode).toBe(409);
        expect((reconnect.json() as { code: string }).code).toBe(
          "RECONNECT_REQUIRES_RELINK",
        );

        const after =
          await app.repos!.integration.findByIntegrationId(
            (linked.json() as { integration_id: string }).integration_id,
          );
        expect(after?.status).toBe("DISCONNECTED");
        expect(after?.outboundPartnerSecretCiphertext).toBeNull();
      },
      { timeout: 60_000 },
    );

    it(
      "disconnect then link complete reuses integration_id and renews outbound secret",
      async () => {
        if (!hasDatabase) return;

        resetBillingBabaMock();
        installMockFetch();

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);

        const businessId = randomUUID();
        const challenge1 = randomUUID();
        seedBillingBabaChallenge(challenge1, "131313", businessId);
        const first = await completeLinkFor(token, challenge1, "131313");
        expect(first.statusCode).toBe(200);
        const integrationId = (first.json() as { integration_id: string })
          .integration_id;

        const client = postgres(process.env.DATABASE_URL!, { max: 1 });
        const mappingsBefore = await client`
          SELECT count(*)::int AS c FROM integration_entity_mappings
          WHERE integration_id = ${integrationId}::uuid
        `;

        const disconnect = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/disconnect",
          headers: { authorization: `Bearer ${token}` },
          payload: {
            schema_version: 1,
            idempotency_key: randomUUID(),
          },
        });
        expect(disconnect.statusCode).toBe(200);

        const challenge2 = randomUUID();
        seedBillingBabaChallenge(challenge2, "141414", businessId);
        const second = await completeLinkFor(token, challenge2, "141414");
        expect(second.statusCode).toBe(200);
        expect((second.json() as { integration_id: string }).integration_id).toBe(
          integrationId,
        );

        const mappingsAfter = await client`
          SELECT count(*)::int AS c FROM integration_entity_mappings
          WHERE integration_id = ${integrationId}::uuid
        `;
        await client.end();
        expect(mappingsAfter[0]?.c).toBe(mappingsBefore[0]?.c);

        const row =
          await app.repos!.integration.findByIntegrationId(integrationId);
        const outbound = await app.services!.billingBaba.decryptPartnerSecret(
          row!,
        );
        expect(outbound).toBe(`bb-outbound-${integrationId}`);
      },
      { timeout: 60_000 },
    );

    it(
      "link complete idempotent replay does not wipe stored outbound secret",
      async () => {
        if (!hasDatabase) return;

        resetBillingBabaMock();
        installMockFetch();

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);

        const challengeId = randomUUID();
        const idempotencyKey = randomUUID();
        seedBillingBabaChallenge(challengeId, "151515");

        const first = await completeLinkFor(
          token,
          challengeId,
          "151515",
          idempotencyKey,
        );
        expect(first.statusCode).toBe(200);
        const integrationId = (first.json() as { integration_id: string })
          .integration_id;
        const rowBefore =
          await app.repos!.integration.findByIntegrationId(integrationId);
        const cipherBefore = rowBefore?.outboundPartnerSecretCiphertext;

        const second = await completeLinkFor(
          token,
          challengeId,
          "151515",
          idempotencyKey,
        );
        expect(second.statusCode).toBe(200);

        const rowAfter =
          await app.repos!.integration.findByIntegrationId(integrationId);
        expect(rowAfter?.outboundPartnerSecretCiphertext).toBe(cipherBefore);
      },
      { timeout: 60_000 },
    );

    it(
      "parses billingbaba pairing QR payload on link complete",
      async () => {
        if (!hasDatabase) return;

        resetBillingBabaMock();
        installMockFetch();

        const token = await loginVendor(nextVendorPhone());
        await ensureVendor(token);

        const challengeId = randomUUID();
        seedBillingBabaChallenge(challengeId, "555555");
        const qrPayload = `billingbaba://pairing/v1/${Buffer.from(
          JSON.stringify({ v: 1, c: challengeId, p: "555555" }),
        ).toString("base64url")}`;

        const response = await app.inject({
          method: "POST",
          url: "/v1/vendors/me/integrations/billing-baba/link/complete",
          headers: { authorization: `Bearer ${token}` },
          payload: {
            schema_version: 1,
            qr_payload: qrPayload,
            idempotency_key: randomUUID(),
          },
        });
        expect(response.statusCode).toBe(200);
        expect((response.json() as { status: string }).status).toBe("CONNECTED");
      },
      { timeout: 60_000 },
    );
  },
);
