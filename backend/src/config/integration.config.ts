import { z } from "zod";

const emptyToUndefined = (value: unknown) =>
  value === "" || value === undefined ? undefined : value;

export const INTEGRATION_OPERATIONAL_DEFAULTS = {
  challengeTtlMinutes: 15,
  authCodeTtlSeconds: 120,
  challengeMaxAttempts: 5,
  platformSecretGraceHours: 24,
  credentialRotationGraceHours: 24,
  authorizeRateLimitPerChallenge: 10,
  authorizeRateLimitPerIp: 30,
} as const;

export type IntegrationOperationalSettings =
  typeof INTEGRATION_OPERATIONAL_DEFAULTS;

const integrationEnvSchema = z.object({
  INTEGRATION_SECRET_ENCRYPTION_KEY: z.preprocess(
    emptyToUndefined,
    z.string().min(1).optional(),
  ),
  /** Verifies Platform-HMAC on requests from Billing Baba → Nazdikwala. */
  BILLING_BABA_INTEGRATION_PLATFORM_SECRET: z.preprocess(
    emptyToUndefined,
    z.string().min(1).optional(),
  ),
  BILLING_BABA_API_BASE_URL: z.preprocess(
    emptyToUndefined,
    z.string().url().optional(),
  ),
});

export type IntegrationConfig = {
  enabled: boolean;
  secretEncryptionKey: Buffer;
  billingBabaIntegrationPlatformSecret: string;
  billingBabaApiBaseUrl: string;
  operational: IntegrationOperationalSettings;
};

function decodeEncryptionKey(b64: string): Buffer {
  const key = Buffer.from(b64, "base64");
  if (key.length !== 32) {
    throw new Error(
      "INTEGRATION_SECRET_ENCRYPTION_KEY must be base64 encoding of exactly 32 bytes",
    );
  }
  return key;
}

export function loadIntegrationConfig(
  env: NodeJS.ProcessEnv = process.env,
): IntegrationConfig | null {
  const parsed = integrationEnvSchema.safeParse(env);
  if (!parsed.success) {
    return null;
  }
  const {
    INTEGRATION_SECRET_ENCRYPTION_KEY,
    BILLING_BABA_INTEGRATION_PLATFORM_SECRET,
    BILLING_BABA_API_BASE_URL,
  } = parsed.data;
  if (
    !INTEGRATION_SECRET_ENCRYPTION_KEY ||
    !BILLING_BABA_INTEGRATION_PLATFORM_SECRET ||
    !BILLING_BABA_API_BASE_URL
  ) {
    return null;
  }

  return {
    enabled: true,
    secretEncryptionKey: decodeEncryptionKey(INTEGRATION_SECRET_ENCRYPTION_KEY),
    billingBabaIntegrationPlatformSecret:
      BILLING_BABA_INTEGRATION_PLATFORM_SECRET,
    billingBabaApiBaseUrl: BILLING_BABA_API_BASE_URL.replace(/\/$/, ""),
    operational: { ...INTEGRATION_OPERATIONAL_DEFAULTS },
  };
}
