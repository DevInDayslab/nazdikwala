import { and, desc, eq, isNull } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { notifications } from "../db/schema/index.js";

export class NotificationRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async listForUser(userId: string, limit = 50) {
    return this.db
      .select()
      .from(notifications)
      .where(eq(notifications.userId, userId))
      .orderBy(desc(notifications.createdAt))
      .limit(limit);
  }

  async markRead(notificationId: string, userId: string) {
    const rows = await this.db
      .update(notifications)
      .set({ readAt: new Date() })
      .where(eq(notifications.id, notificationId))
      .returning();
    const notification = rows[0];
    if (!notification || notification.userId !== userId) return null;
    return notification;
  }

  async markAllUnreadForUser(userId: string) {
    const now = new Date();
    return this.db
      .update(notifications)
      .set({ readAt: now })
      .where(
        and(eq(notifications.userId, userId), isNull(notifications.readAt)),
      )
      .returning();
  }

  async deleteAllForUser(userId: string) {
    return this.db
      .delete(notifications)
      .where(eq(notifications.userId, userId))
      .returning({ id: notifications.id });
  }

  async create(input: {
    userId: string;
    type: "ORDER_UPDATE" | "RESTOCK" | "PROMOTION" | "JOB" | "BOOKING" | "SYSTEM";
    title: string;
    body: string;
    data?: Record<string, unknown>;
  }) {
    const rows = await this.db.insert(notifications).values(input).returning();
    return rows[0];
  }
}
