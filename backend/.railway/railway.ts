import { defineRailway, github, preserve, project, service } from "railway/iac";

// This repo owns only the backend service in the Nazdikwala Railway project.
export const partial = "backend";

export default defineRailway(() => {
  const backend = service("backend", {
    source: github("DevInDayslab/nazdikwala", {
      checkSuites: false,
      rootDirectory: "/backend",
    }),
    build: "bun install",
    preDeploy: "bun run db:migrate",
    start: "bun run start",
    healthcheck: "/health",
    healthcheckTimeout: 100,
    // Sleep breaks Railway deploy healthchecks (/health never answers while asleep).
    deploy: { sleepApplication: false },
    env: {
      API_ENV: preserve(),
      BILLING_BABA_API_BASE_URL: preserve(),
      INTEGRATION_PLATFORM_SECRET: preserve(),
      CORS_ORIGINS: preserve(),
      DATABASE_URL: preserve(),
      GEMINI_API_KEY: preserve(),
      GOOGLE_CLIENT_IDS: preserve(),
      INTEGRATION_SECRET_ENCRYPTION_KEY: preserve(),
      JWT_REFRESH_SECRET: preserve(),
      JWT_SECRET: preserve(),
      MSG91_AUTH_KEY: preserve(),
      BILLING_BABA_INTEGRATION_PLATFORM_SECRET: preserve(), // deprecated
      NAZDIKWALA_INTEGRATION_PLATFORM_SECRET: preserve(), // deprecated
      NODE_ENV: preserve(),
      OBJECT_STORAGE_ACCESS_KEY: preserve(),
      OBJECT_STORAGE_BUCKET: preserve(),
      OBJECT_STORAGE_ENDPOINT: preserve(),
      OBJECT_STORAGE_REGION: preserve(),
      OBJECT_STORAGE_SECRET_KEY: preserve(),
      RAZORPAY_KEY_ID: preserve(),
      RAZORPAY_KEY_SECRET: preserve(),
    },
  });

  return project("Nazdikwala", {
    resources: [backend],
  });
});
