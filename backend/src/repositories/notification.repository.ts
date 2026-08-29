import { and, desc, eq, inArray, isNull, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { notifications } from "../db/schema/index.js";

export type NotificationType =
  | "ORDER_UPDATE"
  | "RESTOCK"
  | "PROMOTION"
  | "JOB"
  | "BOOKING"
  | "SYSTEM";

export class NotificationRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async listForUser(userId: string, limit = 50, offset = 0) {
    return this.db
      .select()
      .from(notifications)
      .where(eq(notifications.userId, userId))
      .orderBy(desc(notifications.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async countUnread(userId: string) {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(notifications)
      .where(
        and(eq(notifications.userId, userId), isNull(notifications.readAt)),
      );
    return rows[0]?.count ?? 0;
  }

  async findByIdForUser(notificationId: string, userId: string) {
    const rows = await this.db
      .select()
      .from(notifications)
      .where(
        and(
          eq(notifications.id, notificationId),
          eq(notifications.userId, userId),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async markRead(notificationId: string, userId: string) {
    const rows = await this.db
      .update(notifications)
      .set({ readAt: new Date() })
      .where(
        and(
          eq(notifications.id, notificationId),
          eq(notifications.userId, userId),
        ),
      )
      .returning();
    return rows[0] ?? null;
  }

  async markAllRead(userId: string) {
    const rows = await this.db
      .update(notifications)
      .set({ readAt: new Date() })
      .where(
        and(eq(notifications.userId, userId), isNull(notifications.readAt)),
      )
      .returning({ id: notifications.id });
    return rows.length;
  }

  async deleteForUser(notificationId: string, userId: string) {
    const rows = await this.db
      .delete(notifications)
      .where(
        and(
          eq(notifications.id, notificationId),
          eq(notifications.userId, userId),
        ),
      )
      .returning({ id: notifications.id });
    return rows[0] ?? null;
  }

  async create(input: {
    userId: string;
    type: NotificationType;
    title: string;
    body: string;
    data?: Record<string, unknown>;
  }) {
    const rows = await this.db.insert(notifications).values(input).returning();
    return rows[0];
  }

  async createMany(
    inputs: Array<{
      userId: string;
      type: NotificationType;
      title: string;
      body: string;
      data?: Record<string, unknown>;
    }>,
  ) {
    if (inputs.length === 0) return [];
    return this.db.insert(notifications).values(inputs).returning();
  }
}
