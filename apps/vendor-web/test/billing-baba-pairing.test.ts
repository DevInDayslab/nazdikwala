import { describe, expect, test } from "bun:test";

import { parseBillingBabaPairingPayload } from "../src/lib/billing-baba-pairing";

describe("parseBillingBabaPairingPayload", () => {
  test("parses v5.3 structured pairing token", () => {
    const id = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
    const json = JSON.stringify({ v: 1, c: id, p: "123456" });
    const token = Buffer.from(json, "utf8")
      .toString("base64")
      .replace(/\+/g, "-")
      .replace(/\//g, "_")
      .replace(/=+$/g, "");
    const material = parseBillingBabaPairingPayload(
      `billingbaba://pairing/v1/${token}`,
    );
    expect(material?.linkChallengeId).toBe(id);
    expect(material?.challengeCode).toBe("123456");
  });

  test("parses billing baba deep link with code", () => {
    const id = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
    const material = parseBillingBabaPairingPayload(
      `billingbaba://integration-link/${id}?code=123456`,
    );
    expect(material?.linkChallengeId).toBe(id);
    expect(material?.challengeCode).toBe("123456");
  });

  test("parses six digit code only", () => {
    const material = parseBillingBabaPairingPayload("123456");
    expect(material?.challengeCode).toBe("123456");
    expect(material?.linkChallengeId).toBeUndefined();
  });
});
