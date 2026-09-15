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
  visualSearch: {
    apiUrl: string;
    apiKey: string;
  };
  imageEnhance: {
    apiUrl: string;
    apiKey: string;
  };
  adminPhones: string[];
  devRelocateSecret: string;
}
