import { describe, expect, it } from "bun:test";

import {
  collectBillingBabaConfigIssues,
  getConfig,
  validateProductionConfig,
} from "../src/config/index.js";

const INTEGRATION_ENV = {
  INTEGRATION_SECRET_ENCRYPTION_KEY: Buffer.alloc(32, 1).toString("base64"),
  INTEGRATION_PLATFORM_SECRET: "bilateral-platform-secret",
  BILLING_BABA_API_BASE_URL: "https://bb.example.com/api/v1",
  BILLING_BABA_API: "https://bb.example.com/api/v1",
};

describe("billing baba production config", () => {

  it("rejects mock fetch in production", () => {
    process.env.API_ENV = "production";
    process.env.JWT_SECRET = "prod-jwt";
    process.env.JWT_REFRESH_SECRET = "prod-refresh";
    process.env.CORS_ORIGINS = "https://app.example.com";
    process.env.DATABASE_URL = "postgres://localhost/db";
    Object.assign(process.env, INTEGRATION_ENV);
    process.env.BILLING_BABA_FETCH_MOCK = "true";

    const config = getConfig();
    expect(() => validateProductionConfig(config)).toThrow(
      "BILLING_BABA_FETCH_MOCK",
    );
  });

  it("rejects legacy BILLING_BABA_OUTBOUND_PLATFORM_SECRET in production", () => {
    process.env.API_ENV = "production";
    process.env.JWT_SECRET = "prod-jwt";
    process.env.JWT_REFRESH_SECRET = "prod-refresh";
    process.env.CORS_ORIGINS = "https://app.example.com";
    process.env.DATABASE_URL = "postgres://localhost/db";
    Object.assign(process.env, INTEGRATION_ENV);
    process.env.BILLING_BABA_OUTBOUND_PLATFORM_SECRET = "dev-bootstrap";

    const config = getConfig();
    expect(() => validateProductionConfig(config)).toThrow(
      "BILLING_BABA_OUTBOUND_PLATFORM_SECRET",
    );
  });

  it("fails production when BB API env URLs differ", () => {
    process.env.API_ENV = "production";
    process.env.JWT_SECRET = "prod-jwt";
    process.env.JWT_REFRESH_SECRET = "prod-refresh";
    process.env.CORS_ORIGINS = "https://app.example.com";
    process.env.DATABASE_URL = "postgres://localhost/db";
    Object.assign(process.env, INTEGRATION_ENV);
    delete process.env.BILLING_BABA_FETCH_MOCK;
    process.env.BILLING_BABA_API_BASE_URL = "https://bb.example.com/api/v1";
    process.env.BILLING_BABA_API = "https://other.example.com/api/v1";

    const config = getConfig();
    const { errors } = collectBillingBabaConfigIssues(config);
    expect(errors.some((e) => e.includes("BILLING_BABA_API"))).toBe(true);
  });

  it("derives billingBabaApi from BILLING_BABA_API_BASE_URL", () => {
    process.env.API_ENV = "local";
    delete process.env.BILLING_BABA_API;
    process.env.BILLING_BABA_API_BASE_URL = "https://bb.example.com/api/v1/";
    Object.assign(process.env, INTEGRATION_ENV);

    const config = getConfig();
    expect(config.billingBabaApi).toBe("https://bb.example.com/api/v1");
  });
});
