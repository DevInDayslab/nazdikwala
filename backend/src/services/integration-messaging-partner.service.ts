import type { z } from "zod";

import type { Repositories } from "../repositories/index.js";
import type { partnerSendMessageBodySchema } from "../validators/billing-baba-integration.js";
import { badRequest, notFound } from "../utils/errors.js";
import { toAbsolutePublicMediaUrl } from "../utils/integration-public-url.js";
import type { MediaService } from "./media.service.js";
import type { MessagingService } from "./messaging.service.js";
import { requirePartnerShop } from "./integration-partner-shop.js";

type SendMessageInput = z.infer<typeof partnerSendMessageBodySchema>;

const NOTIFICATION_LIMIT = 50;

/** Customer chats and the shop's notification inbox for Billing Baba. */
export class IntegrationMessagingPartnerService {
  constructor(
    private readonly repos: Repositories,
    private readonly deps: {
      messaging: MessagingService;
      media: MediaService;
    },
  ) {}

  async listConversations(integrationId: string, publicOrigin?: string) {
    const { vendorId } = await this.shop(integrationId);
    const conversations = await this.deps.messaging.listForVendor(vendorId);
    return {
      schema_version: 1,
      conversations: conversations.map((conversation) =>
        withFullPhotoUrl(conversation, publicOrigin),
      ),
    };
  }

  async getThread(
    integrationId: string,
    conversationId: string,
    publicOrigin?: string,
  ) {
    const { vendorId } = await this.shop(integrationId);
    const [conversation, messages] = await Promise.all([
      this.deps.messaging.getConversationForVendor(vendorId, conversationId),
      this.deps.messaging.listMessagesAsVendor(vendorId, conversationId),
    ]);
    return {
      schema_version: 1,
      conversation: withFullPhotoUrl(conversation, publicOrigin),
      messages,
    };
  }

  async sendMessage(
    integrationId: string,
    conversationId: string,
    input: SendMessageInput,
  ) {
    const { vendorId, ownerUserId } = await this.shop(integrationId);
    // Refuse before storing an image for a chat that is not this shop's.
    await this.deps.messaging.assertVendorAccess(vendorId, conversationId);
    const mediaAssetId = input.image
      ? await this.storeImage(ownerUserId, input.image)
      : undefined;
    const message = await this.deps.messaging.sendMessageAsVendor(
      ownerUserId,
      vendorId,
      conversationId,
      { body: input.body, mediaAssetId },
    );
    return { schema_version: 1, message };
  }

  async markRead(integrationId: string, conversationId: string) {
    const { vendorId } = await this.shop(integrationId);
    const result = await this.deps.messaging.markReadAsVendor(
      vendorId,
      conversationId,
    );
    return { schema_version: 1, ...result };
  }

  /** An image sent in one of the shop's chats. */
  async getMessageImage(
    integrationId: string,
    conversationId: string,
    assetId: string,
  ) {
    const { vendorId, ownerUserId } = await this.shop(integrationId);
    const messages = await this.deps.messaging.listMessagesAsVendor(
      vendorId,
      conversationId,
    );
    if (!messages.some((message) => message.mediaAssetId === assetId)) {
      throw notFound("Image not found in this conversation");
    }
    const content = await this.deps.media.readContent(
      ownerUserId,
      assetId,
      vendorId,
    );
    return {
      schema_version: 1,
      mime_type: content.mimeType,
      content_base64: content.bytes.toString("base64"),
    };
  }

  /** The shop owner's inbox, filtered the same way as the vendor web. */
  async listNotifications(integrationId: string) {
    const { ownerUserId, orderInboxEnabled } = await this.shop(integrationId);
    const rows = await this.repos.notification.listForUser(
      ownerUserId,
      NOTIFICATION_LIMIT,
    );
    const visible = rows.filter((row) => {
      if (orderInboxEnabled) return true;
      const data = (row.data ?? {}) as Record<string, unknown>;
      return row.type !== "ORDER_UPDATE" && data.type !== "new_order";
    });
    return {
      schema_version: 1,
      notifications: visible.map((row) => ({
        id: row.id,
        type: row.type,
        title: row.title,
        body: row.body,
        data: row.data ?? null,
        read_at: row.readAt?.toISOString() ?? null,
        created_at: row.createdAt.toISOString(),
      })),
    };
  }

  private shop(integrationId: string) {
    return requirePartnerShop(this.repos, integrationId);
  }

  private async storeImage(
    ownerUserId: string,
    image: NonNullable<SendMessageInput["image"]>,
  ) {
    const bytes = Buffer.from(image.content_base64, "base64");
    if (bytes.byteLength === 0) {
      throw badRequest("The image is empty");
    }
    const intent = await this.deps.media.createUploadIntent(ownerUserId, {
      purpose: "generic",
      contentType: image.content_type,
      byteSize: bytes.byteLength,
    });
    await this.deps.media.uploadContent(
      ownerUserId,
      intent.assetId,
      bytes,
      image.content_type,
    );
    return intent.assetId;
  }
}

/**
 * Uploaded photos are stored as `/v1/media/…` paths. Our own apps know this
 * server's address, but Billing Baba does not, so it needs the full URL.
 */
function withFullPhotoUrl<T extends { customerImageUrl: string | null }>(
  conversation: T,
  publicOrigin: string | undefined,
): T {
  return {
    ...conversation,
    customerImageUrl: toAbsolutePublicMediaUrl(
      publicOrigin,
      conversation.customerImageUrl,
    ),
  };
}
