import { SignJWT, jwtVerify } from "jose";

import type { Env } from "../config/env.js";
import type { AuthUser } from "../types/auth.js";

function secretKey(secret: string) {
  return new TextEncoder().encode(secret);
}

export async function signAccessToken(
  config: Env,
  user: AuthUser,
): Promise<string> {
  return new SignJWT({ sub: user.id, phone: user.phone, role: user.role })
    .setProtectedHeader({ alg: "HS256" })
    .setIssuedAt()
    .setExpirationTime(`${config.jwtAccessTtlSeconds}s`)
    .sign(secretKey(config.jwtSecret));
}

export async function verifyAccessToken(
  config: Env,
  token: string,
): Promise<AuthUser | null> {
  try {
    const { payload } = await jwtVerify(token, secretKey(config.jwtSecret));
    if (!payload.sub || !payload.role) {
      return null;
    }
    return {
      id: String(payload.sub),
      phone:
        payload.phone === undefined || payload.phone === null
          ? null
          : String(payload.phone),
      role: payload.role as AuthUser["role"],
    };
  } catch {
    return null;
  }
}
