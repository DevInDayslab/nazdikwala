import { AppError } from "../utils/errors.js";

export class IntegrationAppError extends AppError {
  readonly code: string;
  readonly retryable: boolean;

  constructor(
    code: string,
    message: string,
    statusCode: number,
    retryable = false,
  ) {
    super(message, statusCode);
    this.name = "IntegrationAppError";
    this.code = code;
    this.retryable = retryable;
  }
}

export const IntegrationErrors = {
  notConfigured: () =>
    new IntegrationAppError(
      "INTEGRATION_NOT_CONFIGURED",
      "Billing Baba integration is not configured",
      503,
    ),
  signatureInvalid: () =>
    new IntegrationAppError(
      "INTEGRATION_SIGNATURE_INVALID",
      "Invalid integration signature",
      401,
    ),
  timestampSkew: () =>
    new IntegrationAppError(
      "INTEGRATION_TIMESTAMP_SKEW",
      "Integration timestamp is outside the allowed window",
      401,
    ),
  nonceReplay: () =>
    new IntegrationAppError(
      "INTEGRATION_NONCE_REPLAY",
      "Integration nonce has already been used",
      409,
    ),
  disconnected: () =>
    new IntegrationAppError(
      "INTEGRATION_DISCONNECTED",
      "Integration is disconnected",
      403,
    ),
  alreadyConnected: () =>
    new IntegrationAppError(
      "INTEGRATION_ALREADY_LINKED",
      "Integration is already linked",
      409,
    ),
  inProgress: () =>
    new IntegrationAppError(
      "INTEGRATION_IN_PROGRESS",
      "Another link completion is in progress",
      409,
    ),
  invalidState: (detail: string) =>
    new IntegrationAppError("INTEGRATION_INVALID_STATE", detail, 409),
  reconnectRequiresRelink: () =>
    new IntegrationAppError(
      "RECONNECT_REQUIRES_RELINK",
      "Ask the Billing Baba account owner for a new pairing challenge, then complete linking using preview, authorize, and link complete.",
      409,
    ),
  integrationNotFound: () =>
    new IntegrationAppError("NOT_FOUND", "Integration not found", 404),
  peerError: (message: string, statusCode: number, retryable: boolean) =>
    new IntegrationAppError("INTEGRATION_PEER_ERROR", message, statusCode, retryable),
  forbiddenOwner: () =>
    new IntegrationAppError(
      "FORBIDDEN",
      "Only the vendor owner can perform this action",
      403,
    ),
  rateLimited: () =>
    new IntegrationAppError(
      "RATE_LIMITED",
      "Too many requests",
      429,
      true,
    ),
  vendorRotateDisabled: () =>
    new IntegrationAppError(
      "BILLING_BABA_VENDOR_ROTATE_DISABLED",
      "Partner credential rotation is not enabled on this environment",
      403,
    ),
  peerUnreachable: () =>
    new IntegrationAppError(
      "BILLING_BABA_PEER_UNREACHABLE",
      "Billing Baba is unreachable",
      503,
      true,
    ),
  peerNotReady: () =>
    new IntegrationAppError(
      "BILLING_BABA_PEER_NOT_READY",
      "Billing Baba integration endpoint is not available yet",
      503,
      false,
    ),
  peerCredentialsRejected: () =>
    new IntegrationAppError(
      "BILLING_BABA_PEER_CREDENTIALS_REJECTED",
      "Billing Baba rejected the partner credentials",
      401,
    ),
};
