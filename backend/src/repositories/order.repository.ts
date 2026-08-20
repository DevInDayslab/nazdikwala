import { and, desc, eq, inArray } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  idempotencyKeys,
  orderItems,
  orderStatusHistory,
  orders,
  payments,
  reviews,
} from "../db/schema/index.js";

const ACTIVE_STATUSES = [
  "INITIATED",
  "PENDING_VENDOR_ACCEPTANCE",
  "CONFIRMED",
  "PACKING",
  "OUT_FOR_DELIVERY",
  "DELIVERED",
  "DISPUTED",
] as const;

const PAST_STATUSES = [
  "COMPLETED",
  "CANCELLED",
  "REJECTED",
  "EXPIRED",
] as const;

export class OrderRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findById(orderId: string) {
    const rows = await this.db
      .select()
      .from(orders)
      .where(eq(orders.id, orderId))
      .limit(1);
    return rows[0] ?? null;
  }

  async findByIdForUser(orderId: string, userId: string) {
    const order = await this.findById(orderId);
    if (!order || order.userId !== userId) return null;
    return order;
  }

  async listItems(orderId: string) {
    return this.db
      .select()
      .from(orderItems)
      .where(eq(orderItems.orderId, orderId));
  }

  async listStatusHistory(orderId: string) {
    return this.db
      .select()
      .from(orderStatusHistory)
      .where(eq(orderStatusHistory.orderId, orderId))
      .orderBy(desc(orderStatusHistory.createdAt));
  }

  async listForUser(
    userId: string,
    status: "active" | "past" | "all",
    limit = 20,
  ) {
    const conditions = [eq(orders.userId, userId)];
    if (status === "active") {
      return this.db
        .select()
        .from(orders)
        .where(and(eq(orders.userId, userId), inArray(orders.orderStatus, [...ACTIVE_STATUSES])))
        .orderBy(desc(orders.createdAt))
        .limit(limit);
    }
    if (status === "past") {
      return this.db
        .select()
        .from(orders)
        .where(and(eq(orders.userId, userId), inArray(orders.orderStatus, [...PAST_STATUSES])))
        .orderBy(desc(orders.createdAt))
        .limit(limit);
    }
    return this.db
      .select()
      .from(orders)
      .where(eq(orders.userId, userId))
      .orderBy(desc(orders.createdAt))
      .limit(limit);
  }

  async createOrder(input: {
    orderNumber: string;
    userId: string;
    vendorId: string;
    paymentMode: "RAZORPAY" | "DIRECT_UPI" | "COD";
    fulfillmentType: "SELF_PICKUP" | "VENDOR_DELIVERY" | "PARTNER_DELIVERY";
    subtotal: string;
    taxAmount: string;
    deliveryFee: string;
    platformFee: string;
    discountAmount: string;
    totalAmount: string;
    couponId?: string;
    couponLabel?: string;
    customerAddressId?: string;
    deliveryAddressSnapshot?: string;
    customerNotes?: string;
    expiresAt?: Date;
    fastDelivery?: number;
    orderStatus: "INITIATED" | "PENDING_VENDOR_ACCEPTANCE";
    paymentStatus: "PENDING" | "CAPTURED";
    items: Array<{
      productId: string;
      productNameSnapshot: string;
      quantity: number;
      unitPrice: string;
      mrp: string;
      discountAmount: string;
      taxAmount: string;
      lineTotal: string;
      note?: string;
      isVeg?: number;
    }>;
  }) {
    const orderRows = await this.db
      .insert(orders)
      .values({
        orderNumber: input.orderNumber,
        userId: input.userId,
        vendorId: input.vendorId,
        paymentMode: input.paymentMode,
        paymentStatus: input.paymentStatus,
        orderStatus: input.orderStatus,
        fulfillmentType: input.fulfillmentType,
        subtotal: input.subtotal,
        taxAmount: input.taxAmount,
        deliveryFee: input.deliveryFee,
        platformFee: input.platformFee,
        discountAmount: input.discountAmount,
        totalAmount: input.totalAmount,
        couponId: input.couponId,
        couponLabel: input.couponLabel,
        customerAddressId: input.customerAddressId,
        deliveryAddressSnapshot: input.deliveryAddressSnapshot,
        customerNotes: input.customerNotes,
        expiresAt: input.expiresAt,
        fastDelivery: input.fastDelivery ?? 0,
      })
      .returning();

    const order = orderRows[0];

    await this.db.insert(orderItems).values(
      input.items.map((item) => ({
        orderId: order.id,
        ...item,
      })),
    );

    await this.db.insert(orderStatusHistory).values({
      orderId: order.id,
      fromStatus: null,
      toStatus: input.orderStatus,
      changedByUserId: input.userId,
    });

    return order;
  }

  async createPayment(input: {
    orderId: string;
    provider: string;
    paymentMode: "RAZORPAY" | "DIRECT_UPI" | "COD";
    amount: string;
    providerOrderId?: string;
    status?: string;
    metadata?: string;
  }) {
    const rows = await this.db
      .insert(payments)
      .values({
        orderId: input.orderId,
        provider: input.provider,
        paymentMode: input.paymentMode,
        amount: input.amount,
        providerOrderId: input.providerOrderId,
        status: input.status ?? "PENDING",
        metadata: input.metadata,
      })
      .returning();
    return rows[0];
  }

  async createReview(input: {
    orderId: string;
    userId: string;
    vendorId: string;
    rating: number;
    comment?: string;
  }) {
    const rows = await this.db.insert(reviews).values(input).returning();
    return rows[0];
  }

  async findReviewForOrder(orderId: string) {
    const rows = await this.db
      .select()
      .from(reviews)
      .where(eq(reviews.orderId, orderId))
      .limit(1);
    return rows[0] ?? null;
  }

  async getIdempotency(key: string) {
    const rows = await this.db
      .select()
      .from(idempotencyKeys)
      .where(eq(idempotencyKeys.key, key))
      .limit(1);
    return rows[0] ?? null;
  }

  async saveIdempotency(
    key: string,
    userId: string,
    resourceType: string,
    resourceId: string,
    responseBody: string,
  ) {
    await this.db.insert(idempotencyKeys).values({
      key,
      userId,
      resourceType,
      resourceId,
      responseBody,
    });
  }
}
