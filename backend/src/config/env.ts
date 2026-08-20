export interface Env {
  port: number;
  logLevel: string;
  nodeEnv: string;
  apiEnv: string;
  databaseUrl: string;
  jwtSecret: string;
  jwtAccessTtlSeconds: number;
  jwtRefreshTtlDays: number;
  otpTtlSeconds: number;
  otpDevBypassCode: string;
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
  };
  fcm: {
    projectId: string;
    clientEmail: string;
    privateKey: string;
  };
}
