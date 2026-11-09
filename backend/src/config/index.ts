import { GEMINI_IMAGE_URL } from "../utils/gemini-image.js";
import { loadIntegrationConfig } from "./integration.config.js";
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

  if (errors.length > 0) {
    throw new Error(`Invalid production configuration:\n- ${errors.join("\n- ")}`);
  }
}

export function getConfig(): Env {
  const apiEnv = process.env.API_ENV ?? "local";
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
    billingBabaApi: (process.env.BILLING_BABA_API ?? "").replace(/\/$/, ""),
    billingBabaIntegrationsBaseUrl: (
      process.env.BILLING_BABA_INTEGRATIONS_BASE_URL ?? ""
    ).replace(/\/$/, ""),
    billingBabaLinkExchangePath: (
      process.env.BILLING_BABA_LINK_EXCHANGE_PATH ?? ""
    ).replace(/^\//, ""),
    billingBabaFetchMock:
      process.env.BILLING_BABA_FETCH_MOCK === "1" ||
      process.env.BILLING_BABA_FETCH_MOCK === "true",
    billingBabaWebhookEntityPath: (
      process.env.BILLING_BABA_WEBHOOK_ENTITY_PATH ?? "/webhooks/nazdikwala"
    ).replace(/^\//, ""),
    billingBabaWebhookOrdersPath: (
      process.env.BILLING_BABA_WEBHOOK_ORDERS_PATH ?? "/webhooks/nazdikwala/orders"
    ).replace(/^\//, ""),
    billingBabaWebhookMovementPath: (
      process.env.BILLING_BABA_WEBHOOK_MOVEMENT_PATH ??
      process.env.BILLING_BABA_WEBHOOK_ENTITY_PATH ??
      "/webhooks/nazdikwala"
    ).replace(/^\//, ""),
    integrationSyncStaleMs: Number(
      process.env.INTEGRATION_SYNC_STALE_MS ?? 15 * 60 * 1000,
    ),
    integrationOutboxPollMs: Number(
      process.env.INTEGRATION_OUTBOX_POLL_MS ?? 5_000,
    ),
    integrationNonceCleanupMarginSec: Number(
      process.env.INTEGRATION_NONCE_CLEANUP_MARGIN_SEC ?? 60,
    ),
    integrationCredentialsKey: process.env.INTEGRATION_CREDENTIALS_KEY ?? "",
    integration: loadIntegrationConfig(process.env),
  };
}
