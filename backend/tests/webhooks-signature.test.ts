import { afterAll, beforeAll, describe, expect, it } from "bun:test";
import { createHmac } from "node:crypto";

import { buildApp } from "../src/app.js";
import type { FastifyInstance } from "fastify";

describe("razorpay webhook raw-body HMAC", () => {
  let app: FastifyInstance | undefined;
  const hasDatabase = Boolean(process.env.DATABASE_URL);
  const previous = {
    apiEnv: process.env.API_ENV,
    jwtSecret: process.env.JWT_SECRET,
    jwtRefreshSecret: process.env.JWT_REFRESH_SECRET,
    corsOrigins: process.env.CORS_ORIGINS,
    webhookSecret: process.env.RAZORPAY_WEBHOOK_SECRET,
  };
  const webhookSecret = "whsec_test_raw_body";

  function restoreEnv() {
    if (previous.apiEnv === undefined) {
      delete process.env.API_ENV;
    } else {
      process.env.API_ENV = previous.apiEnv;
    }
    if (previous.jwtSecret === undefined) {
      delete process.env.JWT_SECRET;
    } else {
      process.env.JWT_SECRET = previous.jwtSecret;
    }
    if (previous.jwtRefreshSecret === undefined) {
      delete process.env.JWT_REFRESH_SECRET;
    } else {
      process.env.JWT_REFRESH_SECRET = previous.jwtRefreshSecret;
    }
    if (previous.corsOrigins === undefined) {
      delete process.env.CORS_ORIGINS;
    } else {
      process.env.CORS_ORIGINS = previous.corsOrigins;
    }
    if (previous.webhookSecret === undefined) {
      delete process.env.RAZORPAY_WEBHOOK_SECRET;
    } else {
      process.env.RAZORPAY_WEBHOOK_SECRET = previous.webhookSecret;
    }
  }

  beforeAll(async () => {
    process.env.NODE_ENV = "test";
    process.env.API_ENV = "production";
    process.env.JWT_SECRET = "test-secret-not-the-dev-default";
    process.env.JWT_REFRESH_SECRET = "test-refresh-not-the-dev-default";
    process.env.CORS_ORIGINS = "http://localhost:3000";
    process.env.RAZORPAY_WEBHOOK_SECRET = webhookSecret;
    if (!hasDatabase) {
      restoreEnv();
      return;
    }

    try {
      app = buildApp();
      await app.ready();
    } finally {
      restoreEnv();
    }
  });

  afterAll(async () => {
    restoreEnv();
    if (app) {
      await app.close();
    }
  });

  it("accepts a compact JSON body whose HMAC matches the unmodified bytes", async () => {
    if (!hasDatabase || !app) return;

    const raw =
      '{"event":"payment.captured","payload":{"payment":{"entity":{}}}}';
    const signature = createHmac("sha256", webhookSecret)
      .update(raw)
      .digest("hex");

    const response = await app.inject({
      method: "POST",
      url: "/v1/webhooks/razorpay",
      headers: {
        "content-type": "application/json",
        "x-razorpay-signature": signature,
      },
      payload: raw,
    });
    expect(response.statusCode).toBe(200);
  });

  it("rejects the same payload when the signature does not match", async () => {
    if (!hasDatabase || !app) return;

    const raw =
      '{"event":"payment.captured","payload":{"payment":{"entity":{}}}}';

    const response = await app.inject({
      method: "POST",
      url: "/v1/webhooks/razorpay",
      headers: {
        "content-type": "application/json",
        "x-razorpay-signature": "deadbeef",
      },
      payload: raw,
    });
    expect(response.statusCode).toBe(400);
  });
});
