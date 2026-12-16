import { and, desc, eq, gt, isNull, like, or, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  conversations,
  messages,
  orders,
  users,
  vendors,
} from "../db/schema/index.js";
import { chatMediaLikePattern, chatMediaPreview } from "../utils/chat-media.js";

export class MessagingRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findConversationByCustomerAndVendor(
    customerUserId: string,
    vendorId: string,
  ) {
    const rows = await this.db
      .select()
      .from(conversations)
      .where(
        and(
          eq(conversations.customerUserId, customerUserId),
          eq(conversations.vendorId, vendorId),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findConversationById(conversationId: string) {
    const rows = await this.db
      .select()
      .from(conversations)
      .where(eq(conversations.id, conversationId))
      .limit(1);
    return rows[0] ?? null;
  }

  async createConversation(input: {
    customerUserId: string;
    vendorId: string;
    orderId?: string | null;
  }) {
    const rows = await this.db
      .insert(conversations)
      .values({
        customerUserId: input.customerUserId,
        vendorId: input.vendorId,
        orderId: input.orderId ?? null,
      })
      .returning();
    return rows[0]!;
  }

  async findOrCreateP2p(firstUserId: string, secondUserId: string) {
    await this.db
      .insert(conversations)
      .values({ type: "p2p", customerUserId: firstUserId, peerUserId: secondUserId })
      .onConflictDoNothing();
    const rows = await this.db
      .select()
      .from(conversations)
      .where(
        and(
          eq(conversations.customerUserId, firstUserId),
          eq(conversations.peerUserId, secondUserId),
        ),
      )
      .limit(1);
    return rows[0]!;
  }

  async setActiveListing(conversationId: string, listingId: string) {
    await this.db
      .update(conversations)
      .set({ activeListingId: listingId })
      .where(eq(conversations.id, conversationId));
  }

  async lastListingCard(conversationId: string) {
    const rows = await this.db
      .select()
      .from(messages)
      .where(
        and(
          eq(messages.conversationId, conversationId),
          eq(messages.messageType, "listing_card"),
        ),
      )
      .orderBy(desc(messages.createdAt))
      .limit(1);
    return rows[0] ?? null;
  }

  async listP2p(userId: string, limit = 50) {
    const peerId = sql<string>`CASE WHEN ${conversations.customerUserId} = ${userId}
      THEN ${conversations.peerUserId} ELSE ${conversations.customerUserId} END`;
    const unreadCount = sql<number>`(
      SELECT COUNT(*)::int
      FROM ${messages} m
      WHERE m.conversation_id = ${conversations.id}
        AND m.sender_user_id IS DISTINCT FROM ${userId}
        AND m.created_at > COALESCE(
          CASE WHEN ${conversations.customerUserId} = ${userId}
            THEN ${conversations.customerLastReadAt}
            ELSE ${conversations.vendorLastReadAt} END,
          'epoch'::timestamptz)
    )`;
    return this.db
      .select({
        id: conversations.id,
        activeListingId: conversations.activeListingId,
        lastMessagePreview: conversations.lastMessagePreview,
        lastMessageAt: conversations.lastMessageAt,
        peerId,
        peerName: users.name,
        peerImageUrl: users.profileImageUrl,
        peerSince: users.createdAt,
        unreadCount,
      })
      .from(conversations)
      .innerJoin(users, sql`${users.id} = ${peerId}`)
      .where(
        and(
          eq(conversations.type, "p2p"),
          or(eq(conversations.customerUserId, userId), eq(conversations.peerUserId, userId)),
        ),
      )
      .orderBy(desc(conversations.lastMessageAt))
      .limit(limit);
  }

  async updateConversationOrderContext(
    conversationId: string,
    orderId: string | null,
  ) {
    const rows = await this.db
      .update(conversations)
      .set({ orderId })
      .where(eq(conversations.id, conversationId))
      .returning();
    return rows[0] ?? null;
  }

  async listForCustomer(customerUserId: string, limit = 50) {
    const unreadCountSql = sql<number>`(
      SELECT COUNT(*)::int
      FROM ${messages} m
      WHERE m.conversation_id = ${conversations.id}
        AND m.sender_role = 'VENDOR'
        AND (
          ${conversations.customerLastReadAt} IS NULL
          OR m.created_at > ${conversations.customerLastReadAt}
        )
    )`;

    return this.db
      .select({
        id: conversations.id,
        vendorId: conversations.vendorId,
        orderId: conversations.orderId,
        lastMessagePreview: conversations.lastMessagePreview,
        lastMessageAt: conversations.lastMessageAt,
        customerLastReadAt: conversations.customerLastReadAt,
        vendorName: vendors.name,
        vendorImageUrl: vendors.imageUrl,
        vendorPhone: vendors.phone,
        vendorOperationalStatus: vendors.operationalStatus,
        orderNumber: orders.orderNumber,
        unreadCount: unreadCountSql,
      })
      .from(conversations)
      .innerJoin(vendors, eq(vendors.id, conversations.vendorId))
      .leftJoin(orders, eq(orders.id, conversations.orderId))
      .where(
        and(
          eq(conversations.customerUserId, customerUserId),
          isNull(conversations.blockedByCustomerAt),
        ),
      )
      .orderBy(desc(conversations.lastMessageAt), desc(conversations.createdAt))
      .limit(limit);
  }

  async setBlocked(conversationId: string, side: "CUSTOMER" | "VENDOR") {
    const now = new Date();
    const rows = await this.db
      .update(conversations)
      .set(
        side === "CUSTOMER"
          ? { blockedByCustomerAt: now }
          : { blockedByVendorAt: now },
      )
      .where(eq(conversations.id, conversationId))
      .returning();
    return rows[0] ?? null;
  }

  async listForVendor(vendorId: string, limit = 50) {
    const unreadCountSql = sql<number>`(
      SELECT COUNT(*)::int
      FROM ${messages} m
      WHERE m.conversation_id = ${conversations.id}
        AND m.sender_role = 'CUSTOMER'
        AND (
          ${conversations.vendorLastReadAt} IS NULL
          OR m.created_at > ${conversations.vendorLastReadAt}
        )
    )`;

    return this.db
      .select({
        id: conversations.id,
        customerUserId: conversations.customerUserId,
        orderId: conversations.orderId,
        lastMessagePreview: conversations.lastMessagePreview,
        lastMessageAt: conversations.lastMessageAt,
        vendorLastReadAt: conversations.vendorLastReadAt,
        customerName: users.name,
        customerPhone: users.phone,
        customerImageUrl: users.profileImageUrl,
        orderNumber: orders.orderNumber,
        unreadCount: unreadCountSql,
      })
      .from(conversations)
      .innerJoin(users, eq(users.id, conversations.customerUserId))
      .leftJoin(orders, eq(orders.id, conversations.orderId))
      .where(
        and(
          eq(conversations.vendorId, vendorId),
          isNull(conversations.blockedByVendorAt),
        ),
      )
      .orderBy(desc(conversations.lastMessageAt), desc(conversations.createdAt))
      .limit(limit);
  }

  /** The newest `limit` messages, oldest first. */
  async listMessages(conversationId: string, limit = 100) {
    const newestFirst = await this.db
      .select()
      .from(messages)
      .where(eq(messages.conversationId, conversationId))
      .orderBy(desc(messages.createdAt))
      .limit(limit);
    return newestFirst.reverse();
  }

  async insertMessage(input: {
    conversationId: string;
    senderUserId: string | null;
    senderRole: "CUSTOMER" | "VENDOR" | "SYSTEM";
    body: string;
    messageType?: "text" | "listing_card";
    listingId?: string;
  }) {
    const rows = await this.db
      .insert(messages)
      .values(input)
      .returning();
    const message = rows[0]!;

    const preview = chatMediaPreview(input.body);

    await this.db
      .update(conversations)
      .set({
        lastMessagePreview: preview,
        lastMessageAt: message.createdAt,
      })
      .where(eq(conversations.id, input.conversationId));

    return message;
  }

  async markCustomerRead(conversationId: string, readAt: Date) {
    const rows = await this.db
      .update(conversations)
      .set({ customerLastReadAt: readAt })
      .where(eq(conversations.id, conversationId))
      .returning();
    return rows[0] ?? null;
  }

  async markVendorRead(conversationId: string, readAt: Date) {
    const rows = await this.db
      .update(conversations)
      .set({ vendorLastReadAt: readAt })
      .where(eq(conversations.id, conversationId))
      .returning();
    return rows[0] ?? null;
  }

  async countUnreadForCustomer(
    conversationId: string,
    customerLastReadAt: Date | null,
  ) {
    const conditions = [
      eq(messages.conversationId, conversationId),
      eq(messages.senderRole, "VENDOR"),
    ];
    if (customerLastReadAt) {
      conditions.push(gt(messages.createdAt, customerLastReadAt));
    }

    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(messages)
      .where(and(...conditions));
    return rows[0]?.count ?? 0;
  }

  async countUnreadForVendor(
    conversationId: string,
    vendorLastReadAt: Date | null,
  ) {
    const conditions = [
      eq(messages.conversationId, conversationId),
      eq(messages.senderRole, "CUSTOMER"),
    ];
    if (vendorLastReadAt) {
      conditions.push(gt(messages.createdAt, vendorLastReadAt));
    }

    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(messages)
      .where(and(...conditions));
    return rows[0]?.count ?? 0;
  }

  async userCanAccessChatMedia(userId: string, assetId: string) {
    const rows = await this.db
      .select({ id: messages.id })
      .from(messages)
      .innerJoin(
        conversations,
        eq(conversations.id, messages.conversationId),
      )
      .innerJoin(vendors, eq(vendors.id, conversations.vendorId))
      .where(
        and(
          like(messages.body, chatMediaLikePattern(assetId)),
          or(
            eq(conversations.customerUserId, userId),
            eq(vendors.ownerUserId, userId),
          ),
        ),
      )
      .limit(1);
    return rows.length > 0;
  }

  async getConversationDetailForCustomer(conversationId: string) {
    const rows = await this.db
      .select({
        id: conversations.id,
        customerUserId: conversations.customerUserId,
        vendorId: conversations.vendorId,
        orderId: conversations.orderId,
        customerLastReadAt: conversations.customerLastReadAt,
        vendorLastReadAt: conversations.vendorLastReadAt,
        vendorName: vendors.name,
        vendorImageUrl: vendors.imageUrl,
        vendorPhone: vendors.phone,
        vendorOperationalStatus: vendors.operationalStatus,
        orderNumber: orders.orderNumber,
      })
      .from(conversations)
      .innerJoin(vendors, eq(vendors.id, conversations.vendorId))
      .leftJoin(orders, eq(orders.id, conversations.orderId))
      .where(eq(conversations.id, conversationId))
      .limit(1);
    return rows[0] ?? null;
  }

  async getConversationDetailForVendor(conversationId: string) {
    const rows = await this.db
      .select({
        id: conversations.id,
        customerUserId: conversations.customerUserId,
        vendorId: conversations.vendorId,
        orderId: conversations.orderId,
        customerLastReadAt: conversations.customerLastReadAt,
        vendorLastReadAt: conversations.vendorLastReadAt,
        customerName: users.name,
        customerPhone: users.phone,
        customerImageUrl: users.profileImageUrl,
        orderNumber: orders.orderNumber,
      })
      .from(conversations)
      .innerJoin(users, eq(users.id, conversations.customerUserId))
      .leftJoin(orders, eq(orders.id, conversations.orderId))
      .where(eq(conversations.id, conversationId))
      .limit(1);
    return rows[0] ?? null;
  }
}
