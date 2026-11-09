import type { Env } from "../config/env.js";
import { IntegrationError, integrationError } from "../utils/errors.js";
import { installBillingBabaFetchMock } from "../mocks/billing-baba-fetch-mock.js";

/** BB team: POST /api/integrations/v1/link/verify */
export const BB_LINK_VERIFY_PATH = "/link/verify";

const BB_TIMEOUT_MS = 30_000;

let mockInstalled = false;

export type BbLinkVerifyResult = {
  authorizationCode: string;
  billingBabaBusinessId?: string;
};

export type BbCredentialExchangeInput = {
  authorizationCode: string;
  integrationId: string;
  nazdikwalaVendorId: string;
  inboundPartnerSecret: string;
  idempotencyKey: string;
};

export type BbCredentialExchangeResult = {
  status: string;
  integrationId: string;
  outboundPartnerSecret: string;
  billingBabaBusinessId?: string;
};

type BbErrorBody = {
  error?: { code?: string; message?: string; retryable?: boolean };
};

function assertLinkClientConfigured(config: Env): void {
  if (config.billingBabaFetchMock) {
    if (!mockInstalled) {
      globalThis.fetch = installBillingBabaFetchMock(
        config.billingBabaIntegrationsBaseUrl ||
          "http://billing-baba.test/api/integrations/v1",
      ) as unknown as typeof fetch;
      mockInstalled = true;
    }
    return;
  }
  if (!config.billingBabaIntegrationsBaseUrl) {
    throw integrationError(
      "Billing Baba integrations API is not configured",
      503,
      "BB_NOT_CONFIGURED",
      false,
    );
  }
  if (!config.billingBabaLinkExchangePath) {
    throw integrationError(
      "Billing Baba link exchange path is not configured",
      503,
      "BB_NOT_CONFIGURED",
      false,
    );
  }
}

function integrationsUrl(config: Env, path: string): string {
  assertLinkClientConfigured(config);
  const base = config.billingBabaIntegrationsBaseUrl;
  const normalizedPath = path.startsWith("/") ? path : `/${path}`;
  return `${base}${normalizedPath}`;
}

async function postJson(
  config: Env,
  path: string,
  body: Record<string, unknown>,
): Promise<Response> {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), BB_TIMEOUT_MS);
  try {
    const response = await fetch(integrationsUrl(config, path), {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(body),
      signal: controller.signal,
    });
    return response;
  } catch (error) {
    if (error instanceof IntegrationError) {
      throw error;
    }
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
  if (status >= 500) {
    throw integrationError(message, 503, code, retryable);
  }
  throw integrationError(message, status, code, retryable);
}

export class BillingBabaLinkClient {
  constructor(private readonly config: Env) {}

  async verifyLink(challengeId: string, challenge: string): Promise<BbLinkVerifyResult> {
    // ASSUMPTION: not confirmed — verify call is unauthenticated today.
    const response = await postJson(this.config, BB_LINK_VERIFY_PATH, {
      challenge_id: challengeId,
      challenge,
    });
    const json = (await response.json().catch(() => ({}))) as BbErrorBody & {
      authorization_code?: string;
      data?: { authorization_code?: string; billing_baba_business_id?: string };
    };
    if (!response.ok) {
      mapBbError(response.status, json);
    }
    const authorizationCode =
      json.authorization_code ?? json.data?.authorization_code;
    if (!authorizationCode) {
      throw integrationError(
        "Billing Baba did not return an authorization code",
        503,
        "BILLING_BABA_INVALID_RESPONSE",
        true,
      );
    }
    return {
      authorizationCode,
      billingBabaBusinessId: json.data?.billing_baba_business_id,
    };
  }

  async exchangeCredentials(
    input: BbCredentialExchangeInput,
  ): Promise<BbCredentialExchangeResult> {
    const rawPath =
      this.config.billingBabaLinkExchangePath || "link/exchange";
    const exchangePath = rawPath.startsWith("/") ? rawPath : `/${rawPath}`;
    // ASSUMPTION: exchange payload shape not confirmed in frozen contract.
    const response = await postJson(this.config, exchangePath, {
      authorization_code: input.authorizationCode,
      integration_id: input.integrationId,
      nazdikwala_vendor_id: input.nazdikwalaVendorId,
      inbound_partner_secret: input.inboundPartnerSecret,
      idempotency_key: input.idempotencyKey,
    });
    const json = (await response.json().catch(() => ({}))) as BbErrorBody & {
      data?: {
        status?: string;
        integration_id?: string;
        outbound_partner_secret?: string;
        billing_baba_business_id?: string;
      };
    };
    if (!response.ok) {
      mapBbError(response.status, json);
    }
    const data = json.data;
    if (
      !data?.integration_id ||
      !data.status ||
      !data.outbound_partner_secret
    ) {
      throw integrationError(
        "Billing Baba returned an incomplete credential exchange response",
        503,
        "BILLING_BABA_INVALID_RESPONSE",
        true,
      );
    }
    return {
      status: data.status,
      integrationId: data.integration_id,
      outboundPartnerSecret: data.outbound_partner_secret,
      billingBabaBusinessId: data.billing_baba_business_id,
    };
  }
}
