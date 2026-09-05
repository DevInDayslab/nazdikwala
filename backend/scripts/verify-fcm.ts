import { getConfig } from "../src/config/index.js";
import { FcmService } from "../src/services/fcm.service.js";

const config = getConfig();

function mask(value: string) {
  if (!value) return "(missing)";
  if (value.length <= 8) return "(set)";
  return `${value.slice(0, 6)}…${value.slice(-4)} (${value.length} chars)`;
}

async function main() {
  console.info("FCM configuration check");
  console.info(`  FCM_PROJECT_ID: ${mask(config.fcm.projectId)}`);
  console.info(`  FCM_CLIENT_EMAIL: ${mask(config.fcm.clientEmail)}`);
  console.info(
    `  FCM_PRIVATE_KEY: ${
      config.fcm.privateKey.includes("BEGIN PRIVATE KEY")
        ? "set (PEM format)"
        : mask(config.fcm.privateKey)
    }`,
  );

  const fcm = new FcmService(config);
  if (!fcm.isConfigured()) {
    console.error(
      "\nFCM is not configured. Add FCM_PROJECT_ID, FCM_CLIENT_EMAIL, and FCM_PRIVATE_KEY to backend/.env",
    );
    process.exit(1);
  }

  try {
    const result = await fcm.sendToTokens({
      tokens: ["invalid-token-for-smoke-test"],
      title: "FCM smoke test",
      body: "This token is intentionally invalid.",
      data: { screen: "home" },
    });
    console.info(
      `\nFCM OAuth succeeded. Send attempt result: sent=${result.sent}, failed=${result.failed}`,
    );
    console.info("Backend can authenticate with Firebase. Push delivery will work once devices register tokens.");
    process.exit(0);
  } catch (error) {
    console.error("\nFCM authentication failed:");
    console.error(error instanceof Error ? error.message : error);
    process.exit(1);
  }
}

main();
