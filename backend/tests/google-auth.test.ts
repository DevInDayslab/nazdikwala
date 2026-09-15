import { describe, expect, it } from "bun:test";

import { googleLoginBodySchema } from "../src/validators/index.js";
import { verifyGoogleIdToken } from "../src/utils/google.js";

describe("google login", () => {
  it("accepts idToken with optional phone", () => {
    const parsed = googleLoginBodySchema.parse({
      idToken: "header.payload.sig",
      phone: "9876543210",
    });
    expect(parsed.idToken).toBe("header.payload.sig");
    expect(parsed.phone).toBe("9876543210");
  });

  it("accepts idToken without phone", () => {
    const parsed = googleLoginBodySchema.parse({
      idToken: "header.payload.sig",
    });
    expect(parsed.phone).toBeUndefined();
  });

  it("rejects invalid phone", () => {
    expect(() =>
      googleLoginBodySchema.parse({
        idToken: "header.payload.sig",
        phone: "123",
      }),
    ).toThrow();
  });

  it("rejects empty audiences as not configured", async () => {
    await expect(verifyGoogleIdToken("not-a-jwt", [])).rejects.toMatchObject({
      statusCode: 401,
      message: "Google Sign-In is not configured",
    });
  });

  it("rejects garbage tokens", async () => {
    await expect(
      verifyGoogleIdToken("not.a.jwt", ["test-client-id.apps.googleusercontent.com"]),
    ).rejects.toMatchObject({
      statusCode: 401,
      message: "Invalid Google ID token",
    });
  });
});
