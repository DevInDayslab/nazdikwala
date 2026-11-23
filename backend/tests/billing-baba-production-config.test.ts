import { describe, expect, it } from "bun:test";

import {
  collectBillingBabaConfigIssues,
  getConfig,
  validateBillingBabaIntegrationConfig,
  validateProductionConfig,
} from "../src/config/index.js";

const INTEGRATION_ENV = {
  INTEGRATION_SECRET_ENCRYPTION_KEY: Buffer.alloc(32, 1).toString("base64"),
  INTEGRATION_PLATFORM_SECRET: "bilateral-platform-secret",
  BILLING_BABA_API_BASE_URL: "https://bb.example.com/api/v1",
};

describe("billing baba production config", () => {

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

  it("rejects removed BILLING_BABA_API when API_ENV is not local", () => {
    process.env.API_ENV = "development";
    process.env.NODE_ENV = "development";
    Object.assign(process.env, INTEGRATION_ENV);
    process.env.BILLING_BABA_API = "https://bb.example.com/api/v1";

    const config = getConfig();
    expect(() => validateBillingBabaIntegrationConfig(config)).toThrow(
      "BILLING_BABA_API was removed",
    );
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
