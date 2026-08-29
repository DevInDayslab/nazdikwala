import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";

const ROOT = join(import.meta.dir, "..");

function envStatus(path: string, keys: string[]) {
  console.log(`=== ${path} ===`);
  if (!existsSync(path)) {
    console.log("MISSING FILE");
    return;
  }
  const data: Record<string, string> = {};
  for (const line of readFileSync(path, "utf8").split(/\r?\n/)) {
    const match = line.match(/^\s*([A-Za-z0-9_]+)\s*=\s*(.*)$/);
    if (match) data[match[1]] = match[2].trim().replace(/^"|"$/g, "");
  }
  for (const key of keys) {
    if (!(key in data)) {
      console.log(`${key}: NOT IN FILE`);
      continue;
    }
    const value = data[key];
    let status = "SET";
    if (!value) status = "EMPTY";
    else if (/change-me|placeholder|REPLACE|your_|dev-change/i.test(value)) {
      status = "PLACEHOLDER";
    }
    console.log(`${key}: ${status}`);
  }
}

function jsonStatus(path: string, keys: string[]) {
  console.log(`--- ${path} ---`);
  if (!existsSync(path)) {
    console.log("MISSING FILE");
    return;
  }
  const data = JSON.parse(readFileSync(path, "utf8")) as Record<string, unknown>;
  for (const key of keys) {
    if (!(key in data)) console.log(`${key}: NOT IN FILE`);
    else if (String(data[key] ?? "").trim() === "") console.log(`${key}: EMPTY`);
    else console.log(`${key}: SET`);
  }
}

const backendKeys = [
  "PORT", "LOG_LEVEL", "NODE_ENV", "API_ENV", "DATABASE_URL",
  "OBJECT_STORAGE_ENDPOINT", "OBJECT_STORAGE_BUCKET", "OBJECT_STORAGE_REGION",
  "OBJECT_STORAGE_ACCESS_KEY", "OBJECT_STORAGE_SECRET_KEY",
  "RAZORPAY_KEY_ID", "RAZORPAY_KEY_SECRET", "RAZORPAY_WEBHOOK_SECRET",
  "WHATSAPP_API_URL", "WHATSAPP_ACCESS_TOKEN", "WHATSAPP_PHONE_NUMBER_ID",
  "WHATSAPP_BUSINESS_ACCOUNT_ID", "WHATSAPP_WEBHOOK_SECRET",
  "WHATSAPP_WEBHOOK_VERIFY_TOKEN", "ADMIN_PHONES", "DEV_RELOCATE_SECRET",
  "FCM_PROJECT_ID", "FCM_CLIENT_EMAIL", "FCM_PRIVATE_KEY",
  "JWT_SECRET", "JWT_REFRESH_SECRET", "MSG91_AUTH_KEY", "DEV_OTP_CODE",
  "JWT_ACCESS_TTL_SECONDS", "JWT_REFRESH_TTL_DAYS", "CORS_ORIGINS",
];

envStatus(join(ROOT, "backend", ".env"), backendKeys);
console.log();
envStatus(join(ROOT, "apps", "customer-app", ".env"), [
  "MSG91_WIDGET_ID", "MSG91_WIDGET_AUTH_TOKEN", "API_BASE_URL",
]);
console.log();
for (const [label, rel] of [
  ["customer google-services.json", "apps/customer-app/android/app/google-services.json"],
  ["vendor google-services.json", "apps/vendor-app/android/app/google-services.json"],
  ["customer iOS plist", "apps/customer-app/ios/Runner/GoogleService-Info.plist"],
  ["vendor iOS plist", "apps/vendor-app/ios/Runner/GoogleService-Info.plist"],
  ["admin .env", "apps/admin-panel/.env"],
  ["admin .env.local", "apps/admin-panel/.env.local"],
] as const) {
  const path = join(ROOT, rel);
  console.log(`${label}: ${existsSync(path) ? "PRESENT" : "MISSING"}`);
}
console.log();
jsonStatus(join(ROOT, "apps/customer-app/assets/config/device.json"), ["API_BASE_URL"]);
jsonStatus(join(ROOT, "apps/vendor-app/assets/config/device.json"), ["API_BASE_URL"]);
jsonStatus(join(ROOT, "apps/vendor-app/assets/config/msg91.json"), [
  "MSG91_WIDGET_ID", "MSG91_WIDGET_AUTH_TOKEN",
]);
const custMsg91 = join(ROOT, "apps/customer-app/assets/config/msg91.json");
if (existsSync(custMsg91)) {
  jsonStatus(custMsg91, ["MSG91_WIDGET_ID", "MSG91_WIDGET_AUTH_TOKEN"]);
} else {
  console.log("customer assets/config/msg91.json: MISSING (customer uses .env)");
}
