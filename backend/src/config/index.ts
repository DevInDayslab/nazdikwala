import type { Env } from "./env.js";

const LOG_LEVELS = new Set(["debug", "info", "warn", "error"]);

function resolveLogLevel(value: string | undefined): string {
  if (value && LOG_LEVELS.has(value)) {
    return value;
  }

  return "info";
}

export function getConfig(): Env {
  return {
    port: Number(process.env.PORT) || 8080,
    logLevel: resolveLogLevel(process.env.LOG_LEVEL),
    nodeEnv: process.env.NODE_ENV ?? "development",
    apiEnv: process.env.API_ENV ?? "local",
    databaseUrl: process.env.DATABASE_URL ?? "",
    jwtSecret: process.env.JWT_SECRET ?? "dev-only-change-in-production",
    jwtRefreshSecret:
      process.env.JWT_REFRESH_SECRET ?? "dev-only-refresh-change-in-production",
    jwtAccessTtlSeconds:
      Number(process.env.JWT_ACCESS_TTL_SECONDS) ||
      ((process.env.API_ENV ?? "local") === "production" ? 900 : 7 * 24 * 60 * 60),
    jwtRefreshTtlDays: Number(process.env.JWT_REFRESH_TTL_DAYS) || 30,
    msg91AuthKey: process.env.MSG91_AUTH_KEY ?? "",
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
      keyId: process.env.RAZORPAY_KEY_ID ?? "",
      keySecret: process.env.RAZORPAY_KEY_SECRET ?? "",
      webhookSecret: process.env.RAZORPAY_WEBHOOK_SECRET ?? "",
    },
    whatsapp: {
      phoneNumberId: process.env.WHATSAPP_PHONE_NUMBER_ID ?? "",
      accessToken: process.env.WHATSAPP_ACCESS_TOKEN ?? "",
      businessAccountId: process.env.WHATSAPP_BUSINESS_ACCOUNT_ID ?? "",
    },
    fcm: {
      projectId: process.env.FCM_PROJECT_ID ?? "",
      clientEmail: process.env.FCM_CLIENT_EMAIL ?? "",
      privateKey: process.env.FCM_PRIVATE_KEY ?? "",
    },
  };
}
