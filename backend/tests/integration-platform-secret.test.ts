import { afterEach, describe, expect, it } from "bun:test";
import { resolveIntegrationPlatformSecret } from "../src/config/integration-platform-secret.js";

describe("resolveIntegrationPlatformSecret", () => {
  const env = { ...process.env };

  afterEach(() => {
    process.env = { ...env };
  });

  it("prefers INTEGRATION_PLATFORM_SECRET", () => {
    process.env.INTEGRATION_PLATFORM_SECRET = "primary";
    process.env.BILLING_BABA_INTEGRATION_PLATFORM_SECRET = "legacy";
    expect(resolveIntegrationPlatformSecret(process.env)).toBe("primary");
  });

  it("falls back to legacy BILLING_BABA_INTEGRATION_PLATFORM_SECRET", () => {
    delete process.env.INTEGRATION_PLATFORM_SECRET;
    process.env.BILLING_BABA_INTEGRATION_PLATFORM_SECRET = "legacy";
    expect(resolveIntegrationPlatformSecret(process.env)).toBe("legacy");
  });
});
