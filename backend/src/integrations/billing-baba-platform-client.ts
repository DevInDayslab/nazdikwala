import type { IntegrationConfig } from "../config/integration.config.js";
import { computeIntegrationHmac } from "./integration-crypto.js";
import { PlatformSecretService } from "./platform-secret.service.js";

export async function signBillingBabaPlatformRequest(
  integration: IntegrationConfig,
  databaseUrl: string,
  body: unknown,
): Promise<{ headers: Record<string, string>; payload: string }> {
  const platform = new PlatformSecretService(integration, databaseUrl);
  const secret = await platform.getPrimaryOutboundToBillingBabaSecret();
  const payload = JSON.stringify(body);
  const timestamp = String(Math.floor(Date.now() / 1000));
  const signature = computeIntegrationHmac(secret, timestamp, payload);
  return {
    payload,
    headers: {
      "content-type": "application/json",
      "x-integration-timestamp": timestamp,
      "x-integration-signature": signature,
    },
  };
}
