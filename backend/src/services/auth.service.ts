import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import type { AuthUser } from "../types/auth.js";
import { badRequest, unauthorized } from "../utils/errors.js";
import {
  generateOtp,
  generateRefreshToken,
  hashValue,
} from "../utils/crypto.js";
import { signAccessToken } from "../utils/jwt.js";
import { serializeUser } from "../utils/serializers.js";

export class AuthService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  async requestOtp(phone: string) {
    const otp =
      this.config.nodeEnv !== "production"
        ? this.config.otpDevBypassCode
        : generateOtp(4);

    const expiresAt = new Date(
      Date.now() + this.config.otpTtlSeconds * 1000,
    );

    await this.repos.auth.createOtpChallenge(
      phone,
      hashValue(otp),
      expiresAt,
    );

    if (this.config.nodeEnv !== "production") {
      console.info(`[auth] OTP for ${phone}: ${otp}`);
    }

    return {
      phone,
      expiresInSeconds: this.config.otpTtlSeconds,
      ...(this.config.nodeEnv !== "production" ? { devOtp: otp } : {}),
    };
  }

  async verifyOtp(phone: string, otp: string, name?: string) {
    const challenge = await this.repos.auth.findValidOtpChallenge(phone);
    const bypass =
      this.config.nodeEnv !== "production" &&
      otp === this.config.otpDevBypassCode;

    if (!challenge && !bypass) {
      throw badRequest("OTP expired or not found");
    }

    if (challenge && hashValue(otp) !== challenge.codeHash && !bypass) {
      throw badRequest("Invalid OTP");
    }

    if (challenge) {
      await this.repos.auth.consumeOtpChallenge(challenge.id);
    }

    let user = await this.repos.auth.findUserByPhone(phone);
    if (!user) {
      user = await this.repos.auth.createUser({ phone, name });
    } else if (name && !user.name) {
      user = await this.repos.auth.updateUserName(user.id, name);
    }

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
