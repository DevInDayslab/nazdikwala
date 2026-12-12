import { describe, expect, it } from "bun:test";
import crypto from "node:crypto";
import {
  computeIntegrationHmac,
  decryptWithIntegrationKey,
  encryptWithIntegrationKey,
} from "../src/integrations/integration-crypto.js";

describe("integration crypto", () => {
  const key = crypto.randomBytes(32);

  it("round-trips AES-GCM encryption", () => {
    const ciphertext = encryptWithIntegrationKey(key, "platform-secret-value");
    const plain = decryptWithIntegrationKey(key, ciphertext);
    expect(plain).toBe("platform-secret-value");
  });

  it("produces stable HMAC hex", () => {
    const sig = computeIntegrationHmac("shared", "123", '{"a":1}');
    expect(sig).toMatch(/^[a-f0-9]{64}$/);
  });
});
