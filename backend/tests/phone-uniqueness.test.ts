import { afterAll, beforeAll, describe, expect, it } from "bun:test";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("phone uniqueness across roles", () => {
  let app: FastifyInstance;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const customerPhone = "9876543280";
  const vendorPhone = "9876543281";
  const crossRolePhone = "9876543282";

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "local";
    process.env.JWT_SECRET = "test-secret";
    process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
    process.env.MSG91_AUTH_KEY = "test-msg91-key";

    app = buildApp();
    await app.ready();
  });

  afterAll(async () => {
    await app.close();
  });

  it("allows phone check for a new customer number", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "POST",
      url: "/v1/auth/phone/check",
      payload: { phone: customerPhone },
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as { allowed: boolean };
    expect(body.allowed).toBe(true);
  });

  it("registers a customer with dev OTP", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "POST",
      url: "/v1/auth/otp/verify",
      payload: { phone: customerPhone, otp: "123456" },
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as { user: { role: string } };
    expect(body.user.role).toBe("CUSTOMER");
  });

  it("allows the same customer phone to check again for customer login", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "POST",
      url: "/v1/auth/phone/check",
      payload: { phone: customerPhone },
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as { allowed: boolean };
    expect(body.allowed).toBe(true);
  });

  it("blocks vendor phone check when number is registered as customer", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/phone/check",
      payload: { phone: customerPhone },
    });

    expect(response.statusCode).toBe(200);
    const body = response.json() as { allowed: boolean; message?: string };
    expect(body.allowed).toBe(false);
    expect(body.message).toBe("Mobile number already registered");
  });

  it("rejects vendor registration for a customer phone", async () => {
    if (!hasDatabase) return;

    const response = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone: customerPhone, otp: "123456" },
    });

    expect(response.statusCode).toBe(409);
    const body = response.json() as { message: string };
    expect(body.message).toBe("Mobile number already registered");
  });

  it("registers a vendor and blocks customer reuse of that phone", async () => {
    if (!hasDatabase) return;

    const vendorResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/verify",
      payload: { phone: vendorPhone, otp: "123456" },
    });
    expect(vendorResponse.statusCode).toBe(200);

    const checkResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/phone/check",
      payload: { phone: vendorPhone },
    });
    expect(checkResponse.statusCode).toBe(200);
    const checkBody = checkResponse.json() as {
      allowed: boolean;
      message?: string;
    };
    expect(checkBody.allowed).toBe(false);
    expect(checkBody.message).toBe("Mobile number already registered");

    const customerResponse = await app.inject({
      method: "POST",
      url: "/v1/auth/otp/verify",
      payload: { phone: vendorPhone, otp: "123456" },
    });
    expect(customerResponse.statusCode).toBe(409);
  });

  it("rejects vendor OTP request for a customer phone in dev mode", async () => {
    if (!hasDatabase) return;

    await app.inject({
      method: "POST",
      url: "/v1/auth/otp/verify",
      payload: { phone: crossRolePhone, otp: "123456" },
    });

    const response = await app.inject({
      method: "POST",
      url: "/v1/auth/vendor/otp/request",
      payload: { phone: crossRolePhone },
    });

    expect(response.statusCode).toBe(409);
    const body = response.json() as { message: string };
    expect(body.message).toBe("Mobile number already registered");
  });
});
