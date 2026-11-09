import type { Env } from "../config/env.js";
import { installBillingBabaFetchMock } from "../mocks/billing-baba-fetch-mock.js";
import { signPartnerPayload } from "../utils/partner-hmac.js";
import { integrationError } from "../utils/errors.js";

let bbApiMockInstalled = false;

const BB_TIMEOUT_MS = 30_000;

export type BbLinkVerifyInput = {
  schemaVersion: number;
  linkChallengeId: string;
  challengeCode: string;
  idempotencyKey: string;
};

export type BbLinkCompleteInput = {
  schemaVersion: number;
  linkChallengeId: string;
  nazdikwalaVendorId: string;
  integrationId: string;
  idempotencyKey: string;
};

export type BbLinkCompleteResult = {
  status: string;
  integrationId: string;
  billingBabaBusinessId?: string;
  partnerSecret?: string;
};

type BbErrorBody = {
  error?: { code?: string; message?: string; retryable?: boolean };
};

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
      config.billingBabaIntegrationsBaseUrl ||
        "http://billing-baba.test/api/integrations/v1",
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

function mapBbError(status: number, body: BbErrorBody): never {
  const code = body.error?.code ?? "BILLING_BABA_ERROR";
  const message = body.error?.message ?? "Billing Baba request failed";
  const retryable = body.error?.retryable ?? status >= 500;
  if (status === 401) {
    throw integrationError(message, 401, code);
  }
  if (status === 409) {
    throw integrationError(message, 409, code);
  }
  if (status === 422) {
    throw integrationError(message, 422, code);
  }
  if (status >= 500) {
    throw integrationError(message, 503, code, retryable);
  }
  throw integrationError(message, status, code, retryable);
}

export async function billingBabaVerifyLink(
  config: Env,
  input: BbLinkVerifyInput,
): Promise<{ valid: true; billingBabaBusinessId?: string }> {
  const body = JSON.stringify({
    schema_version: input.schemaVersion,
    link_challenge_id: input.linkChallengeId,
    challenge_code: input.challengeCode,
    idempotency_key: input.idempotencyKey,
  });
  const response = await bbFetch(
    config,
    "/integrations/nazdikwala/link/verify",
    { method: "POST", body },
  );
  const json = (await response.json().catch(() => ({}))) as BbErrorBody & {
    data?: { valid?: boolean; billing_baba_business_id?: string };
  };
  if (!response.ok) {
    mapBbError(response.status, json);
  }
  if (!json.data?.valid) {
    throw integrationError(
      "Invalid or expired link challenge",
      401,
      "INVALID_LINK_CHALLENGE",
    );
  }
  return {
    valid: true,
    billingBabaBusinessId: json.data.billing_baba_business_id,
  };
}

export async function billingBabaCompleteLink(
  config: Env,
  input: BbLinkCompleteInput,
): Promise<BbLinkCompleteResult> {
  const body = JSON.stringify({
    schema_version: input.schemaVersion,
    link_challenge_id: input.linkChallengeId,
    nazdikwala_vendor_id: input.nazdikwalaVendorId,
    integration_id: input.integrationId,
    idempotency_key: input.idempotencyKey,
  });
  const response = await bbFetch(
    config,
    "/integrations/nazdikwala/link/complete",
    { method: "POST", body },
  );
  const json = (await response.json().catch(() => ({}))) as BbErrorBody & {
    data?: {
      status?: string;
      integration_id?: string;
      billing_baba_business_id?: string;
      partner_secret?: string;
    };
  };
  if (!response.ok) {
    mapBbError(response.status, json);
  }
  const data = json.data;
  if (!data?.integration_id || !data.status) {
    throw integrationError(
      "Billing Baba returned an incomplete link response",
      503,
      "BILLING_BABA_INVALID_RESPONSE",
      true,
    );
  }
  return {
    status: data.status,
    integrationId: data.integration_id,
    billingBabaBusinessId: data.billing_baba_business_id,
    partnerSecret: data.partner_secret,
  };
}
