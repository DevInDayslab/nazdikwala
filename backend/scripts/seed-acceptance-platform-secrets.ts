/**
 * Optional: seeds inbound platform DB row for rotation acceptance tests.
 * Outbound signing uses INTEGRATION_PLATFORM_SECRET from env (no DB required).
 */
import { eq } from "drizzle-orm";
import { resolveIntegrationPlatformSecret } from "../src/config/integration-platform-secret.js";
import { loadIntegrationConfig } from "../src/config/integration.config.js";
import { getDb } from "../src/db/index.js";
import { integrationPlatformSecrets } from "../src/db/schema/integration-platform.js";
import { PlatformSecretService } from "../src/integrations/platform-secret.service.js";

const cfg = loadIntegrationConfig(process.env);
if (!cfg) {
  throw new Error("Integration env not configured");
}
if (!resolveIntegrationPlatformSecret(process.env)) {
  throw new Error("INTEGRATION_PLATFORM_SECRET required");
}
const db = getDb(process.env.DATABASE_URL!);
if (!db) {
  throw new Error("DATABASE_URL required");
}
await db
  .delete(integrationPlatformSecrets)
  .where(eq(integrationPlatformSecrets.counterpart, "billing_baba"));

const platform = new PlatformSecretService(cfg, process.env.DATABASE_URL!);
await platform.ensureInboundBootstrapped();
console.log("acceptance platform secrets ready (inbound DB row optional)");
process.exit(0);
