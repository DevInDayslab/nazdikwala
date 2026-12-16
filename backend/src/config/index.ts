import { GEMINI_IMAGE_URL } from "../utils/gemini-image.js";
import { loadIntegrationConfig } from "./integration.config.js";
import { resolveBillingBabaVendorRotateEnabled } from "./billing-baba-vendor-rotate.js";
import type { Env } from "./env.js";

const LOG_LEVELS = new Set(["debug", "info", "warn", "error"]);

function resolveLogLevel(value: string | undefined): string {
  if (value && LOG_LEVELS.has(value)) {
    return value;
  }

  return "info";
}

const DEFAULT_JWT_SECRET = "dev-only-change-in-production";
const DEFAULT_JWT_REFRESH_SECRET = "dev-only-refresh-change-in-production";

function normalizeBbApiUrl(value: string): string {
  return value.replace(/\/$/, "");
}

/** Billing Baba integration checks; messages never include secret values. */
export function collectBillingBabaConfigIssues(config: Env): {
  errors: string[];
  warnings: string[];
} {
  const errors: string[] = [];
  const warnings: string[] = [];
  if (!config.integration) {
    return { errors, warnings };
  }

  const removedBbApiMsg =
    "BILLING_BABA_API was removed; use BILLING_BABA_API_BASE_URL only";
  if (process.env.BILLING_BABA_API?.trim()) {
    if (config.apiEnv === "local" || config.nodeEnv === "test") {
      warnings.push(removedBbApiMsg);
    } else {
      errors.push(removedBbApiMsg);
    }
  }

  if (
    process.env.BILLING_BABA_OUTBOUND_PLATFORM_SECRET?.trim() &&
    config.apiEnv === "production"
  ) {
    errors.push(
      "BILLING_BABA_OUTBOUND_PLATFORM_SECRET is removed; use INTEGRATION_PLATFORM_SECRET on both apps",
    );
  }

  const resolved =
    config.billingBabaApi || config.integration.billingBabaApiBaseUrl;
  if (!resolved) {
    errors.push(
      "BILLING_BABA_API_BASE_URL is required when Billing Baba integration is enabled",
    );
  }
  const apiForSuffix =
    config.integration.billingBabaApiBaseUrl || config.billingBabaApi;
  if (apiForSuffix && !apiForSuffix.endsWith("/api/v1")) {
    warnings.push(
      "Billing Baba API base URL does not end with /api/v1 (ASSUMPTION: not confirmed by Ishu)",
    );
  }

  return { errors, warnings };
}

export function warnNonProductionConfig(config: Env) {
  if (config.apiEnv === "production") {
    return;
  }
  const { warnings } = collectBillingBabaConfigIssues(config);
  for (const warning of warnings) {
    console.warn(`[config] ${warning}`);
  }
}

/** Fail fast when integration is enabled, mock is off, and BB URL env is invalid (non-local). */
export function validateBillingBabaIntegrationConfig(config: Env) {
  if (config.apiEnv === "local" || config.nodeEnv === "test") {
    return;
  }
  const { errors } = collectBillingBabaConfigIssues(config);
  if (errors.length > 0) {
    throw new Error(
      `Invalid Billing Baba integration configuration:\n- ${errors.join("\n- ")}`,
    );
  }
}

export function validateProductionConfig(config: Env) {
  if (config.apiEnv !== "production") {
    return;
  }

  const errors: string[] = [];
  if (!config.databaseUrl) {
    errors.push("DATABASE_URL is required in production");
  }
  if (
    !config.jwtSecret ||
    config.jwtSecret === DEFAULT_JWT_SECRET
  ) {
    errors.push("JWT_SECRET must be set to a secure value in production");
  }
  if (
    !config.jwtRefreshSecret ||
    config.jwtRefreshSecret === DEFAULT_JWT_REFRESH_SECRET
  ) {
    errors.push(
      "JWT_REFRESH_SECRET must be set to a secure value in production",
    );
  }
  if (config.corsOrigins.length === 0) {
    errors.push("CORS_ORIGINS must be configured in production");
  }

  errors.push(...collectBillingBabaConfigIssues(config).errors);

  if (errors.length > 0) {
    throw new Error(`Invalid production configuration:\n- ${errors.join("\n- ")}`);
  }
}

export function getConfig(): Env {
  const apiEnv = process.env.API_ENV ?? "local";
  const billingBabaApi = normalizeBbApiUrl(
    process.env.BILLING_BABA_API_BASE_URL ?? "",
  );
  return {
    port: Number(process.env.PORT) || 8080,
    logLevel: resolveLogLevel(process.env.LOG_LEVEL),
    nodeEnv: process.env.NODE_ENV ?? "development",
    apiEnv,
    databaseUrl: process.env.DATABASE_URL ?? "",
    jwtSecret: process.env.JWT_SECRET ?? DEFAULT_JWT_SECRET,
    jwtRefreshSecret:
      process.env.JWT_REFRESH_SECRET ?? DEFAULT_JWT_REFRESH_SECRET,
    jwtAccessTtlSeconds:
      Number(process.env.JWT_ACCESS_TTL_SECONDS) ||
      ((process.env.API_ENV ?? "local") === "production" ? 900 : 7 * 24 * 60 * 60),
    jwtRefreshTtlDays: Number(process.env.JWT_REFRESH_TTL_DAYS) || 30,
    msg91AuthKey: process.env.MSG91_AUTH_KEY ?? "",
    googleClientIds: (process.env.GOOGLE_CLIENT_IDS ?? "")
      .split(",")
      .map((id) => id.trim())
      .filter(Boolean),
    appleClientIds: (process.env.APPLE_CLIENT_IDS ?? "")
      .split(",")
      .map((id) => id.trim())
      .filter(Boolean),
    devOtpCode: process.env.DEV_OTP_CODE ?? "123456",
    otpTtlSeconds: Number(process.env.OTP_TTL_SECONDS) || 300,
    otpResendCooldownSeconds:
      Number(process.env.OTP_RESEND_COOLDOWN_SECONDS) || 30,
    otpMaxRequestsPerHour: Number(process.env.OTP_MAX_REQUESTS_PER_HOUR) || 5,
    corsOrigins: (process.env.CORS_ORIGINS ?? "").split(",").filter(Boolean),
    objectStorage: {
      endpoint: process.env.OBJECT_STORAGE_ENDPOINT ?? "",
      bucket: process.env.OBJECT_STORAGE_BUCKET ?? "",
      region: process.env.OBJECT_STORAGE_REGION ?? "",
      accessKey: process.env.OBJECT_STORAGE_ACCESS_KEY ?? "",
      secretKey: process.env.OBJECT_STORAGE_SECRET_KEY ?? "",
    },
    appleIap: {
      issuerId: (process.env.APPLE_IAP_ISSUER_ID ?? "").trim(),
      keyId: (process.env.APPLE_IAP_KEY_ID ?? "").trim(),
      privateKey: (process.env.APPLE_IAP_PRIVATE_KEY ?? "")
        .replace(/\\n/g, "\n")
        .trim(),
      bundleId: (process.env.APPLE_IAP_BUNDLE_ID ?? "com.gloxal.customer").trim(),
      productId: (
        process.env.APPLE_IAP_PRODUCT_ID ?? "com.gloxal.customer.premium.monthly"
      ).trim(),
    },
    razorpay: {
      keyId: (process.env.RAZORPAY_KEY_ID ?? "").trim(),
      keySecret: (process.env.RAZORPAY_KEY_SECRET ?? "").trim(),
      webhookSecret: (process.env.RAZORPAY_WEBHOOK_SECRET ?? "").trim(),
    },
    whatsapp: {
      phoneNumberId: process.env.WHATSAPP_PHONE_NUMBER_ID ?? "",
      accessToken: process.env.WHATSAPP_ACCESS_TOKEN ?? "",
      businessAccountId: process.env.WHATSAPP_BUSINESS_ACCOUNT_ID ?? "",
      apiUrl: process.env.WHATSAPP_API_URL ?? "",
      webhookSecret: process.env.WHATSAPP_WEBHOOK_SECRET ?? "",
    },
    fcm: {
      projectId: process.env.FCM_PROJECT_ID ?? "",
      clientEmail: process.env.FCM_CLIENT_EMAIL ?? "",
      privateKey: process.env.FCM_PRIVATE_KEY ?? "",
    },
    gemini: {
      apiUrl: process.env.GEMINI_API_URL?.trim() || GEMINI_IMAGE_URL,
      apiKey: (process.env.GEMINI_API_KEY ?? "").trim(),
    },
    adminPhones: (process.env.ADMIN_PHONES ?? "")
      .split(",")
      .map((phone) => phone.trim())
      .filter(Boolean),
    devRelocateSecret: process.env.DEV_RELOCATE_SECRET ?? "",
    billingBabaApi,
    billingBabaWebhookOrdersPath: (
      process.env.BILLING_BABA_WEBHOOK_ORDERS_PATH ?? "/webhooks/nazdikwala/orders"
    ).replace(/^\//, ""),
    billingBabaWebhookMovementPath: (
      process.env.BILLING_BABA_WEBHOOK_MOVEMENT_PATH ??
      "webhooks/nazdikwala/movement"
    ).replace(/^\//, ""),
    integrationOutboxPeerNotReadyBackoffMs: Number(
      process.env.INTEGRATION_OUTBOX_PEER_NOT_READY_BACKOFF_MS ?? 900_000,
    ),
    integrationOutboxPeerNotReadyMaxAttempts: Number(
      process.env.INTEGRATION_OUTBOX_PEER_NOT_READY_MAX_ATTEMPTS ?? 48,
    ),
    integrationSyncStaleMs: Number(
      process.env.INTEGRATION_SYNC_STALE_MS ?? 15 * 60 * 1000,
    ),
    integrationOutboxPollMs: Number(
      process.env.INTEGRATION_OUTBOX_POLL_MS ?? 5_000,
    ),
    integrationOutboxBackoffMaxMs: Number(
      process.env.INTEGRATION_OUTBOX_BACKOFF_MAX_MS ?? 60_000,
    ),
    integrationOrderOutboxGraceMs: Number(
      process.env.INTEGRATION_ORDER_OUTBOX_GRACE_MS ?? 120_000,
    ),
    integrationNonceCleanupMarginSec: Number(
      process.env.INTEGRATION_NONCE_CLEANUP_MARGIN_SEC ?? 60,
    ),
    integrationCredentialsKey:
      process.env.INTEGRATION_CREDENTIALS_KEY?.trim() ||
      process.env.INTEGRATION_SECRET_ENCRYPTION_KEY?.trim() ||
      "",
    billingBabaVendorRotateEnabled:
      resolveBillingBabaVendorRotateEnabled(apiEnv),
    integration: loadIntegrationConfig(process.env),
  };
}
