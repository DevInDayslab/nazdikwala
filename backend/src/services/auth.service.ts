import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import type { AuthUser } from "../types/auth.js";
import { badRequest, unauthorized } from "../utils/errors.js";
import { generateRefreshToken, hashValue } from "../utils/crypto.js";
import { signAccessToken } from "../utils/jwt.js";
import { verifyMsg91AccessToken } from "../utils/msg91.js";
import { toStoredPhone } from "../utils/phone.js";
import { serializeUser } from "../utils/serializers.js";

type AppRole = "CUSTOMER" | "VENDOR" | "DELIVERY_PARTNER";

export class AuthService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  async requestOtp(_phone: string) {
    if (this.config.apiEnv === "production") {
      throw badRequest(
        "Phone OTP is handled by the MSG91 widget on the client.",
      );
    }
    return { success: true };
  }

  async verifyOtp(phone: string, otp: string, name?: string) {
    const storedPhone = toStoredPhone(phone);
    this.assertDevOtp(otp);

    let user = await this.repos.auth.findUserByPhone(storedPhone);
    if (!user) {
      user = await this.repos.auth.createUser({
        phone: storedPhone,
        role: "CUSTOMER",
        name,
      });
    } else if (user.role !== "CUSTOMER") {
      throw unauthorized("Phone number is not registered as a customer account");
    } else if (name && name.trim()) {
      await this.repos.auth.updateUserName(user.id, name.trim());
      user = (await this.repos.auth.findUserById(user.id))!;
    }

    return this.buildAuthResponse(user);
  }

  async requestVendorOtp(_phone: string) {
    if (this.config.apiEnv === "production") {
      throw badRequest(
        "Phone OTP is handled by the MSG91 widget on the client.",
      );
    }
    return { success: true };
  }

  async verifyVendorOtp(phone: string, otp: string) {
    const storedPhone = toStoredPhone(phone);
    this.assertDevOtp(otp);

    const user = await this.findOrCreateRoleUser(storedPhone, "VENDOR");
    return this.buildAuthResponse(user);
  }

  async loginWithMsg91(accessToken: string, phoneHint: string) {
    const phone = await this.verifyMsg91Phone(accessToken, phoneHint);
    const user = await this.findOrCreateRoleUser(phone, "CUSTOMER");
    return this.buildAuthResponse(user);
  }

  async loginVendorWithMsg91(accessToken: string, phoneHint: string) {
    const phone = await this.verifyMsg91Phone(accessToken, phoneHint);
    const user = await this.findOrCreateRoleUser(phone, "VENDOR");
    return this.buildAuthResponse(user);
  }

  async requestDeliveryOtp(_phone: string) {
    if (this.config.apiEnv === "production") {
      throw badRequest(
        "Phone OTP is handled by the MSG91 widget on the client.",
      );
    }
    return { success: true };
  }

  async verifyDeliveryOtp(phone: string, otp: string, name?: string) {
    const storedPhone = toStoredPhone(phone);
    this.assertDevOtp(otp);
    const user = await this.findOrCreateRoleUser(
      storedPhone,
      "DELIVERY_PARTNER",
    );
    if (name?.trim()) {
      await this.repos.auth.updateUserName(user.id, name.trim());
    }
    await this.ensureDeliveryProfile(user.id, storedPhone, name);
    return this.buildAuthResponse(user);
  }

  async loginDeliveryWithMsg91(accessToken: string, phoneHint: string) {
    const phone = await this.verifyMsg91Phone(accessToken, phoneHint);
    const user = await this.findOrCreateRoleUser(phone, "DELIVERY_PARTNER");
    await this.ensureDeliveryProfile(user.id, phone, user.name);
    return this.buildAuthResponse(user);
  }

  private async ensureDeliveryProfile(
    userId: string,
    phone: string,
    name?: string | null,
  ) {
    const existing = await this.repos.delivery.findPartnerByUserId(userId);
    if (existing) return existing;
    return this.repos.delivery.createPartner({
      userId,
      phone,
      name,
      verificationStatus:
        this.config.apiEnv === "production" ? "PENDING" : "VERIFIED",
    });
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

  private assertDevOtp(otp: string) {
    if (this.config.apiEnv === "production") {
      throw badRequest(
        "Phone OTP is handled by the MSG91 widget on the client.",
      );
    }
    if (otp.trim() !== this.config.devOtpCode) {
      throw unauthorized("Invalid OTP");
    }
  }

  private async verifyMsg91Phone(accessToken: string, phoneHint: string) {
    if (!this.config.msg91AuthKey) {
      throw unauthorized("MSG91 auth key is not configured");
    }

    return verifyMsg91AccessToken({
      accessToken,
      authKey: this.config.msg91AuthKey,
      phoneHint,
    });
  }

  private async findOrCreateRoleUser(phone: string, role: AppRole) {
    let user = await this.repos.auth.findUserByPhone(phone);
    if (!user) {
      user = await this.repos.auth.createUser({ phone, role });
    } else if (user.role !== role) {
      throw unauthorized(
        `Phone number is not registered as a ${role.toLowerCase()} account`,
      );
    }
    return user;
  }

  private async buildAuthResponse(user: {
    id: string;
    phone: string;
    role: AuthUser["role"];
  }) {
    const tokens = await this.issueTokens({
      id: user.id,
      phone: user.phone,
      role: user.role,
    });

    const fullUser = await this.repos.auth.findUserById(user.id);
    return {
      ...tokens,
      user: serializeUser(fullUser!),
    };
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
