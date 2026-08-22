import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import type { AuthUser } from "../types/auth.js";
import { badRequest, unauthorized } from "../utils/errors.js";
import { generateRefreshToken, hashValue } from "../utils/crypto.js";
import { signAccessToken } from "../utils/jwt.js";
import { verifyMsg91AccessToken } from "../utils/msg91.js";
import { serializeUser } from "../utils/serializers.js";

export class AuthService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  async requestOtp(_phone: string) {
    throw badRequest(
      "Phone OTP is handled by the MSG91 widget on the client.",
    );
  }

  async verifyOtp(_phone: string, _otp: string, _name?: string) {
    throw badRequest(
      "Phone OTP is handled by the MSG91 widget on the client.",
    );
  }

  async loginWithMsg91(accessToken: string, phoneHint: string) {
    if (!this.config.msg91AuthKey) {
      throw unauthorized("MSG91 auth key is not configured");
    }

    const phone = await verifyMsg91AccessToken({
      accessToken,
      authKey: this.config.msg91AuthKey,
      phoneHint,
    });

    let user = await this.repos.auth.findUserByPhone(phone);
    if (!user) {
      user = await this.repos.auth.createUser({ phone, role: "CUSTOMER" });
    } else if (user.role !== "CUSTOMER") {
      throw unauthorized("Phone number is not registered as a customer account");
    }

    const tokens = await this.issueTokens({
      id: user.id,
      phone: user.phone,
      role: "CUSTOMER",
    });

    return {
      ...tokens,
      user: serializeUser(user),
    };
  }

  async refresh(refreshToken: string) {
    const hash = hashValue(refreshToken);
    const session = await this.repos.auth.findSessionByTokenHash(hash);
    if (!session) {
      throw unauthorized("Invalid refresh token");
    }

    const user = await this.repos.auth.findUserById(session.userId);
    if (!user || !user.isActive) {
      throw unauthorized("User not found");
    }

    await this.repos.auth.revokeSession(session.id);

    const tokens = await this.issueTokens({
      id: user.id,
      phone: user.phone,
      role: user.role,
    });

    return {
      ...tokens,
      user: serializeUser(user),
    };
  }

  async logout(refreshToken: string) {
    const hash = hashValue(refreshToken);
    const session = await this.repos.auth.findSessionByTokenHash(hash);
    if (session) {
      await this.repos.auth.revokeSession(session.id);
    }
    return { success: true };
  }

  async getMe(userId: string) {
    const user = await this.repos.auth.findUserById(userId);
    if (!user) {
      throw unauthorized();
    }
    return serializeUser(user);
  }

  private async issueTokens(user: AuthUser) {
    const accessToken = await signAccessToken(this.config, user);
    const refreshToken = generateRefreshToken();
    const expiresAt = new Date(
      Date.now() + this.config.jwtRefreshTtlDays * 24 * 60 * 60 * 1000,
    );
    await this.repos.auth.createSession(
      user.id,
      hashValue(refreshToken),
      expiresAt,
    );
    return {
      accessToken,
      refreshToken,
      tokenType: "Bearer",
      expiresIn: this.config.jwtAccessTtlSeconds,
    };
  }
}
