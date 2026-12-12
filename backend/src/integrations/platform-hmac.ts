import {
  INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS,
  verifyIntegrationHmac,
} from "../utils/partner-hmac.js";

const TIMESTAMP_SKEW_SECONDS = INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS;

export function verifyHmacSignature(
  secret: string,
  timestamp: string,
  rawBody: string,
  signature: string,
): boolean {
  return (
    verifyIntegrationHmac(secret, rawBody, timestamp, signature, {
      skewSeconds: TIMESTAMP_SKEW_SECONDS,
    }) === "valid"
  );
}

function assertTimestampSkew(timestamp: string): void {
  const parsed = Number.parseInt(timestamp, 10);
  if (!Number.isFinite(parsed)) {
    throw new Error("INTEGRATION_TIMESTAMP_SKEW");
  }
  const now = Math.floor(Date.now() / 1000);
  if (Math.abs(now - parsed) > TIMESTAMP_SKEW_SECONDS) {
    throw new Error("INTEGRATION_TIMESTAMP_SKEW");
  }
}

export function verifyPlatformHmacWithSecrets(
  secrets: string[],
  rawBody: string,
  timestamp: string | undefined,
  signature: string | undefined,
): void {
  if (!timestamp || !signature) {
    throw new Error("INTEGRATION_SIGNATURE_INVALID");
  }
  assertTimestampSkew(timestamp);
  if (secrets.length === 0) {
    throw new Error("INTEGRATION_NOT_CONFIGURED");
  }
  const valid = secrets.some((secret) =>
    verifyHmacSignature(secret, timestamp, rawBody, signature),
  );
  if (!valid) {
    throw new Error("INTEGRATION_SIGNATURE_INVALID");
  }
}
