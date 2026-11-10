import { describe, expect, it } from "bun:test";
import { createHmac, randomUUID } from "node:crypto";

import {
  buildIntegrationHmacPayload,
  computeIntegrationHmac,
  verifyIntegrationHmac,
  INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS,
} from "../src/utils/partner-hmac.js";
import vectorFile from "./fixtures/hmac-test-vector.json";

describe("integration-hmac (BB aligned)", () => {
  it("uses timestamp.rawBody canonical string", () => {
    expect(buildIntegrationHmacPayload("99", "{}")).toBe("99.{}");
  });

  it("accepts valid signatures", () => {
    const rawBody = '{"ok":true}';
    const ts = String(Math.floor(Date.now() / 1000));
    const sig = computeIntegrationHmac("sec", ts, rawBody);
    expect(verifyIntegrationHmac("sec", rawBody, ts, sig)).toBe("valid");
  });

  it("accepts uppercase hex signature", () => {
    const rawBody = '{"ok":true}';
    const ts = String(Math.floor(Date.now() / 1000));
    const sig = computeIntegrationHmac("sec", ts, rawBody).toUpperCase();
    expect(verifyIntegrationHmac("sec", rawBody, ts, sig)).toBe("valid");
  });

  it("rejects tampered body", () => {
    const rawBody = '{"ok":true}';
    const ts = String(Math.floor(Date.now() / 1000));
    const sig = computeIntegrationHmac("sec", ts, rawBody);
    expect(verifyIntegrationHmac("sec", '{"ok":false}', ts, sig)).toBe(
      "invalid",
    );
  });

  it("rejects bad signature", () => {
    const rawBody = "{}";
    const ts = String(Math.floor(Date.now() / 1000));
    expect(
      verifyIntegrationHmac("sec", rawBody, ts, "00".repeat(32)),
    ).toBe("invalid");
  });

  it("rejects stale timestamp", () => {
    const rawBody = "{}";
    const ts = String(
      Math.floor(Date.now() / 1000) -
        INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS -
        10,
    );
    const sig = computeIntegrationHmac("sec", ts, rawBody);
    expect(verifyIntegrationHmac("sec", rawBody, ts, sig)).toBe("expired");
  });

  it("rejects future timestamp beyond window", () => {
    const rawBody = "{}";
    const ts = String(
      Math.floor(Date.now() / 1000) +
        INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS +
        60,
    );
    const sig = computeIntegrationHmac("sec", ts, rawBody);
    expect(verifyIntegrationHmac("sec", rawBody, ts, sig)).toBe("expired");
  });

  it("base64-decoded key does not verify when secret is used as string", () => {
    const secretString = Buffer.from("abc", "utf8").toString("base64");
    const rawBody = "{}";
    const ts = String(Math.floor(Date.now() / 1000));
    const sigWithStringKey = computeIntegrationHmac(secretString, ts, rawBody);
    const decodedKey = Buffer.from(secretString, "base64").toString("utf8");
    const sigWithDecoded = computeIntegrationHmac(decodedKey, ts, rawBody);
    expect(sigWithStringKey).not.toBe(sigWithDecoded);
    expect(verifyIntegrationHmac(secretString, rawBody, ts, sigWithDecoded)).toBe(
      "invalid",
    );
    expect(verifyIntegrationHmac(secretString, rawBody, ts, sigWithStringKey)).toBe(
      "valid",
    );
  });

  it("excludes nonce from MAC (nonce is header-only)", () => {
    const secret = "shared";
    const rawBody = '{"n":1}';
    const ts = "1700000001";
    const sig = computeIntegrationHmac(secret, ts, rawBody);
    const nonce = randomUUID();
    expect(nonce.length).toBeGreaterThan(0);
    expect(sig).toBe(
      createHmac("sha256", secret).update(`${ts}.${rawBody}`).digest("hex"),
    );
  });

  it("fixture vector matches committed expected hex", () => {
    for (const v of vectorFile.vectors) {
      const computed = computeIntegrationHmac(v.secret, v.timestamp, v.rawBody);
      expect(computed).toBe(v.expectedSignatureHex);
    }
  });
});
