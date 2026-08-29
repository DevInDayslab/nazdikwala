import type { Repositories } from "../repositories/index.js";
import type { NotificationType } from "../repositories/notification.repository.js";
import type { FcmService } from "./fcm.service.js";
import type { WhatsAppService } from "./whatsapp.service.js";

type NotificationInput = {
  userId: string;
  type: NotificationType;
  title: string;
  body: string;
  data?: Record<string, unknown>;
  whatsapp?: {
    phone: string;
    text: string;
    orderId?: string;
    vendorId?: string;
  };
};

function stringifyData(data?: Record<string, unknown>) {
  return Object.fromEntries(
    Object.entries(data ?? {}).map(([key, value]) => [key, String(value)]),
  );
}

export class NotificationDispatchService {
  constructor(
    private readonly repos: Repositories,
    private readonly fcm: FcmService,
    private readonly whatsapp: WhatsAppService,
  ) {}

  async notify(input: NotificationInput) {
    const notification = await this.repos.notification.create({
      userId: input.userId,
      type: input.type,
      title: input.title,
      body: input.body,
      data: input.data,
    });

    await this.deliverPush({
      notificationId: notification.id,
      userId: input.userId,
      title: input.title,
      body: input.body,
      data: input.data,
    });

    if (input.whatsapp) {
      try {
        const waResult = await this.whatsapp.sendTextMessage({
          to: input.whatsapp.phone,
          text: input.whatsapp.text,
          orderId: input.whatsapp.orderId,
          vendorId: input.whatsapp.vendorId,
          eventType: "customer_notification",
        });
        await this.repos.notificationDelivery.create({
          notificationId: notification.id,
          userId: input.userId,
          channel: "whatsapp",
          status: waResult.sent ? "sent" : "failed",
          externalId: waResult.externalId,
          errorMessage: waResult.sent ? undefined : waResult.reason,
        });
      } catch {
        // WhatsApp fallback must not break core flows.
      }
    }

    return notification;
  }

  async notifyMany(
    userIds: string[],
    input: Omit<NotificationInput, "userId">,
  ) {
    const uniqueUserIds = [...new Set(userIds)];
    if (uniqueUserIds.length === 0) {
      return { recipientCount: 0, sentCount: 0, failedCount: 0 };
    }

    const notifications = await this.repos.notification.createMany(
      uniqueUserIds.map((userId) => ({
        userId,
        type: input.type,
        title: input.title,
        body: input.body,
        data: input.data,
      })),
    );

    const tokenRows = await this.repos.device.listActiveTokensForUsers(
      uniqueUserIds,
    );
    const tokensByUser = new Map<string, string[]>();
    for (const row of tokenRows) {
      const existing = tokensByUser.get(row.userId) ?? [];
      existing.push(row.fcmToken);
      tokensByUser.set(row.userId, existing);
    }

    let sentCount = 0;
    let failedCount = 0;
    const deliveryRows: Array<{
      notificationId: string;
      userId: string;
      channel: string;
      status: string;
      errorMessage?: string;
    }> = [];

    for (const notification of notifications) {
      const tokens = tokensByUser.get(notification.userId) ?? [];
      if (tokens.length === 0) {
        failedCount += 1;
        deliveryRows.push({
          notificationId: notification.id,
          userId: notification.userId,
          channel: "fcm",
          status: "failed",
          errorMessage: "No active device tokens",
        });
        continue;
      }

      const result = await this.fcm.sendToTokens({
        tokens,
        title: input.title,
        body: input.body,
        data: stringifyData(input.data),
      });

      if (result.invalidTokens.length > 0) {
        await this.repos.device.deactivateTokens(result.invalidTokens);
      }

      if (result.sent > 0) {
        sentCount += 1;
        deliveryRows.push({
          notificationId: notification.id,
          userId: notification.userId,
          channel: "fcm",
          status: "sent",
        });
      } else {
        failedCount += 1;
        deliveryRows.push({
          notificationId: notification.id,
          userId: notification.userId,
          channel: "fcm",
          status: "failed",
          errorMessage: "FCM delivery failed",
        });
      }
    }

    if (deliveryRows.length > 0) {
      await this.repos.notificationDelivery.createMany(deliveryRows);
    }

    return {
      recipientCount: uniqueUserIds.length,
      sentCount,
      failedCount,
    };
  }

  private async deliverPush(input: {
    notificationId: string;
    userId: string;
    title: string;
    body: string;
    data?: Record<string, unknown>;
  }) {
    try {
      const tokens = await this.repos.device.listActiveTokensForUser(
        input.userId,
      );
      if (tokens.length === 0) {
        await this.repos.notificationDelivery.create({
          notificationId: input.notificationId,
          userId: input.userId,
          channel: "fcm",
          status: "failed",
          errorMessage: "No active device tokens",
        });
        return;
      }

      const fcmResult = await this.fcm.sendToTokens({
        tokens,
        title: input.title,
        body: input.body,
        data: stringifyData(input.data),
      });

      if (fcmResult.invalidTokens.length > 0) {
        await this.repos.device.deactivateTokens(fcmResult.invalidTokens);
      }

      await this.repos.notificationDelivery.create({
        notificationId: input.notificationId,
        userId: input.userId,
        channel: "fcm",
        status: fcmResult.sent > 0 ? "sent" : "failed",
        errorMessage:
          fcmResult.sent === 0 ? "No FCM tokens delivered" : undefined,
      });
    } catch {
      // Push delivery must not break core order/booking flows.
    }
  }
}
