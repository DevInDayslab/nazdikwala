import crypto, { randomUUID } from "node:crypto";

/** BB implemented: HMAC-SHA256 lowercase hex over `${unix_seconds}.${raw_utf8_body}`. ASSUMPTION: not confirmed by Ishu. */
export const INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS = 300;

export const PARTNER_HMAC_REPLAY_WINDOW_SECONDS =
  INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS;
export const PARTNER_SECRET_GRACE_MS = 24 * 60 * 60 * 1000;

export const INTEGRATION_HEADER_TIMESTAMP = "x-integration-timestamp";
export const INTEGRATION_HEADER_SIGNATURE = "x-integration-signature";
export const INTEGRATION_HEADER_INTEGRATION_ID = "x-integration-integration-id";
export const INTEGRATION_HEADER_NONCE = "x-integration-nonce";

export function buildIntegrationHmacPayload(
  timestamp: string,
  rawBody: string,
): string {
  return `${timestamp}.${rawBody}`;
}

/** @deprecated use buildIntegrationHmacPayload */
export function buildSignedPayload(timestamp: string, rawBody: string): string {
  return buildIntegrationHmacPayload(timestamp, rawBody);
}

export function computeIntegrationHmac(
  secret: string,
  timestamp: string,
  rawBody: string,
): string {
  return crypto
    .createHmac("sha256", secret)
    .update(buildIntegrationHmacPayload(timestamp, rawBody))
    .digest("hex");
}

/** Alias for call sites that prefer shorter names. */
export const computeHmac = computeIntegrationHmac;

export type IntegrationHmacVerifyResult = "valid" | "invalid" | "expired";

export function verifyIntegrationHmac(
  secret: string,
  rawBody: string,
  timestamp: string,
  signatureHex: string,
  options?: { nowMs?: number; skewSeconds?: number },
): IntegrationHmacVerifyResult {
  const skewSeconds =
    options?.skewSeconds ?? INTEGRATION_HMAC_TIMESTAMP_SKEW_SECONDS;
  const nowMs = options?.nowMs ?? Date.now();
  const ts = Number.parseInt(timestamp, 10);
  if (!Number.isFinite(ts)) {
    return "invalid";
  }
  if (Math.abs(nowMs / 1000 - ts) > skewSeconds) {
    return "expired";
  }
  const normalized = signatureHex.trim().toLowerCase();
  if (!/^[0-9a-f]+$/.test(normalized) || normalized.length % 2 !== 0) {
    return "invalid";
  }
  const expected = computeIntegrationHmac(secret, timestamp, rawBody);
  try {
    const provided = Buffer.from(normalized, "hex");
    const expectedBuf = Buffer.from(expected, "hex");
    if (provided.length !== expectedBuf.length) {
      return "invalid";
    }
    if (!crypto.timingSafeEqual(provided, expectedBuf)) {
      return "invalid";
    }
    return "valid";
  } catch {
    return "invalid";
  }
}

export const verifyHmac = verifyIntegrationHmac;

export function signPartnerPayload(
  secret: string,
  rawBody: string,
  options?: { timestamp?: string; nonce?: string },
): { timestamp: string; signature: string; nonce: string } {
  const ts = options?.timestamp ?? String(Math.floor(Date.now() / 1000));
  const nonce = options?.nonce ?? randomUUID();
  const signature = computeIntegrationHmac(secret, ts, rawBody);
  return { timestamp: ts, signature, nonce };
}

export function verifyPartnerSignature(
  secret: string,
  rawBody: string,
  timestamp: string,
  signatureHex: string,
  options?: { nowMs?: number },
): "valid" | "invalid" | "expired" {
  return verifyIntegrationHmac(secret, rawBody, timestamp, signatureHex, {
    nowMs: options?.nowMs,
    skewSeconds: PARTNER_HMAC_REPLAY_WINDOW_SECONDS,
  });
}

export function partnerSecretGraceActive(rotatedAt: Date | null): boolean {
  if (!rotatedAt) {
    return false;
  }
  return Date.now() - rotatedAt.getTime() < PARTNER_SECRET_GRACE_MS;
}

export function isPartnerCredentialRevoked(
  revokedAt: Date | null,
  rotatedAt: Date | null,
): boolean {
  if (!revokedAt) {
    return false;
  }
  if (!rotatedAt) {
    return true;
  }
  return !partnerSecretGraceActive(rotatedAt);
}
