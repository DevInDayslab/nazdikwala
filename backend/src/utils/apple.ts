import { createRemoteJWKSet, jwtVerify } from "jose";

import { unauthorized } from "./errors.js";

const APPLE_JWKS = createRemoteJWKSet(
  new URL("https://appleid.apple.com/auth/keys"),
);

const APPLE_ISSUER = "https://appleid.apple.com";

export type AppleIdProfile = {
  sub: string;
  email?: string;
  emailVerified: boolean;
};

export async function verifyAppleIdToken(
  idToken: string,
  audiences: string[],
): Promise<AppleIdProfile> {
  if (audiences.length === 0) {
    throw unauthorized("Sign in with Apple is not configured");
  }

  try {
    const { payload } = await jwtVerify(idToken, APPLE_JWKS, {
      issuer: APPLE_ISSUER,
      audience: audiences,
    });

    const sub = typeof payload.sub === "string" ? payload.sub : "";
    if (!sub) {
      throw unauthorized("Apple account is missing subject");
    }

    const email =
      typeof payload.email === "string" ? payload.email.trim().toLowerCase() : "";

    return {
      sub,
      email: email || undefined,
      emailVerified:
        payload.email_verified === true || payload.email_verified === "true",
    };
  } catch (error) {
    if (error && typeof error === "object" && "statusCode" in error) {
      throw error;
    }
    throw unauthorized("Invalid Apple ID token");
  }
}
