import { and, desc, eq, gt, isNull, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { otpChallenges, authSessions, users } from "../db/schema/index.js";

export class AuthRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findUserByPhone(phone: string) {
    const rows = await this.db
      .select()
      .from(users)
      .where(eq(users.phone, phone))
      .limit(1);
    return rows[0] ?? null;
  }

  async findUserByEmail(email: string) {
    const normalizedEmail = email.trim().toLowerCase();
    const rows = await this.db
      .select()
      .from(users)
      // Exact match: in a LIKE pattern "_" would match any character.
      .where(sql`lower(${users.email}) = ${normalizedEmail}`)
      .limit(1);
    return rows[0] ?? null;
  }

  async findUserByAppleSub(appleSub: string) {
    const rows = await this.db
      .select()
      .from(users)
      .where(eq(users.appleSub, appleSub))
      .limit(1);
    return rows[0] ?? null;
  }

  async findUserByIdentifier(identifier: string) {
    const normalized = identifier.trim();
    if (normalized.includes("@")) {
      return this.findUserByEmail(normalized);
    }

    const phone = normalized.startsWith("+") ? normalized : `+91${normalized}`;
    return this.findUserByPhone(phone);
  }

  async createUser(input: {
    phone?: string | null;
    name?: string;
    email?: string;
    appleSub?: string;
    passwordHash?: string;
    role?: "CUSTOMER" | "VENDOR" | "DELIVERY_PARTNER" | "ADMIN";
    emailVerified?: boolean;
  }) {
    const rows = await this.db
      .insert(users)
      .values({
        phone: input.phone ?? null,
        name: input.name,
        email: input.email?.trim().toLowerCase(),
        emailVerified: input.emailVerified,
        appleSub: input.appleSub,
        passwordHash: input.passwordHash,
        role: input.role ?? "CUSTOMER",
        isVerified: true,
      })
      .returning();
    return rows[0];
  }

  async upsertAdminUser(input: {
    email: string;
    passwordHash: string;
    name?: string;
    phone: string;
  }) {
    const normalizedEmail = input.email.trim().toLowerCase();
    const existing = await this.findUserByEmail(normalizedEmail);
    if (existing) {
      if (existing.role !== "ADMIN") {
        return null;
      }
      const rows = await this.db
        .update(users)
        .set({
          passwordHash: input.passwordHash,
          name: input.name ?? existing.name,
          updatedAt: new Date(),
        })
        .where(eq(users.id, existing.id))
        .returning();
      return rows[0];
    }

    return this.createUser({
      phone: input.phone,
      email: normalizedEmail,
      passwordHash: input.passwordHash,
      name: input.name ?? "Admin",
      role: "ADMIN",
    });
  }

  async updateUserName(userId: string, name: string) {
    const rows = await this.db
      .update(users)
      .set({ name, updatedAt: new Date() })
      .where(eq(users.id, userId))
      .returning();
    return rows[0];
  }

  async updateUserPhone(userId: string, phone: string) {
    const rows = await this.db
      .update(users)
      .set({ phone, updatedAt: new Date() })
      .where(eq(users.id, userId))
      .returning();
    return rows[0];
  }

  /** Takes an email nobody proved they own away from the account holding it. */
  async releaseUnverifiedEmail(userId: string) {
    await this.db
      .update(users)
      .set({ email: null, updatedAt: new Date() })
      .where(and(eq(users.id, userId), eq(users.emailVerified, false)));
  }

  async updateUserGoogleProfile(
    userId: string,
    input: { email: string; name?: string; profileImageUrl?: string },
  ) {
    const rows = await this.db
      .update(users)
      .set({
        email: input.email.trim().toLowerCase(),
        emailVerified: true,
        ...(input.name ? { name: input.name } : {}),
        ...(input.profileImageUrl
          ? { profileImageUrl: input.profileImageUrl }
          : {}),
        updatedAt: new Date(),
      })
      .where(eq(users.id, userId))
      .returning();
    return rows[0];
  }

  async updateUserAppleProfile(
    userId: string,
    input: { appleSub: string; email?: string; name?: string },
  ) {
    const rows = await this.db
      .update(users)
      .set({
        appleSub: input.appleSub,
        ...(input.email
          ? { email: input.email.trim().toLowerCase(), emailVerified: true }
          : {}),
        ...(input.name ? { name: input.name } : {}),
        updatedAt: new Date(),
      })
      .where(eq(users.id, userId))
      .returning();
    return rows[0];
  }

  async createOtpChallenge(phone: string, codeHash: string, expiresAt: Date) {
    await this.consumeActiveOtpChallenges(phone);
    const rows = await this.db
      .insert(otpChallenges)
      .values({ phone, codeHash, expiresAt })
      .returning();
    return rows[0];
  }

  async countOtpChallengesSince(phone: string, since: Date) {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(otpChallenges)
      .where(
        and(eq(otpChallenges.phone, phone), gt(otpChallenges.createdAt, since)),
      );
    return rows[0]?.count ?? 0;
  }

  async findLatestOtpChallenge(phone: string) {
    const rows = await this.db
      .select()
      .from(otpChallenges)
      .where(eq(otpChallenges.phone, phone))
      .orderBy(desc(otpChallenges.createdAt))
      .limit(1);
    return rows[0] ?? null;
  }

  async consumeActiveOtpChallenges(phone: string) {
    await this.db
      .update(otpChallenges)
      .set({ consumedAt: new Date() })
      .where(
        and(eq(otpChallenges.phone, phone), isNull(otpChallenges.consumedAt)),
      );
  }

  async findValidOtpChallenge(phone: string) {
    const rows = await this.db
      .select()
      .from(otpChallenges)
      .where(
        and(
          eq(otpChallenges.phone, phone),
          isNull(otpChallenges.consumedAt),
          gt(otpChallenges.expiresAt, new Date()),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async consumeOtpChallenge(id: string) {
    await this.db
      .update(otpChallenges)
      .set({ consumedAt: new Date() })
      .where(eq(otpChallenges.id, id));
  }

  async createSession(
    userId: string,
    refreshTokenHash: string,
    expiresAt: Date,
  ) {
    const rows = await this.db
      .insert(authSessions)
      .values({ userId, refreshTokenHash, expiresAt })
      .returning();
    return rows[0];
  }

  async findSessionByTokenHash(hash: string) {
    const rows = await this.db
      .select()
      .from(authSessions)
      .where(
        and(
          eq(authSessions.refreshTokenHash, hash),
          isNull(authSessions.revokedAt),
          gt(authSessions.expiresAt, new Date()),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async revokeSession(sessionId: string) {
    await this.db
      .update(authSessions)
      .set({ revokedAt: new Date() })
      .where(eq(authSessions.id, sessionId));
  }

  async extendSession(sessionId: string, expiresAt: Date) {
    await this.db
      .update(authSessions)
      .set({ expiresAt })
      .where(
        and(
          eq(authSessions.id, sessionId),
          isNull(authSessions.revokedAt),
        ),
      );
  }

  async revokeAllSessionsForUser(userId: string) {
    await this.db
      .update(authSessions)
      .set({ revokedAt: new Date() })
      .where(
        and(eq(authSessions.userId, userId), isNull(authSessions.revokedAt)),
      );
  }

  async findUserById(userId: string) {
    const rows = await this.db
      .select()
      .from(users)
      .where(eq(users.id, userId))
      .limit(1);
    return rows[0] ?? null;
  }
}
