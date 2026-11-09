import { createHmac, randomUUID, timingSafeEqual } from "node:crypto";

export const PARTNER_HMAC_REPLAY_WINDOW_SECONDS = 300;
export const PARTNER_SECRET_GRACE_MS = 24 * 60 * 60 * 1000;

// ASSUMPTION: not confirmed in frozen contract — nonce included in signed canonical string.
export function buildSignedPayload(
  timestamp: string,
  rawBody: string,
  nonce?: string,
): string {
  if (nonce) {
    return `${timestamp}.${nonce}.${rawBody}`;
  }
  return `${timestamp}.${rawBody}`;
}

export function signPartnerPayload(
  secret: string,
  rawBody: string,
  options?: { timestamp?: string; nonce?: string },
): { timestamp: string; signature: string; nonce: string } {
  const ts = options?.timestamp ?? String(Math.floor(Date.now() / 1000));
  const nonce = options?.nonce ?? randomUUID();
  const signature = createHmac("sha256", secret)
    .update(buildSignedPayload(ts, rawBody, nonce))
    .digest("hex");
  return { timestamp: ts, signature, nonce };
}

export function verifyPartnerSignature(
  secret: string,
  rawBody: string,
  timestamp: string,
  signatureHex: string,
  options?: { nonce?: string; nowMs?: number },
): "valid" | "invalid" | "expired" {
  const nowMs = options?.nowMs ?? Date.now();
  const ts = Number.parseInt(timestamp, 10);
  if (!Number.isFinite(ts)) {
    return "invalid";
  }
  const skewSeconds = Math.abs(nowMs / 1000 - ts);
  if (skewSeconds > PARTNER_HMAC_REPLAY_WINDOW_SECONDS) {
    return "expired";
  }
  const expected = createHmac("sha256", secret)
    .update(buildSignedPayload(timestamp, rawBody, options?.nonce))
    .digest("hex");
  const provided = Buffer.from(signatureHex, "hex");
  const expectedBuf = Buffer.from(expected, "hex");
  if (provided.length !== expectedBuf.length) {
    return "invalid";
  }
  if (!timingSafeEqual(provided, expectedBuf)) {
    return "invalid";
  }
  return "valid";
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
