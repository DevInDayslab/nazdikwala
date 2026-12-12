import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import type { AuthUser } from "../types/auth.js";
import {
  accountDisabled,
  badRequest,
  conflict,
  unauthorized,
  isPgUniqueViolation,
} from "../utils/errors.js";
import { generateRefreshToken, hashValue } from "../utils/crypto.js";
import { verifyAppleIdToken, type AppleIdProfile } from "../utils/apple.js";
import { verifyGoogleIdToken, type GoogleIdProfile } from "../utils/google.js";
import { signAccessToken } from "../utils/jwt.js";
import { verifyMsg91AccessToken } from "../utils/msg91.js";
import { toStoredPhone } from "../utils/phone.js";
import { serializeUser } from "../utils/serializers.js";
import type { SubscriptionService } from "./subscription.service.js";

type AppRole = "CUSTOMER" | "VENDOR" | "DELIVERY_PARTNER";

const PHONE_ALREADY_REGISTERED = "Mobile number already registered";
const GOOGLE_EMAIL_IN_USE =
  "This Google account is already linked to another user";
const APPLE_EMAIL_IN_USE =
  "This Apple account is already linked to another user";

export class AuthService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
    private readonly subscription: SubscriptionService,
  ) {}

  async checkPhoneForRole(phone: string, role: AppRole) {
    const storedPhone = toStoredPhone(phone);
    const user = await this.repos.auth.findUserByPhone(storedPhone);
    if (!user || user.role === role) {
      return { allowed: true };
    }
    return {
      allowed: false,
      message: PHONE_ALREADY_REGISTERED,
    };
  }

  async requestOtp(phone: string) {
    if (this.config.apiEnv === "production") {
      throw badRequest(
        "Phone OTP is handled by the MSG91 widget on the client.",
      );
    }
    await this.assertPhoneAllowedForRole(phone, "CUSTOMER");
    return { success: true };
  }

  async verifyOtp(phone: string, otp: string, name?: string) {
    const storedPhone = toStoredPhone(phone);
    this.assertDevOtp(otp);

    let user = await this.findOrCreateRoleUser(storedPhone, "CUSTOMER");
    if (name?.trim()) {
      await this.repos.auth.updateUserName(user.id, name.trim());
      user = (await this.repos.auth.findUserById(user.id))!;
    }

    return this.buildAuthResponse(user);
  }

  async requestVendorOtp(phone: string) {
    if (this.config.apiEnv === "production") {
      throw badRequest(
        "Phone OTP is handled by the MSG91 widget on the client.",
      );
    }
    await this.assertPhoneAllowedForRole(phone, "VENDOR");
    return { success: true };
  }

  async verifyVendorOtp(phone: string, otp: string) {
    const storedPhone = toStoredPhone(phone);
    this.assertDevOtp(otp);

    const user = await this.findOrCreateRoleUser(storedPhone, "VENDOR");
    return this.buildAuthResponse(user);
  }

  async loginWithMsg91(accessToken: string) {
    const phone = await this.verifyMsg91Phone(accessToken);
    const user = await this.findOrCreateRoleUser(phone, "CUSTOMER");
    return this.buildAuthResponse(user);
  }

  async loginVendorWithMsg91(accessToken: string) {
    const phone = await this.verifyMsg91Phone(accessToken);
    const user = await this.findOrCreateRoleUser(phone, "VENDOR");
    return this.buildAuthResponse(user);
  }

  /**
   * Google Sign-In for customers, matched by the email Google verified.
   * A phone number sent by the client proves nothing, so it is never used to
   * find or change an account.
   */
  async loginWithGoogle(idToken: string) {
    const profile = await verifyGoogleIdToken(
      idToken,
      this.config.googleClientIds,
    );
    return this.signInGoogleProfile(profile);
  }

  async signInGoogleProfile(profile: GoogleIdProfile) {
    if (!profile.emailVerified) {
      throw unauthorized("Google email is not verified");
    }

    const existing = await this.findEmailOwner(profile.email);
    if (existing) {
      if (existing.role !== "CUSTOMER") {
        throw conflict(PHONE_ALREADY_REGISTERED);
      }
      if (!existing.isActive) {
        throw accountDisabled();
      }
      const user = await this.attachGoogleProfile(existing.id, profile);
      return this.buildAuthResponse(user);
    }

    try {
      const created = await this.repos.auth.createUser({
        phone: null,
        email: profile.email,
        emailVerified: true,
        name: profile.name,
        role: "CUSTOMER",
      });
      const user = await this.attachGoogleProfile(created.id, profile);
      return this.buildAuthResponse(user);
    } catch (error) {
      if (!isPgUniqueViolation(error)) {
        throw error;
      }
      const raced = await this.findEmailOwner(profile.email);
      if (!raced || raced.role !== "CUSTOMER") {
        throw conflict(GOOGLE_EMAIL_IN_USE);
      }
      const user = await this.attachGoogleProfile(raced.id, profile);
      return this.buildAuthResponse(user);
    }
  }

  /**
   * Sign in with Apple for customers, matched by Apple's subject id or the
   * verified email in the token. Phone and email sent by the client are not
   * trusted; the name is only used to fill an empty one.
   */
  async loginWithApple(idToken: string, name?: string) {
    const tokenProfile = await verifyAppleIdToken(
      idToken,
      this.config.appleClientIds,
    );
    return this.signInAppleProfile(tokenProfile, name);
  }

  async signInAppleProfile(tokenProfile: AppleIdProfile, name?: string) {
    const hints = {
      name: name?.trim() || undefined,
      email: tokenProfile.emailVerified ? tokenProfile.email : undefined,
    };

    let existing: Awaited<ReturnType<AuthService["findEmailOwner"]>> =
      await this.repos.auth.findUserByAppleSub(tokenProfile.sub);
    if (!existing && hints.email) {
      existing = await this.findEmailOwner(hints.email);
    }
    if (existing) {
      if (existing.role !== "CUSTOMER") {
        throw conflict(PHONE_ALREADY_REGISTERED);
      }
      if (!existing.isActive) {
        throw accountDisabled();
      }
      const user = await this.attachAppleProfile(
        existing.id,
        tokenProfile,
        hints,
      );
      return this.buildAuthResponse(user);
    }

    try {
      const created = await this.repos.auth.createUser({
        phone: null,
        email: hints.email,
        emailVerified: Boolean(hints.email),
        name: hints.name,
        appleSub: tokenProfile.sub,
        role: "CUSTOMER",
      });
      const user = await this.attachAppleProfile(
        created.id,
        tokenProfile,
        hints,
      );
      return this.buildAuthResponse(user);
    } catch (error) {
      if (!isPgUniqueViolation(error)) {
        throw error;
      }
      const raced =
        (await this.repos.auth.findUserByAppleSub(tokenProfile.sub)) ??
        (hints.email
          ? await this.findEmailOwner(hints.email)
          : null);
      if (!raced || raced.role !== "CUSTOMER") {
        throw conflict(APPLE_EMAIL_IN_USE);
      }
      const user = await this.attachAppleProfile(raced.id, tokenProfile, hints);
      return this.buildAuthResponse(user);
    }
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

  async loginDeliveryWithMsg91(accessToken: string) {
    const phone = await this.verifyMsg91Phone(accessToken);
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
    if (!user) {
      throw unauthorized("User not found");
    }
    if (!user.isActive) {
      throw accountDisabled();
    }

    const authUser: AuthUser = {
      id: user.id,
      phone: user.phone,
      role: user.role,
    };
    const accessToken = await signAccessToken(this.config, authUser);
    const slidingExpiresAt = new Date(
      Date.now() + this.config.jwtRefreshTtlDays * 24 * 60 * 60 * 1000,
    );
    await this.repos.auth.extendSession(session.id, slidingExpiresAt);

    return {
      accessToken,
      refreshToken,
      tokenType: "Bearer" as const,
      expiresIn: this.config.jwtAccessTtlSeconds,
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
    if (!user.isActive && user.role !== "ADMIN") {
      throw accountDisabled();
    }
    await this.subscription.syncEntitlement(userId);
    const fresh = await this.repos.auth.findUserById(userId);
    return serializeUser(fresh ?? user);
  }

  private async assertPhoneAllowedForRole(phone: string, role: AppRole) {
    const result = await this.checkPhoneForRole(phone, role);
    if (!result.allowed) {
      throw conflict(result.message ?? PHONE_ALREADY_REGISTERED);
    }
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

  private async verifyMsg91Phone(accessToken: string) {
    if (!this.config.msg91AuthKey) {
      throw unauthorized("MSG91 auth key is not configured");
    }

    return verifyMsg91AccessToken({
      accessToken,
      authKey: this.config.msg91AuthKey,
    });
  }

  /**
   * The account that owns an email Google or Apple just vouched for. Anyone can
   * type any address into their profile, so an unproven claim is dropped rather
   * than letting the real owner sign in to that person's account.
   */
  private async findEmailOwner(email: string) {
    const owner = await this.repos.auth.findUserByEmail(email);
    if (!owner || owner.emailVerified || owner.role === "ADMIN") {
      return owner;
    }
    await this.repos.auth.releaseUnverifiedEmail(owner.id);
    return null;
  }

  private async attachAppleProfile(
    userId: string,
    profile: AppleIdProfile,
    hints: { name?: string; email?: string },
  ) {
    if (hints.email) {
      const emailOwner = await this.findEmailOwner(hints.email);
      if (emailOwner && emailOwner.id !== userId) {
        throw conflict(APPLE_EMAIL_IN_USE);
      }
    }

    const current = await this.repos.auth.findUserById(userId);
    if (!current) {
      throw unauthorized("User not found");
    }

    const name =
      hints.name && (!current.name || !current.name.trim())
        ? hints.name
        : undefined;
    const email =
      hints.email && (!current.email || !current.email.trim())
        ? hints.email
        : undefined;

    return (
      (await this.repos.auth.updateUserAppleProfile(userId, {
        appleSub: profile.sub,
        name,
        email,
      })) ?? current
    );
  }

  private async attachGoogleProfile(userId: string, profile: GoogleIdProfile) {
    const emailOwner = await this.findEmailOwner(profile.email);
    if (emailOwner && emailOwner.id !== userId) {
      throw conflict(GOOGLE_EMAIL_IN_USE);
    }

    const current = await this.repos.auth.findUserById(userId);
    if (!current) {
      throw unauthorized("User not found");
    }

    const name =
      profile.name && (!current.name || !current.name.trim())
        ? profile.name
        : undefined;

    return (
      (await this.repos.auth.updateUserGoogleProfile(userId, {
        email: profile.email,
        name,
        profileImageUrl: profile.picture,
      })) ?? current
    );
  }

  private async findOrCreateRoleUser(
    phone: string,
    role: AppRole,
    name?: string,
    email?: string,
  ) {
    const user = await this.repos.auth.findUserByPhone(phone);
    if (!user) {
      return this.createUserWithRole(phone, role, name, email);
    }
    if (user.role !== role) {
      throw conflict(PHONE_ALREADY_REGISTERED);
    }
    if (!user.isActive) {
      throw accountDisabled();
    }
    return user;
  }

  private async createUserWithRole(
    phone: string,
    role: AppRole,
    name?: string,
    email?: string,
  ) {
    try {
      return await this.repos.auth.createUser({ phone, role, name, email });
    } catch (error) {
      if (!isPgUniqueViolation(error)) {
        throw error;
      }

      const existing = await this.repos.auth.findUserByPhone(phone);
      if (!existing) {
        throw error;
      }
      if (existing.role !== role) {
        throw conflict(PHONE_ALREADY_REGISTERED);
      }
      if (!existing.isActive) {
        throw accountDisabled();
      }
      return existing;
    }
  }

  private async buildAuthResponse(user: {
    id: string;
    phone: string | null;
    role: AuthUser["role"];
  }) {
    const fullUser = await this.repos.auth.findUserById(user.id);
    if (!fullUser) {
      throw unauthorized("User not found");
    }
    if (!fullUser.isActive && fullUser.role !== "ADMIN") {
      throw accountDisabled();
    }

    const tokens = await this.issueTokens({
      id: user.id,
      phone: user.phone,
      role: user.role,
    });

    return {
      ...tokens,
      user: serializeUser(fullUser),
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
