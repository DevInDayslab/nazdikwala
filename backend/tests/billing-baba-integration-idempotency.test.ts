import { describe, expect, test } from "bun:test";
import { hashRequestBody } from "../src/integrations/integration-idempotency.service.js";

describe("integration idempotency helpers", () => {
  test("hashRequestBody is deterministic for identical payloads", () => {
    const payload = {
      link_challenge_id: "00000000-0000-4000-8000-000000000001",
      challenge_code: "123456",
    };
    expect(hashRequestBody(payload)).toBe(hashRequestBody(payload));
  });
});
