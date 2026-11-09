import type { IntegrationConfig } from "./integration.config.js";

export interface Env {
  port: number;
  logLevel: string;
  nodeEnv: string;
  apiEnv: string;
  databaseUrl: string;
  jwtSecret: string;
  jwtRefreshSecret: string;
  jwtAccessTtlSeconds: number;
  jwtRefreshTtlDays: number;
  msg91AuthKey: string;
  /** OAuth client IDs allowed as Google ID token audiences (web + Android). */
  googleClientIds: string[];
  devOtpCode: string;
  otpTtlSeconds: number;
  otpResendCooldownSeconds: number;
  otpMaxRequestsPerHour: number;
  corsOrigins: string[];
  objectStorage: {
    endpoint: string;
    bucket: string;
    region: string;
    accessKey: string;
    secretKey: string;
  };
  razorpay: {
    keyId: string;
    keySecret: string;
    webhookSecret: string;
  };
  whatsapp: {
    phoneNumberId: string;
    accessToken: string;
    businessAccountId: string;
    apiUrl: string;
    webhookSecret: string;
  };
  fcm: {
    projectId: string;
    clientEmail: string;
    privateKey: string;
  };
  gemini: {
    apiUrl: string;
    apiKey: string;
  };
  adminPhones: string[];
  devRelocateSecret: string;
  billingBabaApi: string;
  /** ASSUMPTION: BB integrations API root, e.g. https://host/api/integrations/v1 */
  billingBabaIntegrationsBaseUrl: string;
  /** Required when BILLING_BABA_FETCH_MOCK is off — relative path for credential exchange */
  billingBabaLinkExchangePath: string;
  billingBabaFetchMock: boolean;
  /** ASSUMPTION: not confirmed by Ishu — relative path on BILLING_BABA_API for entity webhooks */
  billingBabaWebhookEntityPath: string;
  billingBabaWebhookOrdersPath: string;
  billingBabaWebhookMovementPath: string;
  integrationSyncStaleMs: number;
  integrationOutboxPollMs: number;
  integrationNonceCleanupMarginSec: number;
  integrationCredentialsKey: string;
  /** Platform / inbound BB→NW auth; null when integration env vars are unset. */
  integration: IntegrationConfig | null;
}
