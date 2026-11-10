import type { Env } from "../config/env.js";
import { installBillingBabaFetchMock } from "../mocks/billing-baba-fetch-mock.js";
import { signPartnerPayload } from "../utils/partner-hmac.js";
import { integrationError } from "../utils/errors.js";

let bbApiMockInstalled = false;

const BB_TIMEOUT_MS = 30_000;

function bbUrl(config: Env, path: string): string {
  const base = config.billingBabaApi;
  if (!base && !config.billingBabaFetchMock) {
    throw integrationError(
      "Billing Baba API is not configured",
      503,
      "BB_NOT_CONFIGURED",
      false,
    );
  }
  if (!base) {
    return `http://billing-baba.test/api/v1${path.startsWith("/") ? path : `/${path}`}`;
  }
  return `${base}${path.startsWith("/") ? path : `/${path}`}`;
}

export async function bbFetch(
  config: Env,
  path: string,
  init: RequestInit,
  partner?: { integrationId: string; secret: string },
): Promise<Response> {
  if (config.billingBabaFetchMock && !bbApiMockInstalled) {
    globalThis.fetch = installBillingBabaFetchMock(
      config.billingBabaApi || "http://billing-baba.test/api/v1",
    ) as unknown as typeof fetch;
    bbApiMockInstalled = true;
  }
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), BB_TIMEOUT_MS);
  try {
    const headers = new Headers(init.headers);
    headers.set("content-type", "application/json");
    if (partner) {
      const body =
        typeof init.body === "string" ? init.body : String(init.body ?? "");
      const { timestamp, signature, nonce } = signPartnerPayload(
        partner.secret,
        body,
      );
      headers.set("X-Integration-Timestamp", timestamp);
      headers.set("X-Integration-Signature", signature);
      headers.set("X-Integration-Nonce", nonce);
      headers.set("X-Integration-Integration-Id", partner.integrationId);
    }
    return await fetch(bbUrl(config, path), {
      ...init,
      headers,
      signal: controller.signal,
    });
  } catch (error) {
    if (error instanceof Error && error.name === "AbortError") {
      throw integrationError(
        "Billing Baba API request timed out",
        503,
        "BILLING_BABA_TIMEOUT",
        true,
      );
    }
    throw integrationError(
      "Billing Baba API is unreachable",
      503,
      "BILLING_BABA_UNAVAILABLE",
      true,
    );
  } finally {
    clearTimeout(timeout);
  }
}
