import type { FastifyReply, FastifyRequest } from "fastify";
import type { Env } from "../config/env.js";
import {
  integrationNotConfigured,
  integrationSignatureInvalid,
  integrationTimestampSkew,
} from "./integration-errors.js";
import { verifyPlatformHmacWithSecrets } from "./platform-hmac.js";
import { PlatformSecretService } from "./platform-secret.service.js";

export {
  INTEGRATION_HEADER_TIMESTAMP,
  INTEGRATION_HEADER_SIGNATURE,
} from "../utils/partner-hmac.js";
import {
  INTEGRATION_HEADER_SIGNATURE,
  INTEGRATION_HEADER_TIMESTAMP,
} from "../utils/partner-hmac.js";

function mapIntegrationHmacError(error: unknown): never {
  if (!(error instanceof Error)) {
    throw integrationSignatureInvalid();
  }
  switch (error.message) {
    case "INTEGRATION_SIGNATURE_INVALID":
      throw integrationSignatureInvalid();
    case "INTEGRATION_TIMESTAMP_SKEW":
      throw integrationTimestampSkew();
    case "INTEGRATION_NOT_CONFIGURED":
      throw integrationNotConfigured();
    default:
      throw integrationSignatureInvalid();
  }
}

export function createPlatformHmacPreHandler(config: Env) {
  return async function platformHmac(
    request: FastifyRequest,
    _reply: FastifyReply,
  ): Promise<void> {
    const integration = config.integration;
    if (!integration) {
      throw integrationNotConfigured();
    }
    const rawBody = request.rawBody ?? "";
    const timestamp = request.headers[INTEGRATION_HEADER_TIMESTAMP];
    const signatureHeader = request.headers[INTEGRATION_HEADER_SIGNATURE];
    const timestampStr = Array.isArray(timestamp) ? timestamp[0] : timestamp;
    const signatureStr = Array.isArray(signatureHeader)
      ? signatureHeader[0]
      : signatureHeader;

    const platformSecrets = new PlatformSecretService(
      integration,
      config.databaseUrl,
    );
    try {
      await platformSecrets.ensureInboundBootstrapped();
      const secrets = await platformSecrets.getInboundBillingBabaVerificationSecrets();
      verifyPlatformHmacWithSecrets(
        secrets,
        rawBody,
        timestampStr,
        signatureStr,
      );
    } catch (error) {
      mapIntegrationHmacError(error);
    }
  };
}
