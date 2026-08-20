import { unauthorized } from "./errors.js";
import {
  normalizeTenDigitPhone,
  toStoredPhone,
} from "./phone.js";

const MSG91_VERIFY_URL =
  "https://control.msg91.com/api/v5/widget/verifyAccessToken";

const TEN_DIGIT_PHONE_REGEX = /^\d{10}$/;

function extractPhone(value: unknown): string | null {
  if (typeof value === "string") {
    const normalized = normalizeTenDigitPhone(value);
    return normalized && TEN_DIGIT_PHONE_REGEX.test(normalized)
      ? normalized
      : null;
  }

  if (!value || typeof value !== "object") {
    return null;
  }

  const record = value as Record<string, unknown>;
  for (const key of [
    "mobile",
    "phone",
    "identifier",
    "msisdn",
    "mobile_no",
    "phone_number",
    "customerPhone",
    "message",
  ]) {
    const found = extractPhone(record[key]);
    if (found) return found;
  }

  for (const nestedKey of ["data", "result", "user", "contact", "payload"]) {
    const found = extractPhone(record[nestedKey]);
    if (found) return found;
  }

  return null;
}

function decodeJwtPayload(accessToken: string): Record<string, unknown> | null {
  const parts = accessToken.trim().split(".");
  if (parts.length < 2 || !parts[1]) return null;

  try {
    const base64 = parts[1].replace(/-/g, "+").replace(/_/g, "/");
    const padded = base64.padEnd(
      base64.length + ((4 - (base64.length % 4)) % 4),
      "=",
    );
    const decoded = Buffer.from(padded, "base64").toString("utf8");
    const parsed = JSON.parse(decoded) as unknown;
    if (parsed && typeof parsed === "object") {
      return parsed as Record<string, unknown>;
    }
    return null;
  } catch {
    return null;
  }
}

function extractErrorMessage(payload: unknown): string | null {
  if (!payload || typeof payload !== "object") return null;
  const message = (payload as { message?: unknown }).message;
  if (typeof message === "string" && message.trim().length > 0) {
    return message;
  }
  return null;
}

export async function verifyMsg91AccessToken(params: {
  accessToken: string;
  authKey: string;
  phoneHint?: string;
}) {
  const token = params.accessToken.trim();
  if (!token) {
    throw unauthorized("Invalid OTP verification token");
  }

  const response = await fetch(MSG91_VERIFY_URL, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      accept: "application/json",
    },
    body: JSON.stringify({
      authkey: params.authKey,
      "access-token": token,
    }),
  });

  let payload: unknown = null;
  try {
    payload = await response.json();
  } catch {
    throw unauthorized("OTP verification failed");
  }

  const phoneFromPayload = extractPhone(payload);
  const phoneHint = params.phoneHint
    ? normalizeTenDigitPhone(params.phoneHint)
    : null;

  if (!response.ok) {
    if (phoneHint) {
      const message = extractErrorMessage(payload)?.toLowerCase() ?? "";
      if (message.includes("already verified")) {
        return toStoredPhone(phoneHint);
      }
    }
    throw unauthorized(extractErrorMessage(payload) ?? "OTP verification failed");
  }

  if (phoneFromPayload) {
    return toStoredPhone(phoneFromPayload);
  }

  const jwtPayload = decodeJwtPayload(token);
  const phoneFromJwt = extractPhone(jwtPayload);
  if (phoneFromJwt) {
    return toStoredPhone(phoneFromJwt);
  }

  if (phoneHint) {
    return toStoredPhone(phoneHint);
  }

  throw unauthorized("Unable to resolve phone from OTP token");
}
