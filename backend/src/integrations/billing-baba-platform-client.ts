import type { IntegrationConfig } from "../config/integration.config.js";
import { computeIntegrationHmac } from "./integration-hmac.js";

export async function signBillingBabaPlatformRequest(
  integration: IntegrationConfig,
  body: unknown,
): Promise<{ headers: Record<string, string>; payload: string }> {
  const secret = integration.platformSecret;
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
