import { IntegrationAppError } from "./integration-app-error.js";

const PEER_LINK_ERRORS: Record<
  string,
  { code: string; status: number; publicMessage: string; retryable?: boolean }
> = {
  CHALLENGE_EXPIRED: {
    code: "LINK_CHALLENGE_EXPIRED",
    status: 401,
    publicMessage: "Link challenge has expired",
  },
  CHALLENGE_LOCKED: {
    code: "LINK_CHALLENGE_LOCKED",
    status: 409,
    publicMessage: "Too many failed attempts",
    retryable: false,
  },
  CHALLENGE_INVALID: {
    code: "LINK_CHALLENGE_INVALID",
    status: 401,
    publicMessage: "Invalid link challenge or code",
  },
  AUTHORIZATION_CODE_EXPIRED: {
    code: "LINK_AUTHORIZATION_EXPIRED",
    status: 401,
    publicMessage: "Authorization code has expired",
  },
  AUTHORIZATION_CODE_INVALID: {
    code: "LINK_AUTHORIZATION_INVALID",
    status: 401,
    publicMessage: "Invalid authorization code",
  },
  INTEGRATION_SIGNATURE_INVALID: {
    code: "INTEGRATION_SIGNATURE_INVALID",
    status: 401,
    publicMessage: "Platform authentication failed",
  },
  INTEGRATION_TIMESTAMP_SKEW: {
    code: "INTEGRATION_TIMESTAMP_SKEW",
    status: 401,
    publicMessage: "Request timestamp is outside the allowed window",
  },
  INTEGRATION_NONCE_REPLAY: {
    code: "INTEGRATION_NONCE_REPLAY",
    status: 409,
    publicMessage: "Request nonce has already been used",
  },
};

export function mapBillingBabaLinkPeerError(
  peerCode: string,
  peerMessage: string,
  httpStatus: number,
  retryable: boolean,
): IntegrationAppError {
  const mapped = PEER_LINK_ERRORS[peerCode];
  if (mapped) {
    return new IntegrationAppError(
      mapped.code,
      mapped.publicMessage,
      mapped.status,
      mapped.retryable ?? retryable,
    );
  }
  return new IntegrationAppError(
    "INTEGRATION_PEER_ERROR",
    "Billing Baba link request failed",
    httpStatus >= 400 && httpStatus < 600 ? httpStatus : 502,
    retryable,
  );
}
