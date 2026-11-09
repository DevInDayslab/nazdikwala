import type { FastifyReply, FastifyRequest } from "fastify";
import { computeIntegrationHmac } from "./integration-crypto.js";
import { verifyHmacSignature } from "./platform-hmac.js";
import { IntegrationErrors } from "./integration-app-error.js";
import type { BillingBabaIntegrationService } from "./billing-baba-integration.service.js";

export const INTEGRATION_HEADER_TIMESTAMP = "x-integration-timestamp";
export const INTEGRATION_HEADER_SIGNATURE = "x-integration-signature";
export const INTEGRATION_HEADER_INTEGRATION_ID = "x-integration-integration-id";
export const INTEGRATION_HEADER_NONCE = "x-integration-nonce";

const TIMESTAMP_SKEW_SECONDS = 300;

type RawBodyRequest = FastifyRequest & {
  rawBody?: Buffer;
  integrationId?: string;
};

function headerValue(value: string | string[] | undefined): string | undefined {
  return Array.isArray(value) ? value[0] : value;
}

function assertTimestampSkew(timestamp: string) {
  const ts = Number.parseInt(timestamp, 10);
  if (!Number.isFinite(ts)) {
    throw IntegrationErrors.timestampSkew();
  }
  const now = Math.floor(Date.now() / 1000);
  if (Math.abs(now - ts) > TIMESTAMP_SKEW_SECONDS) {
    throw IntegrationErrors.timestampSkew();
  }
}

export function createPartnerHmacPreHandler(
  service: BillingBabaIntegrationService,
) {
  return async function partnerHmac(
    request: FastifyRequest,
    _reply: FastifyReply,
  ): Promise<void> {
    const rawRequest = request as RawBodyRequest;
    const rawBody = rawRequest.rawBody?.toString("utf8") ?? "";
    const timestamp = headerValue(request.headers[INTEGRATION_HEADER_TIMESTAMP]);
    const signature = headerValue(request.headers[INTEGRATION_HEADER_SIGNATURE]);
    const integrationId = headerValue(
      request.headers[INTEGRATION_HEADER_INTEGRATION_ID],
    );
    const nonce = headerValue(request.headers[INTEGRATION_HEADER_NONCE]);

    if (!timestamp || !signature || !integrationId || !nonce) {
      throw IntegrationErrors.signatureInvalid();
    }

    assertTimestampSkew(timestamp);
    await service.verifyPartnerRequest(integrationId, nonce);
    const secrets = await service.loadPartnerSecrets(integrationId);
    if (secrets.length === 0) {
      throw IntegrationErrors.disconnected();
    }

    const valid = secrets.some((secret) =>
      verifyHmacSignature(secret, timestamp, rawBody, signature),
    );

    if (!valid) {
      throw IntegrationErrors.signatureInvalid();
    }

    rawRequest.integrationId = integrationId;
  };
}
