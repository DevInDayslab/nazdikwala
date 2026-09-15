import { createRemoteJWKSet, jwtVerify } from "jose";

import { unauthorized } from "./errors.js";

const GOOGLE_JWKS = createRemoteJWKSet(
  new URL("https://www.googleapis.com/oauth2/v3/certs"),
);

const GOOGLE_ISSUERS = ["https://accounts.google.com", "accounts.google.com"];

export type GoogleIdProfile = {
  sub: string;
  email: string;
  name?: string;
  picture?: string;
  emailVerified: boolean;
};

export async function verifyGoogleIdToken(
  idToken: string,
  audiences: string[],
): Promise<GoogleIdProfile> {
  if (audiences.length === 0) {
    throw unauthorized("Google Sign-In is not configured");
  }

  try {
    const { payload } = await jwtVerify(idToken, GOOGLE_JWKS, {
      issuer: GOOGLE_ISSUERS,
      audience: audiences,
    });

    const email =
      typeof payload.email === "string" ? payload.email.trim().toLowerCase() : "";
    const sub = typeof payload.sub === "string" ? payload.sub : "";
    if (!email || !sub) {
      throw unauthorized("Google account is missing email");
    }

    return {
      sub,
      email,
      name: typeof payload.name === "string" ? payload.name.trim() : undefined,
      picture:
        typeof payload.picture === "string" ? payload.picture : undefined,
      emailVerified: payload.email_verified === true,
    };
  } catch (error) {
    if (error && typeof error === "object" && "statusCode" in error) {
      throw error;
    }
    throw unauthorized("Invalid Google ID token");
  }
}
