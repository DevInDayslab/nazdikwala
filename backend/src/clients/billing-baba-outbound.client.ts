import type { Env } from "../config/env.js";
import { bbFetch } from "./billing-baba.client.js";
import { integrationError } from "../utils/errors.js";

function assertOutboundConfigured(config: Env, path: string) {
  if (!config.billingBabaFetchMock && (!config.billingBabaApi || !path)) {
    throw integrationError(
      "Billing Baba outbound webhook is not configured",
      503,
      "BB_NOT_CONFIGURED",
      false,
    );
  }
}

export async function billingBabaPostEntityEvent(
  config: Env,
  partner: { integrationId: string; secret: string },
  body: string,
) {
  const path = config.billingBabaWebhookEntityPath;
  assertOutboundConfigured(config, path);
  return bbFetch(config, `/${path}`, { method: "POST", body }, partner);
}

export async function billingBabaPostOrderWebhook(
  config: Env,
  partner: { integrationId: string; secret: string },
  body: string,
) {
  const path = config.billingBabaWebhookOrdersPath;
  assertOutboundConfigured(config, path);
  return bbFetch(config, `/${path}`, { method: "POST", body }, partner);
}

export async function billingBabaPostMovementIntent(
  config: Env,
  partner: { integrationId: string; secret: string },
  body: string,
) {
  const path = config.billingBabaWebhookMovementPath;
  assertOutboundConfigured(config, path);
  return bbFetch(config, `/${path}`, { method: "POST", body }, partner);
}
