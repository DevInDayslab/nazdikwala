import { createHash, randomBytes, randomInt } from "node:crypto";

export function hashValue(value: string): string {
  return createHash("sha256").update(value).digest("hex");
}

export function generateOtp(length = 4): string {
  let otp = "";
  for (let i = 0; i < length; i++) {
    otp += randomInt(0, 10).toString();
  }
  return otp;
}

export function generateRefreshToken(): string {
  return randomBytes(48).toString("base64url");
}

export function generateOrderNumber(): string {
  const suffix = randomInt(1000, 9999);
  // GXO = Gloxal order. Orders placed earlier keep their NW- numbers.
  return `GXO-${Date.now()}-${suffix}`;
}
