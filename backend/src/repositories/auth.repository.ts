import { and, eq, gt, isNull } from "drizzle-orm";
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

  async createUser(input: {
    phone: string;
    name?: string;
    role?: "CUSTOMER" | "VENDOR" | "DELIVERY_PARTNER" | "ADMIN";
  }) {
    const rows = await this.db
      .insert(users)
      .values({
        phone: input.phone,
        name: input.name,
        role: input.role ?? "CUSTOMER",
        isVerified: true,
      })
      .returning();
    return rows[0];
  }

  async updateUserName(userId: string, name: string) {
    const rows = await this.db
      .update(users)
      .set({ name, updatedAt: new Date() })
      .where(eq(users.id, userId))
      .returning();
    return rows[0];
  }

  async createOtpChallenge(phone: string, codeHash: string, expiresAt: Date) {
    const rows = await this.db
      .insert(otpChallenges)
      .values({ phone, codeHash, expiresAt })
      .returning();
    return rows[0];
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

  async findUserById(userId: string) {
    const rows = await this.db
      .select()
      .from(users)
      .where(eq(users.id, userId))
      .limit(1);
    return rows[0] ?? null;
  }
}
