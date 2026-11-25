import { afterEach, beforeEach, describe, expect, spyOn, test } from "bun:test";
import crypto from "node:crypto";

import { BillingBabaIntegrationRepository } from "../src/integrations/billing-baba-integration.repository.js";
import { BillingBabaIntegrationService } from "../src/integrations/billing-baba-integration.service.js";
import {
  computeIntegrationHmac,
  verifyPartnerSignature,
} from "../src/utils/partner-hmac.js";
import { decryptIntegrationSecret } from "../src/utils/integration-credentials.js";

const VENDOR_ID = "00000000-0000-4000-8000-000000000001";
const USER_ID = "00000000-0000-4000-8000-000000000002";
const INTEGRATION_ID = "00000000-0000-4000-8000-000000000003";
const CREDENTIALS_KEY = crypto.randomBytes(32).toString("base64");

type Row = Record<string, any>;
type Credential = { secretCiphertext: string; status: string };

/** In-memory stand-in for the tables that pairing reads and writes. */
function stubDatabase() {
  const row: Row = {
    id: "row-1",
    vendorId: VENDOR_ID,
    integrationId: null,
    status: "PENDING",
    settings: {},
    inboundPartnerSecretCiphertext: null,
    outboundPartnerSecretCiphertext: null,
  };
  const credentials: Credential[] = [];
  const repo = BillingBabaIntegrationRepository.prototype;
  const spies = [
    spyOn(repo, "findVendorIntegration").mockImplementation(
      async () => ({ ...row }) as never,
    ),
    spyOn(repo, "lockVendorIntegrationRow").mockImplementation(
      async () => ({ ...row }) as never,
    ),
    spyOn(repo, "updateIntegration").mockImplementation(
      async (_id, patch) => Object.assign(row, patch) as never,
    ),
    spyOn(repo, "insertPartnerCredential").mockImplementation(async (input) => {
      const credential = { ...input };
      credentials.push(credential);
      return credential as never;
    }),
    spyOn(repo, "revokeAllCredentials").mockImplementation(async () => {
      for (const credential of credentials) credential.status = "revoked";
    }),
    spyOn(repo, "listVerifiableCredentials").mockImplementation(
      async () =>
        credentials.filter((c) => c.status === "active") as never,
    ),
  ];
  const db: any = {
    transaction: async (run: (tx: unknown) => unknown) => run(db),
    select: () => ({
      from: () => ({ where: () => ({ limit: async () => [] }) }),
    }),
    insert: () => ({
      values: () =>
        Object.assign(Promise.resolve(), {
          onConflictDoNothing: async () => {},
        }),
    }),
  };
  return { db, row, spies };
}

describe("Billing Baba pairing credentials", () => {
  let store: ReturnType<typeof stubDatabase>;
  let service: BillingBabaIntegrationService;
  /** The key Billing Baba holds for signing its calls to Nazdik Wala. */
  let billingBabaSigningKey = "";
  let pairings = 0;

  beforeEach(() => {
    pairings = 0;
    store = stubDatabase();
    service = new BillingBabaIntegrationService(
      store.db,
      {
        enabled: true,
        secretEncryptionKey: crypto.randomBytes(32),
        platformSecret: "platform-secret",
        billingBabaApiBaseUrl: "https://billing-baba.invalid",
        operational: {} as never,
      },
      "postgres://unused.invalid/unused",
      CREDENTIALS_KEY,
    );
    spyOn(service, "vendorPublicDisplay").mockResolvedValue({} as never);
    // Billing Baba stores the key sent with each pairing, replacing the last one.
    (service as any).bbClient = {
      linkAuthorize: async () => ({
        authorization_code: `code-${pairings + 1}`,
        integration_id: INTEGRATION_ID,
        billing_baba_business_id: "business-1",
      }),
      linkComplete: async (body: { nazdikwala_partner_secret: string }) => {
        pairings += 1;
        billingBabaSigningKey = body.nazdikwala_partner_secret;
        return {
          integration_id: INTEGRATION_ID,
          billing_baba_business_id: "business-1",
          partner_secret: `billing-baba-partner-secret-${pairings}`,
        };
      },
      platformDisconnect: async () => {},
    };
  });

  afterEach(() => {
    for (const spy of store.spies) spy.mockRestore();
  });

  const pair = () =>
    service.linkComplete({
      vendorId: VENDOR_ID,
      userId: USER_ID,
      linkChallengeId: "challenge",
      challengeCode: "123456",
      idempotencyKey: crypto.randomUUID(),
    });

  /** What the chat and order routes do with a request signed by Billing Baba. */
  async function acceptsBillingBabaSignature() {
    const timestamp = String(Math.floor(Date.now() / 1000));
    const signature = computeIntegrationHmac(
      billingBabaSigningKey,
      timestamp,
      "",
    );
    const secrets = await service.loadPartnerSecrets(INTEGRATION_ID);
    return secrets.some(
      (secret) =>
        verifyPartnerSignature(secret, "", timestamp, signature) === "valid",
    );
  }

  /** The key on the integration row, read by the sync webhook routes. */
  const rowInboundKey = () =>
    decryptIntegrationSecret(
      store.row.inboundPartnerSecretCiphertext,
      CREDENTIALS_KEY,
      { aad: INTEGRATION_ID },
    );

  test("accepts Billing Baba requests after the first pairing", async () => {
    await pair();

    expect(await acceptsBillingBabaSignature()).toBe(true);
    expect(rowInboundKey()).toBe(billingBabaSigningKey);
  });

  test("accepts Billing Baba requests after disconnecting and pairing again", async () => {
    await pair();
    await service.disconnect(VENDOR_ID, USER_ID);
    await pair();

    expect(await acceptsBillingBabaSignature()).toBe(true);
    expect(rowInboundKey()).toBe(billingBabaSigningKey);
  });

  test("replaces a stale key left on the row by an earlier pairing", async () => {
    await pair();
    const staleKey = store.row.inboundPartnerSecretCiphertext;
    await service.disconnect(VENDOR_ID, USER_ID);
    // Rows disconnected before this fix still carry the old key.
    store.row.inboundPartnerSecretCiphertext = staleKey;
    await pair();

    expect(await acceptsBillingBabaSignature()).toBe(true);
    expect(rowInboundKey()).toBe(billingBabaSigningKey);
  });

  test("disconnect removes the keys for both directions", async () => {
    await pair();
    await service.disconnect(VENDOR_ID, USER_ID);

    expect(store.row.inboundPartnerSecretCiphertext).toBeNull();
    expect(store.row.outboundPartnerSecretCiphertext).toBeNull();
    expect(await service.loadPartnerSecrets(INTEGRATION_ID)).toEqual([]);
  });
});
