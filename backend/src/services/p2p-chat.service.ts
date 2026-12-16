import { messagingHub } from "../realtime/messaging-hub.js";
import type { Repositories } from "../repositories/index.js";
import type { ListingRow } from "../repositories/listing.repository.js";
import { badRequest, conflict, forbidden, notFound } from "../utils/errors.js";
import { toPublicMediaUrl } from "../utils/media-url.js";
import type { ListingService } from "./listing.service.js";
import { effectiveStatus } from "./listing.service.js";
import type { NotificationDispatchService } from "./notification-dispatch.service.js";

const CUSTOMER_APP = "com.gloxal.customer";

type Conversation = NonNullable<
  Awaited<ReturnType<Repositories["messaging"]["findConversationById"]>>
>;
type Message = Awaited<ReturnType<Repositories["messaging"]["listMessages"]>>[number];

const timeLabel = (date: Date) =>
  date.toLocaleTimeString("en-IN", {
    timeZone: "Asia/Kolkata",
    hour: "numeric",
    minute: "2-digit",
    hour12: true,
  });

/**
 * A P2P thread stores the smaller user id in [customerUserId] and the other in
 * [peerUserId]; the customer and vendor timestamp columns follow that order.
 */
function sides(conversation: Conversation, userId: string) {
  const first = conversation.customerUserId === userId;
  if (!first && conversation.peerUserId !== userId) throw notFound("Conversation not found");
  return {
    peerId: first ? conversation.peerUserId! : conversation.customerUserId,
    side: first ? ("CUSTOMER" as const) : ("VENDOR" as const),
    myReadAt: first ? conversation.customerLastReadAt : conversation.vendorLastReadAt,
    peerReadAt: first ? conversation.vendorLastReadAt : conversation.customerLastReadAt,
  };
}

function listingSummary(row: ListingRow | null | undefined, userId: string) {
  if (!row) return null;
  return {
    id: row.id,
    title: row.title,
    price: row.price,
    isFree: row.isFree,
    imageUrl: toPublicMediaUrl(row.images[0]) ?? null,
    status: effectiveStatus(row),
    isMine: row.sellerId === userId,
  };
}

export class P2pChatService {
  constructor(
    private readonly repos: Repositories,
    private readonly listings: ListingService,
    private readonly notify?: NotificationDispatchService,
  ) {}

  /** Opens the one thread with the seller and points it at [listingId]. */
  async start(userId: string, listingId: string) {
    await this.listings.requireTerms(userId);
    const listing = await this.repos.listing.findById(listingId);
    if (!listing || listing.status === "removed" || listing.status === "under_review") {
      throw notFound("Listing not found");
    }
    if (listing.sellerId === userId) throw badRequest("This is your own ad");
    if (effectiveStatus(listing) !== "active") throw conflict("This item is no longer available");
    if (await this.repos.listing.isBlockedEitherWay(userId, listing.sellerId)) {
      throw forbidden("You can't message this user");
    }

    const [first, second] = [userId, listing.sellerId].sort() as [string, string];
    const conversation = await this.repos.messaging.findOrCreateP2p(first, second);
    await this.repos.messaging.setActiveListing(conversation.id, listing.id);

    const lastCard = await this.repos.messaging.lastListingCard(conversation.id);
    if (lastCard?.listingId !== listing.id) {
      const card = await this.repos.messaging.insertMessage({
        conversationId: conversation.id,
        senderUserId: userId,
        senderRole: "CUSTOMER",
        body: `Asking about: ${listing.title}`,
        messageType: "listing_card",
        listingId: listing.id,
      });
      this.publish(conversation, card, listing);
    }
    return this.detail(userId, conversation.id);
  }

  /** Public facts that help judge who you are dealing with. Never contact details. */
  private async peerDetails(peerId: string, since: Date) {
    const [live, sold] = await Promise.all([
      this.repos.listing.countLive(peerId),
      this.repos.listing.countSold(peerId),
    ]);
    const month = since.toLocaleDateString("en-IN", {
      month: "short",
      year: "numeric",
      timeZone: "Asia/Kolkata",
    });
    return `Member since ${month} • ${live} live • ${sold} sold`;
  }

  async list(userId: string) {
    const rows = await this.repos.messaging.listP2p(userId);
    const byId = new Map(
      (
        await this.repos.listing.findManyByIds(
          rows.flatMap((row) => (row.activeListingId ? [row.activeListingId] : [])),
        )
      ).map((listing) => [listing.id, listing]),
    );
    const blockedByMe = new Set(
      (await this.repos.listing.listBlocked(userId)).map((row) => row.userId),
    );
    const canSend = await Promise.all(
      rows.map(async (row) => !(await this.repos.listing.isBlockedEitherWay(userId, row.peerId))),
    );
    const details = await Promise.all(
      rows.map((row) => this.peerDetails(row.peerId, row.peerSince)),
    );
    return rows.map((row, index) => ({
      peerDetails: details[index]!,
      canSend: canSend[index]!,
      blockedByMe: blockedByMe.has(row.peerId),
      id: row.id,
      type: "p2p" as const,
      vendorId: "",
      vendorName: row.peerName?.trim() || "Gloxal user",
      vendorImageUrl: toPublicMediaUrl(row.peerImageUrl),
      peerUserId: row.peerId,
      listing: listingSummary(byId.get(row.activeListingId ?? ""), userId),
      lastMessagePreview: row.lastMessagePreview ?? "",
      lastMessageAt: row.lastMessageAt ? new Date(row.lastMessageAt).toISOString() : null,
      timeLabel: "",
      unreadCount: row.unreadCount,
      isRead: row.unreadCount === 0,
      kind: "BUY_SELL",
    }));
  }

  private async conversation(userId: string, conversationId: string) {
    const conversation = await this.repos.messaging.findConversationById(conversationId);
    if (!conversation || conversation.type !== "p2p") throw notFound("Conversation not found");
    return { conversation, ...sides(conversation, userId) };
  }

  async detail(userId: string, conversationId: string) {
    const { conversation, peerId } = await this.conversation(userId, conversationId);
    const peer = await this.repos.user.getById(peerId);
    const blocked = await this.repos.listing.isBlockedEitherWay(userId, peerId);
    const blockedByMe = (await this.repos.listing.listBlocked(userId)).some(
      (row) => row.userId === peerId,
    );
    const listing = conversation.activeListingId
      ? await this.repos.listing.findById(conversation.activeListingId)
      : null;
    return {
      id: conversation.id,
      type: "p2p" as const,
      vendorId: "",
      vendorName: peer?.name?.trim() || "Gloxal user",
      vendorImageUrl: toPublicMediaUrl(peer?.profileImageUrl),
      peerUserId: peerId,
      listing: listingSummary(listing, userId),
      peerDetails: peer ? await this.peerDetails(peer.id, peer.createdAt) : null,
      canSend: !blocked,
      blockedByMe,
      kind: "BUY_SELL",
    };
  }

  async messages(userId: string, conversationId: string) {
    const { myReadAt, peerReadAt } = await this.conversation(userId, conversationId);
    const rows = await this.repos.messaging.listMessages(conversationId);
    const cards = new Map(
      (
        await this.repos.listing.findManyByIds(
          rows.flatMap((row) => (row.listingId ? [row.listingId] : [])),
        )
      ).map((listing) => [listing.id, listing]),
    );
    return rows.map((row) => {
      const isOwn = row.senderUserId === userId;
      const readAt = isOwn ? peerReadAt : myReadAt;
      return this.map(row, userId, cards.get(row.listingId ?? ""), readAt != null && row.createdAt <= readAt);
    });
  }

  async send(userId: string, conversationId: string, body: string | undefined) {
    const { conversation, peerId } = await this.conversation(userId, conversationId);
    if (await this.repos.listing.isBlockedEitherWay(userId, peerId)) {
      throw forbidden("You can no longer send messages in this conversation");
    }
    const text = body?.trim();
    if (!text) throw badRequest("Message body is required");
    const message = await this.repos.messaging.insertMessage({
      conversationId,
      senderUserId: userId,
      senderRole: "CUSTOMER",
      body: text,
    });
    this.publish(conversation, message, null);
    await this.push(userId, peerId, conversationId, text);
    return this.map(message, userId, null, false);
  }

  async markRead(userId: string, conversationId: string) {
    const { side, peerId } = await this.conversation(userId, conversationId);
    const readAt = new Date();
    if (side === "CUSTOMER") {
      await this.repos.messaging.markCustomerRead(conversationId, readAt);
    } else {
      await this.repos.messaging.markVendorRead(conversationId, readAt);
    }
    messagingHub.publishToUser(peerId, {
      type: "conversation.read",
      conversationId,
      customerUserId: peerId,
      vendorId: "",
      readerRole: "VENDOR",
      readAt: readAt.toISOString(),
    });
    return { readAt: readAt.toISOString() };
  }

  async assertAccess(userId: string, conversationId: string) {
    await this.conversation(userId, conversationId);
  }

  /** Roles are relative to the viewer: "CUSTOMER" means "mine". */
  private map(row: Message, viewerId: string, listing: ListingRow | null | undefined, isRead: boolean) {
    return {
      id: row.id,
      senderRole: row.senderUserId === viewerId ? "CUSTOMER" : "VENDOR",
      body: row.body,
      mediaAssetId: null,
      mediaUrl: null,
      messageType: row.messageType,
      listing: listingSummary(listing, viewerId),
      createdAt: row.createdAt.toISOString(),
      timeLabel: timeLabel(row.createdAt),
      isRead,
    };
  }

  private publish(conversation: Conversation, message: Message, listing: ListingRow | null) {
    for (const userId of [conversation.customerUserId, conversation.peerUserId!]) {
      messagingHub.publishToUser(userId, {
        type: "message.created",
        conversationId: conversation.id,
        customerUserId: userId,
        vendorId: "",
        message: this.map(message, userId, listing, false),
        preview: message.body,
        lastMessageAt: message.createdAt.toISOString(),
      });
    }
  }

  private async push(senderId: string, peerId: string, conversationId: string, text: string) {
    const sender = await this.repos.user.getById(senderId);
    try {
      await this.notify?.notify({
        userId: peerId,
        type: "SYSTEM",
        title: sender?.name?.trim() || "New message",
        body: text.slice(0, 240),
        data: { type: "p2p_message", conversationId, screen: "messages" },
        androidPackage: CUSTOMER_APP,
      });
    } catch {
      // Inbox notification must not break chat delivery.
    }
  }
}
