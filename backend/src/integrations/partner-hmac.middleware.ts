import type { FastifyReply, FastifyRequest } from "fastify";
import { verifyHmacSignature } from "./platform-hmac.js";
import { IntegrationErrors } from "./integration-app-error.js";
import type { BillingBabaIntegrationService } from "./billing-baba-integration.service.js";
import {
  INTEGRATION_HEADER_INTEGRATION_ID,
  INTEGRATION_HEADER_NONCE,
  INTEGRATION_HEADER_SIGNATURE,
  INTEGRATION_HEADER_TIMESTAMP,
  INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS,
} from "../utils/partner-hmac.js";

export {
  INTEGRATION_HEADER_TIMESTAMP,
  INTEGRATION_HEADER_SIGNATURE,
  INTEGRATION_HEADER_INTEGRATION_ID,
  INTEGRATION_HEADER_NONCE,
} from "../utils/partner-hmac.js";

const TIMESTAMP_SKEW_SECONDS = INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS;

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
    const rawBody =
      typeof rawRequest.rawBody === "string" ? rawRequest.rawBody : "";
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
