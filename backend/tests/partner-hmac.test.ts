import { describe, expect, it } from "bun:test";

import {
  decryptIntegrationSecret,
  encryptIntegrationSecret,
} from "../src/utils/integration-credentials.js";
import {
  PARTNER_HMAC_REPLAY_WINDOW_SECONDS,
  signPartnerPayload,
  verifyPartnerSignature,
} from "../src/utils/partner-hmac.js";

const TEST_KEY = Buffer.alloc(32, 7).toString("base64");

describe("partner-hmac", () => {
  it("accepts valid signatures within replay window", () => {
    const body = '{"schema_version":1}';
    const { timestamp, signature, nonce } = signPartnerPayload("secret", body);
    expect(
      verifyPartnerSignature("secret", body, timestamp, signature, { nonce }),
    ).toBe("valid");
  });

  it("rejects bad signatures", () => {
    const body = '{"schema_version":1}';
    const { timestamp, nonce } = signPartnerPayload("secret", body);
    expect(
      verifyPartnerSignature("secret", body, timestamp, "00".repeat(32), {
        nonce,
      }),
    ).toBe("invalid");
  });

  it("rejects stale timestamps", () => {
    const body = "{}";
    const oldTs = String(
      Math.floor(Date.now() / 1000) - PARTNER_HMAC_REPLAY_WINDOW_SECONDS - 5,
    );
    const nonce = "fixed-nonce";
    const { signature } = signPartnerPayload("secret", body, {
      timestamp: oldTs,
      nonce,
    });
    expect(
      verifyPartnerSignature("secret", body, oldTs, signature, { nonce }),
    ).toBe("expired");
  });

  it("allows timestamp at replay window edge", () => {
    const body = "{}";
    const edgeTs = String(
      Math.floor(Date.now() / 1000) - PARTNER_HMAC_REPLAY_WINDOW_SECONDS + 2,
    );
    const { signature, nonce } = signPartnerPayload("secret", body, {
      timestamp: edgeTs,
    });
    expect(
      verifyPartnerSignature("secret", body, edgeTs, signature, { nonce }),
    ).toBe("valid");
  });
});

describe("integration-credentials", () => {
  it("round-trips partner secrets", () => {
    const secret = "super-long-partner-secret-value";
    const blob = encryptIntegrationSecret(secret, TEST_KEY);
    expect(decryptIntegrationSecret(blob, TEST_KEY)).toBe(secret);
  });

  it("round-trips with integration_id AAD", () => {
    const secret = "outbound-from-bb";
    const integrationId = "6f2c3b5a-1111-2222-3333-444444444444";
    const blob = encryptIntegrationSecret(secret, TEST_KEY, {
      aad: integrationId,
    });
    expect(
      decryptIntegrationSecret(blob, TEST_KEY, { aad: integrationId }),
    ).toBe(secret);
  });
});
