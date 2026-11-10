/**
 * Non-destructive inbound platform secret bootstrap for Billing Baba ↔ Nazdikwala HMAC.
 */
import { loadIntegrationConfig } from "../src/config/integration.config.js";
import { getDb } from "../src/db/index.js";
import { PlatformSecretService } from "../src/integrations/platform-secret.service.js";

const cfg = loadIntegrationConfig(process.env);
if (!cfg) {
  console.error("Integration env not configured");
  process.exit(1);
}
const dbUrl = process.env.DATABASE_URL;
if (!dbUrl) {
  console.error("DATABASE_URL required");
  process.exit(1);
}

const platform = new PlatformSecretService(cfg, dbUrl);
await platform.ensureInboundBootstrapped();
console.log("Nazdikwala integration platform bootstrap OK");
