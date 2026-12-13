import type { Repositories } from "../repositories/index.js";
import type { FcmService } from "./fcm.service.js";
import type { WhatsAppService } from "./whatsapp.service.js";

type NotificationInput = {
  userId: string;
  type: "ORDER_UPDATE" | "RESTOCK" | "PROMOTION" | "JOB" | "BOOKING" | "SYSTEM";
  title: string;
  body: string;
  data?: Record<string, unknown>;
  androidPackage?: string;
  whatsapp?: {
    phone: string;
    text: string;
    orderId?: string;
    vendorId?: string;
  };
};

export class NotificationDispatchService {
  constructor(
    private readonly repos: Repositories,
    private readonly fcm: FcmService,
    private readonly whatsapp: WhatsAppService,
  ) {}

  private async isMuted(input: NotificationInput) {
    // A vendor's new order must always ring.
    const optional =
      (input.type === "ORDER_UPDATE" && input.data?.type !== "new_order") ||
      input.type === "PROMOTION";
    if (!optional) return false;

    try {
      const [user] = await this.repos.user.getByIds([input.userId]);
      if (!user) return false;
      return input.type === "PROMOTION"
        ? !user.offersEnabled
        : !user.orderUpdatesEnabled;
    } catch {
      return false;
    }
  }

  async notify(input: NotificationInput) {
    const notification = await this.repos.notification.create({
      userId: input.userId,
      type: input.type,
      title: input.title,
      body: input.body,
      data: input.data,
    });

    // Switched off in settings: it stays in the inbox, but nothing is sent.
    if (await this.isMuted(input)) return notification;

    try {
      const tokens = await this.repos.device.listActiveTokensForUser(
        input.userId,
      );
      if (tokens.length > 0) {
        const fcmResult = await this.fcm.sendToTokens({
          tokens,
          androidPackage: input.androidPackage,
          title: input.title,
          body: input.body,
          data: Object.fromEntries(
            Object.entries(input.data ?? {}).map(([key, value]) => [
              key,
              String(value),
            ]),
          ),
        });

        await this.repos.notificationDelivery.create({
          notificationId: notification.id,
          userId: input.userId,
          channel: "fcm",
          status: fcmResult.sent > 0 ? "sent" : "failed",
          errorMessage:
            fcmResult.sent === 0 ? "No FCM tokens delivered" : undefined,
        });
      }
    } catch {
      // Push delivery must not break core order/booking flows.
    }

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
}
