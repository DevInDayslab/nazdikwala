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
