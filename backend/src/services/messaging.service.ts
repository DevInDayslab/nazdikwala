import { messagingHub } from "../realtime/messaging-hub.js";
import { presenceHub } from "../realtime/presence-hub.js";
import type { Repositories } from "../repositories/index.js";
import type { MessagingRepository } from "../repositories/messaging.repository.js";
import {
  decodeChatMedia,
  encodeChatMedia,
} from "../utils/chat-media.js";
import { badRequest, forbidden, notFound } from "../utils/errors.js";
import { toPublicMediaUrl } from "../utils/media-url.js";
import type { NotificationDispatchService } from "./notification-dispatch.service.js";
import type { P2pChatService } from "./p2p-chat.service.js";

const INDIA_TIME_ZONE = "Asia/Kolkata";

function formatMessageTimeLabel(date: Date): string {
  return date.toLocaleTimeString("en-IN", {
    timeZone: INDIA_TIME_ZONE,
    hour: "numeric",
    minute: "2-digit",
    hour12: true,
  });
}

function formatRelativeTime(date: Date | null): string {
  if (!date) return "";
  const diffMs = Date.now() - date.getTime();
  const diffMinutes = Math.floor(diffMs / 60_000);
  if (diffMinutes < 1) return "now";
  if (diffMinutes < 60) return `${diffMinutes}m`;
  const diffHours = Math.floor(diffMinutes / 60);
  if (diffHours < 24) return `${diffHours}h`;
  const diffDays = Math.floor(diffHours / 24);
  if (diffDays < 7) return `${diffDays}d`;
  return date.toLocaleDateString("en-IN", {
    timeZone: INDIA_TIME_ZONE,
    day: "numeric",
    month: "short",
  });
}

function initialsFromName(name: string | null | undefined): string {
  const parts = (name ?? "Customer").trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return "C";
  if (parts.length === 1) return parts[0]!.slice(0, 2).toUpperCase();
  return `${parts[0]![0] ?? ""}${parts[1]![0] ?? ""}`.toUpperCase();
}

export class MessagingService {
  constructor(
    private readonly repos: Repositories,
    private readonly notify?: NotificationDispatchService,
    private readonly p2p?: P2pChatService,
  ) {}

  private async isP2p(conversationId: string) {
    const conversation = await this.repos.messaging.findConversationById(conversationId);
    return conversation?.type === "p2p";
  }

  /** P2P rows are opt-in: released app versions cannot parse them. */
  async listForCustomer(userId: string, includeP2p = false) {
    const p2p = includeP2p ? ((await this.p2p?.list(userId)) ?? []) : [];
    const shops = await this.listShops(userId);
    return [...shops, ...p2p].sort((a, b) =>
      (b.lastMessageAt ?? "").localeCompare(a.lastMessageAt ?? ""),
    );
  }

  private async listShops(userId: string) {
    const rows = await this.repos.messaging.listForCustomer(userId);
    return rows.map((row) => ({
      id: row.id,
      vendorId: row.vendorId!,
      vendorName: row.vendorName,
      vendorImageUrl: row.vendorImageUrl,
      vendorPhone: row.vendorPhone,
      orderId: row.orderId,
      orderNumber: row.orderNumber,
      lastMessagePreview: row.lastMessagePreview ?? "",
      lastMessageAt: row.lastMessageAt?.toISOString() ?? null,
      timeLabel: formatRelativeTime(row.lastMessageAt),
      unreadCount: row.unreadCount ?? 0,
      isRead: (row.unreadCount ?? 0) === 0,
      kind: row.orderId ? "ORDER" : "SELLER",
      peerIsOnline: presenceHub.isVendorOnline(row.vendorId!),
      shopIsOpen: row.vendorOperationalStatus === "OPEN",
    }));
  }

  async listForVendor(vendorId: string) {
    const rows = await this.repos.messaging.listForVendor(vendorId);
    return rows.map((row) => ({
      id: row.id,
      customerUserId: row.customerUserId,
      customerName: row.customerName ?? "Customer",
      customerPhone: row.customerPhone,
      customerImageUrl: toPublicMediaUrl(row.customerImageUrl),
      customerInitials: initialsFromName(row.customerName),
      orderId: row.orderId,
      orderNumber: row.orderNumber,
      lastMessagePreview: row.lastMessagePreview ?? "",
      lastMessageAt: row.lastMessageAt?.toISOString() ?? null,
      timeLabel: formatRelativeTime(row.lastMessageAt),
      unreadCount: row.unreadCount ?? 0,
      isUnread: (row.unreadCount ?? 0) > 0,
      peerIsOnline: presenceHub.isCustomerOnline(row.customerUserId),
    }));
  }

  async getOrCreateConversation(
    userId: string,
    input: { vendorId?: string; orderId?: string },
  ) {
    let vendorId = input.vendorId;
    let orderId = input.orderId ?? null;

    if (orderId) {
      const order = await this.repos.order.findById(orderId);
      if (!order) throw notFound("Order not found");
      if (order.userId !== userId) {
        throw forbidden("You do not have access to this order");
      }
      vendorId = order.vendorId;
      orderId = order.id;
    }

    if (!vendorId) {
      throw badRequest("vendorId or orderId is required");
    }

    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) throw notFound("Vendor not found");

    let conversation =
      await this.repos.messaging.findConversationByCustomerAndVendor(
        userId,
        vendorId,
      );

    if (conversation?.blockedByCustomerAt) {
      throw forbidden("You have blocked this shop");
    }

    if (!conversation) {
      conversation = await this.repos.messaging.createConversation({
        customerUserId: userId,
        vendorId,
        orderId,
      });
    } else if (orderId && conversation.orderId !== orderId) {
      conversation =
        (await this.repos.messaging.updateConversationOrderContext(
          conversation.id,
          orderId,
        )) ?? conversation;
    }

    return this.mapCustomerConversationDetail(
      await this.repos.messaging.getConversationDetailForCustomer(
        conversation.id,
      ),
    );
  }

  async getConversationForCustomer(userId: string, conversationId: string) {
    if (await this.isP2p(conversationId)) return this.p2p!.detail(userId, conversationId);
    const detail =
      await this.repos.messaging.getConversationDetailForCustomer(
        conversationId,
      );
    if (!detail || detail.customerUserId !== userId) {
      throw notFound("Conversation not found");
    }
    await this.assertNotBlockedBySelf(conversationId, "CUSTOMER");
    return this.mapCustomerConversationDetail(detail);
  }

  async getConversationForVendor(vendorId: string, conversationId: string) {
    const detail =
      await this.repos.messaging.getConversationDetailForVendor(conversationId);
    if (!detail || detail.vendorId !== vendorId) {
      throw notFound("Conversation not found");
    }
    await this.assertNotBlockedBySelf(conversationId, "VENDOR");
    return this.mapVendorConversationDetail(detail);
  }

  async assertCustomerAccess(userId: string, conversationId: string) {
    if (await this.isP2p(conversationId)) return this.p2p!.assertAccess(userId, conversationId);
    const conversation = await this.repos.messaging.findConversationById(
      conversationId,
    );
    if (!conversation || conversation.customerUserId !== userId) {
      throw notFound("Conversation not found");
    }
  }

  async streamKey(conversationId: string, userId: string) {
    return (await this.isP2p(conversationId)) ? `${conversationId}:${userId}` : conversationId;
  }

  async assertVendorAccess(vendorId: string, conversationId: string) {
    const conversation = await this.repos.messaging.findConversationById(
      conversationId,
    );
    if (!conversation || conversation.vendorId !== vendorId) {
      throw notFound("Conversation not found");
    }
  }

  async listMessagesAsCustomer(userId: string, conversationId: string) {
    if (await this.isP2p(conversationId)) return this.p2p!.messages(userId, conversationId);
    const conversation = await this.repos.messaging.findConversationById(
      conversationId,
    );
    if (
      !conversation ||
      conversation.customerUserId !== userId ||
      conversation.blockedByCustomerAt
    ) {
      throw notFound("Conversation not found");
    }
    return this.mapMessages(
      await this.repos.messaging.listMessages(conversationId),
      {
        customerLastReadAt: conversation.customerLastReadAt,
        vendorLastReadAt: conversation.vendorLastReadAt,
      },
      "CUSTOMER",
    );
  }

  async listMessagesAsVendor(vendorId: string, conversationId: string) {
    const conversation = await this.repos.messaging.findConversationById(
      conversationId,
    );
    if (
      !conversation ||
      conversation.vendorId !== vendorId ||
      conversation.blockedByVendorAt
    ) {
      throw notFound("Conversation not found");
    }
    return this.mapMessages(
      await this.repos.messaging.listMessages(conversationId),
      {
        customerLastReadAt: conversation.customerLastReadAt,
        vendorLastReadAt: conversation.vendorLastReadAt,
      },
      "VENDOR",
    );
  }

  /** Either side having blocked the other ends messaging in both directions. */
  private assertCanSend(conversation: {
    blockedByCustomerAt: Date | null;
    blockedByVendorAt: Date | null;
  }) {
    if (conversation.blockedByCustomerAt || conversation.blockedByVendorAt) {
      throw forbidden("You can no longer send messages in this conversation");
    }
  }

  private async assertNotBlockedBySelf(
    conversationId: string,
    side: "CUSTOMER" | "VENDOR",
  ) {
    const conversation =
      await this.repos.messaging.findConversationById(conversationId);
    const blockedAt =
      side === "CUSTOMER"
        ? conversation?.blockedByCustomerAt
        : conversation?.blockedByVendorAt;
    if (!conversation || blockedAt) {
      throw notFound("Conversation not found");
    }
  }

  /**
   * Customer blocks a shop: the conversation disappears for the customer and
   * messaging stops both ways. A report is filed so the moderation team is
   * notified (App Store guideline 1.2).
   */
  async blockAsCustomer(userId: string, conversationId: string) {
    const conversation =
      await this.repos.messaging.findConversationById(conversationId);
    if (!conversation || conversation.customerUserId !== userId) {
      throw notFound("Conversation not found");
    }
    if (!conversation.blockedByCustomerAt) {
      await this.repos.messaging.setBlocked(conversationId, "CUSTOMER");
      await this.repos.report.create({
        reporterUserId: userId,
        vendorId: conversation.vendorId!,
        reason: "harassment",
        details: `Blocked by customer from chat (conversation ${conversationId}).`,
      });
    }
    return { blocked: true };
  }

  /** Vendor blocks a customer; mirrors [blockAsCustomer]. */
  async blockAsVendor(
    userId: string,
    vendorId: string,
    conversationId: string,
  ) {
    const conversation =
      await this.repos.messaging.findConversationById(conversationId);
    if (!conversation || conversation.vendorId !== vendorId) {
      throw notFound("Conversation not found");
    }
    if (!conversation.blockedByVendorAt) {
      await this.repos.messaging.setBlocked(conversationId, "VENDOR");
      await this.repos.report.create({
        reporterUserId: userId,
        vendorId,
        reportedUserId: conversation.customerUserId,
        reason: "harassment",
        details: `Blocked by vendor from chat (conversation ${conversationId}).`,
      });
    }
    return { blocked: true };
  }

  async sendMessageAsCustomer(
    userId: string,
    conversationId: string,
    input: { body?: string; mediaAssetId?: string },
  ) {
    if (await this.isP2p(conversationId)) {
      return this.p2p!.send(userId, conversationId, input.body);
    }
    const conversation = await this.repos.messaging.findConversationById(
      conversationId,
    );
    if (!conversation || conversation.customerUserId !== userId) {
      throw notFound("Conversation not found");
    }
    this.assertCanSend(conversation);

    const storedBody = await this.resolveStoredBody(userId, input);
    const message = await this.repos.messaging.insertMessage({
      conversationId,
      senderUserId: userId,
      senderRole: "CUSTOMER",
      body: storedBody,
    });

    const mapped = this.mapMessage(message, false);
    await this.notifyVendorOfCustomerMessage(conversation, mapped);
    this.publishMessageCreated(conversation, mapped);
    return mapped;
  }

  async sendMessageAsVendor(
    userId: string,
    vendorId: string,
    conversationId: string,
    input: { body?: string; mediaAssetId?: string },
  ) {
    const conversation = await this.repos.messaging.findConversationById(
      conversationId,
    );
    if (!conversation || conversation.vendorId !== vendorId) {
      throw notFound("Conversation not found");
    }
    this.assertCanSend(conversation);

    const storedBody = await this.resolveStoredBody(userId, input);
    const message = await this.repos.messaging.insertMessage({
      conversationId,
      senderUserId: userId,
      senderRole: "VENDOR",
      body: storedBody,
    });

    const mapped = this.mapMessage(message, false);
    await this.notifyCustomerOfVendorMessage(conversation, mapped);
    this.publishMessageCreated(conversation, mapped);
    return mapped;
  }

  private async notifyCustomerOfVendorMessage(
    conversation: NonNullable<
      Awaited<ReturnType<MessagingRepository["findConversationById"]>>
    >,
    message: ReturnType<MessagingService["mapMessage"]>,
  ) {
    const vendor = await this.repos.vendor.findById(conversation.vendorId!);
    const vendorName = vendor?.name?.trim() || "Store";
    const preview = message.mediaUrl
      ? message.body.trim() || "Photo"
      : message.body.trim();

    const input = {
      userId: conversation.customerUserId,
      type: "SYSTEM" as const,
      title: vendorName,
      body: preview.slice(0, 240),
      data: {
        type: "customer_message",
        conversationId: conversation.id,
        vendorId: conversation.vendorId!,
        screen: "messages",
      },
    };

    try {
      if (this.notify) {
        await this.notify.notify(input);
      } else {
        await this.repos.notification.create(input);
      }
    } catch {
      // Inbox notification must not break chat delivery.
    }
  }

  private async resolveStoredBody(
    userId: string,
    input: { body?: string; mediaAssetId?: string },
  ) {
    const caption = input.body?.trim() ?? "";
    if (!input.mediaAssetId) {
      if (!caption) throw badRequest("Message body is required");
      return caption;
    }

    const asset = await this.repos.media.findOwnedByUser(
      input.mediaAssetId,
      userId,
    );
    if (!asset || asset.status !== "UPLOADED" || !asset.url) {
      throw badRequest("Media asset is not available");
    }

    return encodeChatMedia({
      assetId: asset.id,
      url: asset.url,
      caption,
    });
  }

  private async notifyVendorOfCustomerMessage(
    conversation: NonNullable<
      Awaited<ReturnType<MessagingRepository["findConversationById"]>>
    >,
    message: ReturnType<MessagingService["mapMessage"]>,
  ) {
    const vendor = await this.repos.vendor.findById(conversation.vendorId!);
    if (!vendor?.ownerUserId) return;

    const customer = await this.repos.user.getById(conversation.customerUserId);
    const customerName = customer?.name?.trim() || "Customer";
    const preview = message.mediaUrl
      ? message.body.trim() || "Photo"
      : message.body.trim();

    const input = {
      userId: vendor.ownerUserId,
      type: "SYSTEM" as const,
      title: `Message from ${customerName}`,
      body: preview.slice(0, 240),
      data: {
        type: "vendor_message",
        conversationId: conversation.id,
        vendorId: conversation.vendorId!,
      },
    };

    try {
      if (this.notify) {
        await this.notify.notify(input);
      } else {
        await this.repos.notification.create(input);
      }
    } catch {
      // Inbox notification must not break chat delivery.
    }
  }

  private publishMessageCreated(
    conversation: NonNullable<
      Awaited<ReturnType<MessagingRepository["findConversationById"]>>
    >,
    message: ReturnType<MessagingService["mapMessage"]>,
  ) {
    messagingHub.publishMessage({
      type: "message.created",
      conversationId: conversation.id,
      customerUserId: conversation.customerUserId,
      vendorId: conversation.vendorId!,
      message,
      preview: message.mediaUrl
        ? message.body.trim() || "Photo"
        : message.body,
      lastMessageAt: message.createdAt,
    });
  }

  private publishConversationRead(
    conversation: NonNullable<
      Awaited<ReturnType<MessagingRepository["findConversationById"]>>
    >,
    readerRole: "CUSTOMER" | "VENDOR",
    readAt: Date,
  ) {
    messagingHub.publishRead({
      type: "conversation.read",
      conversationId: conversation.id,
      customerUserId: conversation.customerUserId,
      vendorId: conversation.vendorId!,
      readerRole,
      readAt: readAt.toISOString(),
    });
  }

  async markReadAsCustomer(userId: string, conversationId: string) {
    if (await this.isP2p(conversationId)) return this.p2p!.markRead(userId, conversationId);
    const conversation = await this.repos.messaging.findConversationById(
      conversationId,
    );
    if (!conversation || conversation.customerUserId !== userId) {
      throw notFound("Conversation not found");
    }

    const readAt = new Date();
    await this.repos.messaging.markCustomerRead(conversationId, readAt);
    this.publishConversationRead(conversation, "CUSTOMER", readAt);
    return { readAt: readAt.toISOString() };
  }

  async markReadAsVendor(vendorId: string, conversationId: string) {
    const conversation = await this.repos.messaging.findConversationById(
      conversationId,
    );
    if (!conversation || conversation.vendorId !== vendorId) {
      throw notFound("Conversation not found");
    }

    const readAt = new Date();
    await this.repos.messaging.markVendorRead(conversationId, readAt);
    this.publishConversationRead(conversation, "VENDOR", readAt);
    return { readAt: readAt.toISOString() };
  }

  private mapCustomerConversationDetail(
    detail: Awaited<
      ReturnType<MessagingRepository["getConversationDetailForCustomer"]>
    >,
  ) {
    if (!detail) throw notFound("Conversation not found");
    return {
      id: detail.id,
      vendorId: detail.vendorId!,
      vendorName: detail.vendorName,
      vendorImageUrl: detail.vendorImageUrl,
      vendorPhone: detail.vendorPhone,
      orderId: detail.orderId,
      orderNumber: detail.orderNumber,
      kind: detail.orderId ? "ORDER" : "SELLER",
      peerIsOnline: presenceHub.isVendorOnline(detail.vendorId!),
      shopIsOpen: detail.vendorOperationalStatus === "OPEN",
    };
  }

  private mapVendorConversationDetail(
    detail: Awaited<
      ReturnType<MessagingRepository["getConversationDetailForVendor"]>
    >,
  ) {
    if (!detail) throw notFound("Conversation not found");
    return {
      id: detail.id,
      customerUserId: detail.customerUserId,
      customerName: detail.customerName ?? "Customer",
      customerPhone: detail.customerPhone,
      customerImageUrl: toPublicMediaUrl(detail.customerImageUrl),
      customerInitials: initialsFromName(detail.customerName),
      orderId: detail.orderId,
      orderNumber: detail.orderNumber,
      peerIsOnline: presenceHub.isCustomerOnline(detail.customerUserId),
    };
  }

  private mapMessages(
    rows: Awaited<ReturnType<MessagingRepository["listMessages"]>>,
    conversation: {
      customerLastReadAt: Date | null;
      vendorLastReadAt: Date | null;
    },
    viewerRole: "CUSTOMER" | "VENDOR",
  ) {
    const viewerReadAt =
      viewerRole === "CUSTOMER"
        ? conversation.customerLastReadAt
        : conversation.vendorLastReadAt;
    const peerReadAt =
      viewerRole === "CUSTOMER"
        ? conversation.vendorLastReadAt
        : conversation.customerLastReadAt;

    return rows.map((message) => {
      const isOwn =
        viewerRole === "CUSTOMER"
          ? message.senderRole === "CUSTOMER"
          : message.senderRole === "VENDOR";

      let isRead = false;
      if (message.senderRole === "SYSTEM") {
        isRead = true;
      } else if (isOwn) {
        isRead = peerReadAt ? message.createdAt <= peerReadAt : false;
      } else {
        isRead = viewerReadAt ? message.createdAt <= viewerReadAt : false;
      }

      return this.mapMessage(message, isRead);
    });
  }

  private mapMessage(
    message: Awaited<ReturnType<MessagingRepository["listMessages"]>>[number],
    isRead: boolean,
  ) {
    const decoded = decodeChatMedia(message.body);
    return {
      id: message.id,
      senderRole: message.senderRole,
      body: decoded.body,
      mediaAssetId: decoded.mediaAssetId ?? null,
      mediaUrl: decoded.mediaUrl ?? null,
      createdAt: message.createdAt.toISOString(),
      timeLabel: formatMessageTimeLabel(message.createdAt),
      isRead,
    };
  }
}
