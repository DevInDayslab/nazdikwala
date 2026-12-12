import { createHmac } from "node:crypto";
import { afterEach, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import { AuthService } from "../src/services/auth.service.js";
import { PaymentService } from "../src/services/order.service.js";
import { verifyMsg91AccessToken } from "../src/utils/msg91.js";

// Pure tests: no database, no network.
const realFetch = globalThis.fetch;
afterEach(() => {
  globalThis.fetch = realFetch;
});

function msg91Replies(status: number, body: object) {
  globalThis.fetch = (async () =>
    new Response(JSON.stringify(body), { status })) as unknown as typeof fetch;
  return verifyMsg91AccessToken({ accessToken: "a.b.c", authKey: "k" });
}

describe("MSG91 token check", () => {
  it("rejects anything MSG91 does not call a success", async () => {
    await expect(
      msg91Replies(200, { type: "error", message: "invalid token" }),
    ).rejects.toThrow();
    await expect(
      msg91Replies(401, { type: "error", message: "already verified" }),
    ).rejects.toThrow();
  });

  it("returns the phone MSG91 vouches for", async () => {
    await expect(
      msg91Replies(200, { type: "success", message: "919876543210" }),
    ).resolves.toBe("+919876543210");
  });
});

describe("Google sign-in", () => {
  it("rejects an unverified email before touching any account", async () => {
    const service = new AuthService({} as never, {} as never, {} as never);
    await expect(
      service.signInGoogleProfile({
        sub: "s",
        email: "victim@example.com",
        emailVerified: false,
      }),
    ).rejects.toThrow("not verified");
  });
});

describe("Razorpay order payment", () => {
  it("refuses a paid signature that belongs to another order", async () => {
    const keySecret = "test-secret";
    const repos = {
      order: {
        findByIdForUser: async () => ({
          id: "expensive",
          paymentMode: "RAZORPAY",
          paymentStatus: "PENDING",
        }),
      },
      payment: {
        findPaymentByProviderOrderId: async () => ({
          id: "p1",
          orderId: "cheap",
        }),
        findLatestRazorpayPayment: async () => ({
          id: "p2",
          orderId: "expensive",
        }),
      },
    };
    const service = Object.assign(Object.create(PaymentService.prototype), {
      repos,
      config: {
        apiEnv: "production",
        razorpay: { keyId: "rzp_test_x", keySecret },
      },
    }) as PaymentService;

    await expect(
      service.verifyRazorpayPayment("u1", {
        orderId: "expensive",
        razorpayOrderId: "order_cheap",
        razorpayPaymentId: "pay_1",
        razorpaySignature: createHmac("sha256", keySecret)
          .update("order_cheap|pay_1")
          .digest("hex"),
      }),
    ).rejects.toThrow("Payment record not found");
  });
});

// Needs a throwaway local database; skipped everywhere else.
const url = process.env.DATABASE_URL ?? "";
describe.skipIf(!url.includes("127.0.0.1"))("an email typed into a profile", () => {
  it("does not capture the real owner's Google sign-in", async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    const app = buildApp();
    await app.ready();
    const repos = app.repos!;
    const email = `owner_${Date.now()}@example.com`;
    const squatter = await repos.auth.createUser({
      phone: `+9197${String(Date.now()).slice(-8)}`,
      role: "CUSTOMER",
    });
    await repos.user.updateProfile(squatter.id, { email });

    const session = await app.services!.auth.signInGoogleProfile({
      sub: "g",
      email,
      emailVerified: true,
    });
    expect(session.user.id).not.toBe(squatter.id);
    expect((await repos.auth.findUserById(squatter.id))!.email).toBeNull();

    // The proven owner keeps the account on the next sign-in.
    const again = await app.services!.auth.signInGoogleProfile({
      sub: "g",
      email,
      emailVerified: true,
    });
    expect(again.user.id).toBe(session.user.id);
    // "_" in an address is a character, not a wildcard.
    expect(
      await repos.auth.findUserByEmail(email.replace("owner_", "owne__")),
    ).toBeNull();
    await app.close();
  });
});
