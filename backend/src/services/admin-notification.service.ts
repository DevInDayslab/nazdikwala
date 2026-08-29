import type { Repositories } from "../repositories/index.js";
import type { NotificationType } from "../repositories/notification.repository.js";
import { conflict, notFound, unprocessable } from "../utils/errors.js";
import type { NotificationDispatchService } from "./notification-dispatch.service.js";

export type AdminNotificationTarget =
  | "ALL_CUSTOMERS"
  | "ALL_VENDORS"
  | "SELECTED_USERS";

export class AdminNotificationService {
  constructor(
    private readonly repos: Repositories,
    private readonly dispatch: NotificationDispatchService,
  ) {}

  async getStats() {
    const campaignStats = await this.repos.adminNotificationCampaign.getStats();
    return {
      ...campaignStats,
      unreadNotifications: null,
    };
  }

  async listCampaigns(input: {
    limit: number;
    cursor?: string;
    status?: string;
    query?: string;
  }) {
    const offset = input.cursor ? Number.parseInt(input.cursor, 10) || 0 : 0;
    const rows = await this.repos.adminNotificationCampaign.list({
      limit: input.limit + 1,
      offset,
      status: input.status,
      query: input.query,
    });

    const hasMore = rows.length > input.limit;
    const page = hasMore ? rows.slice(0, input.limit) : rows;

    return {
      data: page.map((row) => ({
        id: row.id,
        title: row.title,
        body: row.body,
        type: row.type,
        targetType: row.targetType,
        targetUserIds: row.targetUserIds ?? [],
        payload: row.payload ?? null,
        status: row.status,
        recipientCount: row.recipientCount,
        sentCount: row.sentCount,
        failedCount: row.failedCount,
        errorMessage: row.errorMessage,
        createdAt: row.createdAt.toISOString(),
        completedAt: row.completedAt?.toISOString() ?? null,
      })),
      nextCursor: hasMore ? String(offset + input.limit) : null,
    };
  }

  async sendCampaign(
    adminUserId: string,
    input: {
      title: string;
      body: string;
      type: NotificationType;
      target: AdminNotificationTarget;
      userIds?: string[];
      payload?: Record<string, unknown>;
      idempotencyKey?: string;
    },
  ) {
    if (input.idempotencyKey) {
      const existing = await this.repos.adminNotificationCampaign.findByIdempotencyKey(
        input.idempotencyKey,
      );
      if (existing) {
        return {
          id: existing.id,
          status: existing.status,
          recipientCount: existing.recipientCount,
          sentCount: existing.sentCount,
          failedCount: existing.failedCount,
          duplicate: true,
        };
      }
    }

    const recipientIds = await this.resolveRecipients(input.target, input.userIds);
    if (recipientIds.length === 0) {
      throw unprocessable("No recipients matched the selected target");
    }

    const campaign = await this.repos.adminNotificationCampaign.create({
      createdByUserId: adminUserId,
      title: input.title.trim(),
      body: input.body.trim(),
      type: input.type,
      targetType: input.target,
      targetUserIds: input.target === "SELECTED_USERS" ? recipientIds : undefined,
      payload: input.payload,
      idempotencyKey: input.idempotencyKey,
      recipientCount: recipientIds.length,
    });

    try {
      const result = await this.dispatch.notifyMany(recipientIds, {
        type: input.type,
        title: input.title.trim(),
        body: input.body.trim(),
        data: {
          ...input.payload,
          campaignId: campaign.id,
          type: input.type,
        },
      });

      const updated = await this.repos.adminNotificationCampaign.updateResults(
        campaign.id,
        {
          status: "COMPLETED",
          sentCount: result.sentCount,
          failedCount: result.failedCount,
          completedAt: new Date(),
        },
      );

      return {
        id: updated!.id,
        status: updated!.status,
        recipientCount: updated!.recipientCount,
        sentCount: updated!.sentCount,
        failedCount: updated!.failedCount,
        duplicate: false,
      };
    } catch (error) {
      const message =
        error instanceof Error ? error.message : "Notification send failed";
      await this.repos.adminNotificationCampaign.updateResults(campaign.id, {
        status: "FAILED",
        sentCount: 0,
        failedCount: recipientIds.length,
        errorMessage: message,
        completedAt: new Date(),
      });
      throw error;
    }
  }

  private async resolveRecipients(
    target: AdminNotificationTarget,
    userIds?: string[],
  ) {
    if (target === "ALL_CUSTOMERS") {
      return this.repos.auth.listActiveUserIdsByRole("CUSTOMER");
    }
    if (target === "ALL_VENDORS") {
      return this.repos.auth.listActiveUserIdsByRole("VENDOR");
    }

    const requested = [...new Set(userIds ?? [])];
    if (requested.length === 0) {
      throw conflict("userIds is required when target is SELECTED_USERS");
    }

    const users = await this.repos.auth.findUsersByIds(requested);
    const activeIds = new Set(
      users.filter((user) => user.isActive).map((user) => user.id),
    );
    return requested.filter((id) => activeIds.has(id));
  }
}

export class UserNotificationService {
  constructor(private readonly repos: Repositories) {}

  async list(userId: string, limit = 20, cursor?: string) {
    const offset = cursor ? Number.parseInt(cursor, 10) || 0 : 0;
    const rows = await this.repos.notification.listForUser(
      userId,
      limit + 1,
      offset,
    );
    const hasMore = rows.length > limit;
    const page = hasMore ? rows.slice(0, limit) : rows;

    return {
      data: page.map((n) => this.serialize(n)),
      nextCursor: hasMore ? String(offset + limit) : null,
    };
  }

  async unreadCount(userId: string) {
    const count = await this.repos.notification.countUnread(userId);
    return { count };
  }

  async markRead(userId: string, notificationId: string) {
    const notification = await this.repos.notification.markRead(
      notificationId,
      userId,
    );
    if (!notification) throw notFound("Notification not found");
    return {
      id: notification.id,
      readAt: notification.readAt?.toISOString(),
    };
  }

  async markAllRead(userId: string) {
    const updated = await this.repos.notification.markAllRead(userId);
    return { updated };
  }

  async delete(userId: string, notificationId: string) {
    const deleted = await this.repos.notification.deleteForUser(
      notificationId,
      userId,
    );
    if (!deleted) throw notFound("Notification not found");
    return { success: true };
  }

  private serialize(n: {
    id: string;
    type: string;
    title: string;
    body: string;
    data: unknown;
    readAt: Date | null;
    createdAt: Date;
  }) {
    return {
      id: n.id,
      type: n.type,
      title: n.title,
      body: n.body,
      data: n.data,
      readAt: n.readAt?.toISOString() ?? null,
      createdAt: n.createdAt.toISOString(),
    };
  }
}
