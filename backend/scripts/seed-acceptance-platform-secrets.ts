import { eq } from "drizzle-orm";
import { loadIntegrationConfig } from "../src/config/integration.config.js";
import { getDb } from "../src/db/index.js";
import { integrationPlatformSecrets } from "../src/db/schema/integration-platform.js";
import { PlatformSecretService } from "../src/integrations/platform-secret.service.js";

const cfg = loadIntegrationConfig(process.env);
if (!cfg) {
  throw new Error("Integration env not configured");
}
const outbound = process.env.NAZDIKWALA_INTEGRATION_PLATFORM_SECRET;
if (!outbound) {
  throw new Error("NAZDIKWALA_INTEGRATION_PLATFORM_SECRET required");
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
await platform.seedOutboundToBillingBabaPlatformSecret(outbound);
console.log("acceptance platform secrets ready");
process.exit(0);
