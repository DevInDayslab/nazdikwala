import { describe, expect, it } from "bun:test";

import { appleLoginBodySchema } from "../src/validators/index.js";
import { verifyAppleIdToken } from "../src/utils/apple.js";

describe("apple login", () => {
  it("accepts idToken with optional first-sign-in fields", () => {
    const parsed = appleLoginBodySchema.parse({
      idToken: "header.payload.sig",
      phone: "9876543210",
      name: "Ada Lovelace",
      email: "ada@icloud.com",
    });
    expect(parsed.idToken).toBe("header.payload.sig");
    expect(parsed.name).toBe("Ada Lovelace");
    expect(parsed.email).toBe("ada@icloud.com");
  });

  it("accepts idToken without hints", () => {
    const parsed = appleLoginBodySchema.parse({
      idToken: "header.payload.sig",
    });
    expect(parsed.name).toBeUndefined();
    expect(parsed.email).toBeUndefined();
  });

  it("rejects empty audiences as not configured", async () => {
    await expect(verifyAppleIdToken("not-a-jwt", [])).rejects.toMatchObject({
      statusCode: 401,
      message: "Sign in with Apple is not configured",
    });
  });

  it("rejects garbage tokens", async () => {
    await expect(
      verifyAppleIdToken("not.a.jwt", ["com.gloxal.customer"]),
    ).rejects.toMatchObject({
      statusCode: 401,
      message: "Invalid Apple ID token",
    });
  });
});
