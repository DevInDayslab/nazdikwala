import { SignJWT, decodeJwt, importPKCS8 } from "jose";

import type { Env } from "../config/env.js";

/**
 * Apple App Store Server API helpers for iOS Premium.
 *
 * We never trust a transaction id from the app or a notification payload on
 * its own: the server asks Apple for the transaction with our own API key and
 * reads the answer, which arrives over TLS directly from Apple.
 */

const PRODUCTION_HOST = "https://api.storekit.itunes.apple.com";
const SANDBOX_HOST = "https://api.storekit-sandbox.itunes.apple.com";

export type AppleIapConfig = Env["appleIap"];

export type AppleTransaction = {
  transactionId: string;
  originalTransactionId: string;
  productId: string;
  bundleId: string;
  /** Subscription period end. */
  expiresAt: Date | null;
  purchasedAt: Date | null;
  /** Set when Apple refunded or revoked the purchase. */
  revokedAt: Date | null;
  environment: "Production" | "Sandbox" | string;
};

export function isAppleIapConfigured(config: AppleIapConfig) {
  return Boolean(
    config.issuerId && config.keyId && config.privateKey && config.bundleId,
  );
}

async function apiToken(config: AppleIapConfig) {
  const key = await importPKCS8(config.privateKey, "ES256");
  return new SignJWT({ bid: config.bundleId })
    .setProtectedHeader({ alg: "ES256", kid: config.keyId, typ: "JWT" })
    .setIssuer(config.issuerId)
    .setIssuedAt()
    .setExpirationTime("20m")
    .setAudience("appstoreconnect-v1")
    .sign(key);
}

function ms(value: unknown) {
  return typeof value === "number" ? new Date(value) : null;
}

/** Reads the claims of a JWS that Apple sent back from its own API. */
export function readAppleTransaction(signed: string): AppleTransaction {
  const claims = decodeJwt(signed) as Record<string, unknown>;
  return {
    transactionId: String(claims.transactionId ?? ""),
    originalTransactionId: String(claims.originalTransactionId ?? ""),
    productId: String(claims.productId ?? ""),
    bundleId: String(claims.bundleId ?? ""),
    expiresAt: ms(claims.expiresDate),
    purchasedAt: ms(claims.purchaseDate),
    revokedAt: ms(claims.revocationDate),
    environment: String(claims.environment ?? ""),
  };
}

async function fetchFrom(
  host: string,
  token: string,
  transactionId: string,
): Promise<{ status: number; body: { signedTransactionInfo?: string } | null }> {
  const response = await fetch(
    `${host}/inApps/v1/transactions/${encodeURIComponent(transactionId)}`,
    { headers: { Authorization: `Bearer ${token}` } },
  );
  const body = response.ok
    ? ((await response.json()) as { signedTransactionInfo?: string })
    : null;
  return { status: response.status, body };
}

/**
 * Looks a transaction up with Apple. Production is tried first; App Review
 * and TestFlight purchases live in the sandbox, so a 404 falls back to it.
 */
export async function fetchAppleTransaction(
  config: AppleIapConfig,
  transactionId: string,
): Promise<AppleTransaction | null> {
  const token = await apiToken(config);
  let result = await fetchFrom(PRODUCTION_HOST, token, transactionId);
  // Until an app has been released, production answers 401 instead of 404.
  if (result.status === 404 || result.status === 401) {
    result = await fetchFrom(SANDBOX_HOST, token, transactionId);
  }
  const signed = result.body?.signedTransactionInfo;
  if (!signed) return null;
  const transaction = readAppleTransaction(signed);
  if (
    transaction.bundleId !== config.bundleId ||
    !transaction.originalTransactionId
  ) {
    return null;
  }
  return transaction;
}

/**
 * Pulls the transaction id out of an App Store Server Notification V2 payload.
 * The payload is NOT verified here; callers must re-fetch from Apple.
 */
export function transactionIdFromNotification(signedPayload: string): {
  notificationType: string;
  transactionId: string | null;
} {
  const outer = decodeJwt(signedPayload) as Record<string, unknown>;
  const data = (outer.data ?? {}) as Record<string, unknown>;
  const signedTransaction =
    typeof data.signedTransactionInfo === "string"
      ? data.signedTransactionInfo
      : null;
  return {
    notificationType: String(outer.notificationType ?? ""),
    transactionId: signedTransaction
      ? readAppleTransaction(signedTransaction).transactionId || null
      : null,
  };
}
