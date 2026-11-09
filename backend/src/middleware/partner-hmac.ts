import type { FastifyReply, FastifyRequest } from "fastify";

import type { Env } from "../config/env.js";
import { decryptIntegrationSecret } from "../utils/integration-credentials.js";
import {
  isPartnerCredentialRevoked,
  PARTNER_HMAC_REPLAY_WINDOW_SECONDS,
  partnerSecretGraceActive,
  verifyPartnerSignature,
} from "../utils/partner-hmac.js";
import { integrationError, unauthorized } from "../utils/errors.js";
import type { VendorIntegrationRow } from "../repositories/platform.repository.js";

export type PartnerAuthenticatedRequest = FastifyRequest & {
  integrationId: string;
};

// ASSUMPTION: not confirmed — nonce header name from BB team proposal.
export const PARTNER_NONCE_HEADER = "x-integration-nonce";

function headerValue(
  headers: FastifyRequest["headers"],
  name: string,
): string | undefined {
  const value = headers[name.toLowerCase()];
  if (Array.isArray(value)) {
    return value[0];
  }
  return typeof value === "string" ? value : undefined;
}

async function resolveInboundPartnerSecrets(
  config: Env,
  integration: VendorIntegrationRow,
): Promise<string[]> {
  if (!config.integrationCredentialsKey) {
    return [];
  }
  const aad = integration.integrationId ?? undefined;
  const secrets: string[] = [];
  if (integration.inboundPartnerSecretCiphertext) {
    secrets.push(
      decryptIntegrationSecret(
        integration.inboundPartnerSecretCiphertext,
        config.integrationCredentialsKey,
        aad ? { aad } : undefined,
      ),
    );
  }
  if (
    integration.inboundPartnerSecretPreviousCiphertext &&
    partnerSecretGraceActive(integration.inboundPartnerSecretRotatedAt)
  ) {
    secrets.push(
      decryptIntegrationSecret(
        integration.inboundPartnerSecretPreviousCiphertext,
        config.integrationCredentialsKey,
        aad ? { aad } : undefined,
      ),
    );
  }
  return secrets;
}

export function createPartnerHmacPreHandler(config: Env) {
  return async (request: FastifyRequest, _reply: FastifyReply) => {
    const integrationId = headerValue(
      request.headers,
      "x-integration-integration-id",
    );
    const timestamp = headerValue(request.headers, "x-integration-timestamp");
    const signature =
      headerValue(request.headers, "x-integration-signature") ??
      headerValue(request.headers, "x-nazdikwala-signature");
    const nonce = headerValue(request.headers, PARTNER_NONCE_HEADER);

    if (!integrationId || !timestamp || !signature || !nonce) {
      throw integrationError(
        "Missing partner authentication headers",
        401,
        "INTEGRATION_SIGNATURE_INVALID",
      );
    }

    const row = await request.server.repos!.integration.findByIntegrationId(
      integrationId,
    );
    if (!row || row.status !== "CONNECTED") {
      throw integrationError(
        "Unknown integration",
        401,
        "INTEGRATION_UNKNOWN",
      );
    }

    if (
      isPartnerCredentialRevoked(
        row.inboundPartnerSecretRevokedAt,
        row.inboundPartnerSecretRotatedAt,
      )
    ) {
      throw integrationError(
        "Partner inbound credentials are revoked",
        401,
        "INTEGRATION_CREDENTIAL_REVOKED",
      );
    }

    const secrets = await resolveInboundPartnerSecrets(config, row);
    if (secrets.length === 0) {
      throw unauthorized("Partner credentials are not configured");
    }

    const rawBody =
      typeof request.rawBody === "string"
        ? request.rawBody
        : request.body != null
          ? JSON.stringify(request.body)
          : "";

    let verified = false;
    for (const secret of secrets) {
      const result = verifyPartnerSignature(
        secret,
        rawBody,
        timestamp,
        signature,
        { nonce },
      );
      if (result === "valid") {
        verified = true;
        break;
      }
      if (result === "expired") {
        throw integrationError(
          "Partner request timestamp outside replay window",
          401,
          "INTEGRATION_TIMESTAMP_EXPIRED",
        );
      }
    }

    if (!verified) {
      throw integrationError(
        "Invalid partner signature",
        401,
        "INTEGRATION_SIGNATURE_INVALID",
      );
    }

    const expiresAt = new Date(
      Date.now() + PARTNER_HMAC_REPLAY_WINDOW_SECONDS * 1000,
    );
    const recorded = await request.server.repos!.integration.recordPartnerNonce(
      integrationId,
      nonce,
      expiresAt,
    );
    if (!recorded) {
      throw integrationError(
        "Partner nonce already used",
        401,
        "INTEGRATION_NONCE_REPLAY",
      );
    }

    (request as PartnerAuthenticatedRequest).integrationId = integrationId;
  };
}
