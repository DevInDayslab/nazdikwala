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
  /** Apple bundle IDs allowed as Apple identity token audiences (iOS app). */
  appleClientIds: string[];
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
  /** Apple in-app purchase (App Store Server API) for iOS Premium. */
  appleIap: {
    issuerId: string;
    keyId: string;
    /** Contents of the .p8 key; literal "\\n" sequences are accepted. */
    privateKey: string;
    bundleId: string;
    productId: string;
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
  billingBabaWebhookOrdersPath: string;
  billingBabaWebhookMovementPath: string;
  integrationOutboxPeerNotReadyBackoffMs: number;
  integrationOutboxPeerNotReadyMaxAttempts: number;
  integrationSyncStaleMs: number;
  integrationOutboxPollMs: number;
  /** Max per-attempt outbox retry delay cap (ms); default 60000 */
  integrationOutboxBackoffMaxMs: number;
  /** After create, sweep orders missing outbox/mapping if older than this (ms) */
  integrationOrderOutboxGraceMs: number;
  integrationNonceCleanupMarginSec: number;
  integrationCredentialsKey: string;
  /** Vendor JWT partner credential rotate (NW-INT-012); default off in production. */
  billingBabaVendorRotateEnabled: boolean;
  /** Platform / inbound BB→NW auth; null when integration env vars are unset. */
  integration: IntegrationConfig | null;
}
