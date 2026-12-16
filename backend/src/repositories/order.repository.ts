import {
  and,
  asc,
  desc,
  eq,
  gt,
  inArray,
  isNotNull,
  lt,
  lte,
  or,
  sql,
  getTableColumns,
} from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import {
  autoCompleteAfter,
  VENDOR_ACTIVE_STATUSES,
  VENDOR_COMPLETED_STATUSES,
  VENDOR_PENDING_STATUSES,
} from "../domain/order-state-machine.js";
import type * as schema from "../db/schema/index.js";
import {
  idempotencyKeys,
  orderItems,
  orderStatusHistory,
  orders,
  payments,
  reviews,
  users,
  vendors,
  products,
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
      .select({
        ...getTableColumns(orderItems),
        productImageUrl: products.imageUrl,
      })
      .from(orderItems)
      .leftJoin(products, eq(orderItems.productId, products.id))
      .where(eq(orderItems.orderId, orderId));
  }

  async listItemsForOrderIds(orderIds: string[]) {
    if (orderIds.length === 0) return [];
    return this.db
      .select()
      .from(orderItems)
      .where(inArray(orderItems.orderId, orderIds));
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

  async findByIdForVendor(orderId: string, vendorId: string) {
    const order = await this.findById(orderId);
    if (!order || order.vendorId !== vendorId) return null;
    return order;
  }

  async listForVendor(
    vendorId: string,
    status: "pending" | "active" | "completed" | "all",
    limit = 20,
  ) {
    const baseConditions = [eq(orders.vendorId, vendorId)];

    if (status === "pending") {
      return this.db
        .select()
        .from(orders)
        .where(
          and(
            ...baseConditions,
            inArray(orders.orderStatus, [...VENDOR_PENDING_STATUSES]),
          ),
        )
        .orderBy(desc(orders.createdAt))
        .limit(limit);
    }

    if (status === "active") {
      return this.db
        .select()
        .from(orders)
        .where(
          and(
            ...baseConditions,
            inArray(orders.orderStatus, [...VENDOR_ACTIVE_STATUSES]),
          ),
        )
        .orderBy(desc(orders.createdAt))
        .limit(limit);
    }

    if (status === "completed") {
      return this.db
        .select()
        .from(orders)
        .where(
          and(
            ...baseConditions,
            inArray(orders.orderStatus, [...VENDOR_COMPLETED_STATUSES]),
          ),
        )
        .orderBy(desc(orders.createdAt))
        .limit(limit);
    }

    return this.db
      .select()
      .from(orders)
      .where(and(...baseConditions))
      .orderBy(desc(orders.createdAt))
      .limit(limit);
  }

  async countOpenOrdersForVendor(vendorId: string) {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(orders)
      .where(
        and(
          eq(orders.vendorId, vendorId),
          inArray(orders.orderStatus, [
            ...VENDOR_PENDING_STATUSES,
            ...VENDOR_ACTIVE_STATUSES,
          ]),
        ),
      );
    return rows[0]?.count ?? 0;
  }

  async vendorHasAnyOrders(vendorId: string) {
    const rows = await this.db
      .select({ id: orders.id })
      .from(orders)
      .where(eq(orders.vendorId, vendorId))
      .limit(1);
    return rows.length > 0;
  }

  async findEarliestPendingExpiry(vendorId: string) {
    const rows = await this.db
      .select({ expiresAt: orders.expiresAt })
      .from(orders)
      .where(
        and(
          eq(orders.vendorId, vendorId),
          eq(orders.orderStatus, "PENDING_VENDOR_ACCEPTANCE"),
        ),
      )
      .orderBy(asc(orders.expiresAt))
      .limit(1);

    return rows[0]?.expiresAt ?? null;
  }

  async updateRider(
    orderId: string,
    riderName: string,
    riderPhone: string,
  ) {
    const rows = await this.db
      .update(orders)
      .set({
        riderName,
        riderPhone,
        updatedAt: new Date(),
      })
      .where(eq(orders.id, orderId))
      .returning();
    return rows[0] ?? null;
  }

  async expirePendingOrders(now = new Date()) {
    return this.db.transaction(async (tx) => {
      const rows = await tx
        .update(orders)
        .set({
          orderStatus: "EXPIRED",
          updatedAt: now,
        })
        .where(
          and(
            eq(orders.orderStatus, "PENDING_VENDOR_ACCEPTANCE"),
            lt(orders.expiresAt, now),
          ),
        )
        .returning();

      if (rows.length > 0) {
        await tx.insert(orderStatusHistory).values(
          rows.map((row) => ({
            orderId: row.id,
            fromStatus: "PENDING_VENDOR_ACCEPTANCE" as const,
            toStatus: "EXPIRED" as const,
            reason: "Vendor did not accept within 5 minutes",
          })),
        );
      }

      return rows;
    });
  }

  async listUnpaidOrdersNeedingPaymentReminder(
    now = new Date(),
    reminderAfterMs: number,
  ) {
    const reminderCutoff = new Date(now.getTime() - reminderAfterMs);
    return this.db
      .select()
      .from(orders)
      .where(
        and(
          eq(orders.orderStatus, "CONFIRMED"),
          eq(orders.paymentStatus, "PENDING"),
          inArray(orders.paymentMode, ["DIRECT_UPI", "RAZORPAY"]),
          isNotNull(orders.acceptedAt),
          lte(orders.acceptedAt, reminderCutoff),
          isNotNull(orders.expiresAt),
          gt(orders.expiresAt, now),
        ),
      )
      .limit(50);
  }

  async cancelUnpaidPaymentExpired(now = new Date()) {
    return this.db.transaction(async (tx) => {
      const rows = await tx
        .update(orders)
        .set({
          orderStatus: "CANCELLED",
          cancelledAt: now,
          updatedAt: now,
        })
        .where(
          and(
            eq(orders.orderStatus, "CONFIRMED"),
            eq(orders.paymentStatus, "PENDING"),
            inArray(orders.paymentMode, ["DIRECT_UPI", "RAZORPAY"]),
            sql`${orders.expiresAt} IS NOT NULL`,
            lt(orders.expiresAt, now),
          ),
        )
        .returning();

      if (rows.length > 0) {
        await tx.insert(orderStatusHistory).values(
          rows.map((row) => ({
            orderId: row.id,
            fromStatus: "CONFIRMED" as const,
            toStatus: "CANCELLED" as const,
            reason: "Payment was not received within 30 minutes",
          })),
        );
      }

      return rows;
    });
  }

  async updateOrderStatus(input: {
    orderId: string;
    fromStatus: string | null;
    toStatus: (typeof orders.$inferSelect)["orderStatus"];
    changedByUserId?: string;
    reason?: string;
    timestamps?: Partial<{
      acceptedAt: Date;
      rejectedAt: Date;
      cancelledAt: Date;
      deliveredAt: Date;
      completedAt: Date;
      customerMarkedPaidAt: Date;
      disputeDeadlineAt: Date | null;
      expiresAt: Date | null;
    }>;
    paymentStatus?: (typeof orders.$inferSelect)["paymentStatus"];
  }) {
    const rows = await this.db
      .update(orders)
      .set({
        orderStatus: input.toStatus,
        paymentStatus: input.paymentStatus,
        acceptedAt: input.timestamps?.acceptedAt,
        rejectedAt: input.timestamps?.rejectedAt,
        cancelledAt: input.timestamps?.cancelledAt,
        deliveredAt: input.timestamps?.deliveredAt,
        completedAt: input.timestamps?.completedAt,
        customerMarkedPaidAt: input.timestamps?.customerMarkedPaidAt,
        disputeDeadlineAt: input.timestamps?.disputeDeadlineAt,
        ...(input.timestamps?.expiresAt !== undefined
          ? { expiresAt: input.timestamps.expiresAt }
          : {}),
        updatedAt: new Date(),
      })
      .where(eq(orders.id, input.orderId))
      .returning();

    const order = rows[0];
    if (!order) return null;

    await this.db.insert(orderStatusHistory).values({
      orderId: input.orderId,
      fromStatus: input.fromStatus as (typeof orders.$inferSelect)["orderStatus"],
      toStatus: input.toStatus,
      changedByUserId: input.changedByUserId,
      reason: input.reason,
    });

    if (input.toStatus === "COMPLETED" && input.fromStatus !== "COMPLETED") {
      await this.db
        .update(vendors)
        .set({
          completedOrdersCount: sql`${vendors.completedOrdersCount} + 1`,
          updatedAt: new Date(),
        })
        .where(eq(vendors.id, order.vendorId));
    }

    return order;
  }

  async updateOrderBill(
    orderId: string,
    input: {
      deliveryFee: string;
      discountAmount: string;
      totalAmount: string;
    },
  ) {
    const rows = await this.db
      .update(orders)
      .set({
        deliveryFee: input.deliveryFee,
        discountAmount: input.discountAmount,
        totalAmount: input.totalAmount,
        updatedAt: new Date(),
      })
      .where(eq(orders.id, orderId))
      .returning();
    return rows[0] ?? null;
  }

  async completeIfDelivered(orderId: string, changedByUserId?: string) {
    const order = await this.findById(orderId);
    if (!order || autoCompleteAfter(order.orderStatus) !== "COMPLETED") {
      return order;
    }
    return this.updateOrderStatus({
      orderId,
      fromStatus: order.orderStatus,
      toStatus: "COMPLETED",
      changedByUserId,
      timestamps: { completedAt: new Date() },
    });
  }

  async listPayments(orderId: string) {
    return this.db
      .select()
      .from(payments)
      .where(eq(payments.orderId, orderId))
      .orderBy(desc(payments.createdAt));
  }

  async listPaymentsByScreenshot(screenshotAssetId: string) {
    return this.db
      .select()
      .from(payments)
      .where(eq(payments.screenshotAssetId, screenshotAssetId));
  }

  async findLatestDirectUpiPayment(orderId: string) {
    const rows = await this.db
      .select()
      .from(payments)
      .where(
        and(eq(payments.orderId, orderId), eq(payments.paymentMode, "DIRECT_UPI")),
      )
      .orderBy(desc(payments.createdAt))
      .limit(1);
    return rows[0] ?? null;
  }

  async updatePaymentStatus(
    paymentId: string,
    status: string,
    metadata?: string,
    screenshotAssetId?: string | null,
  ) {
    const rows = await this.db
      .update(payments)
      .set({
        status,
        metadata,
        screenshotAssetId:
          screenshotAssetId === undefined ? undefined : screenshotAssetId,
        updatedAt: new Date(),
        capturedAt:
          status === "VENDOR_PAYMENT_CONFIRMED" || status === "VENDOR_CONFIRMED"
            ? new Date()
            : undefined,
      })
      .where(eq(payments.id, paymentId))
      .returning();
    return rows[0] ?? null;
  }

  async listOrdersNeedingDirectUpiEscalation(now = new Date()) {
    return this.db
      .select()
      .from(orders)
      .where(
        and(
          eq(orders.paymentMode, "DIRECT_UPI"),
          inArray(orders.paymentStatus, [
            "CUSTOMER_MARKED_PAID",
            "DISPUTED",
          ]),
          lt(orders.disputeDeadlineAt, now),
        ),
      );
  }

  async createOrder(
    input: {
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
    orderStatus: "INITIATED" | "PENDING_VENDOR_ACCEPTANCE" | "CONFIRMED";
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
      requiresPreparation: boolean;
    }>;
    },
    options?: {
      afterInsert?: (
        tx: PostgresJsDatabase<typeof schema>,
        order: typeof orders.$inferSelect,
      ) => Promise<void>;
    },
  ) {
    return this.db.transaction(async (tx) => {
      const orderRows = await tx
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

      await tx.insert(orderItems).values(
        input.items.map((item) => ({
          orderId: order.id,
          ...item,
        })),
      );

      await tx.insert(orderStatusHistory).values({
        orderId: order.id,
        fromStatus: null,
        toStatus: input.orderStatus,
        changedByUserId: input.userId,
      });

      await tx
        .update(users)
        .set({
          ordersCount: sql`${users.ordersCount} + 1`,
          updatedAt: new Date(),
        })
        .where(eq(users.id, input.userId));

      await options?.afterInsert?.(tx, order);
      return order;
    });
  }

  async createPayment(input: {
    orderId: string;
    provider: string;
    paymentMode: "RAZORPAY" | "DIRECT_UPI" | "COD";
    amount: string;
    providerOrderId?: string;
    status?: string;
    metadata?: string;
    screenshotAssetId?: string | null;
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
        screenshotAssetId: input.screenshotAssetId,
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

  async deleteIdempotency(key: string) {
    await this.db.delete(idempotencyKeys).where(eq(idempotencyKeys.key, key));
  }

  async listDisputedOrders() {
    return this.db
      .select()
      .from(orders)
      .where(
        or(
          eq(orders.paymentStatus, "DISPUTED"),
          eq(orders.orderStatus, "DISPUTED"),
        ),
      )
      .orderBy(desc(orders.createdAt))
      .limit(100);
  }

  async listExpiredDisputes(now = new Date()) {
    return this.db
      .select()
      .from(orders)
      .where(
        and(
          eq(orders.paymentMode, "DIRECT_UPI"),
          lte(orders.disputeDeadlineAt, now),
          or(
            eq(orders.orderStatus, "DISPUTED"),
            eq(orders.orderStatus, "CONFIRMED"),
          ),
        ),
      )
      .limit(100);
  }

  /** Newest first; [before] pages by createdAt. */
  async listReviewsForVendor(vendorId: string, limit: number, before?: Date) {
    return this.db
      .select({
        id: reviews.id,
        rating: reviews.rating,
        comment: reviews.comment,
        createdAt: reviews.createdAt,
        userName: users.name,
      })
      .from(reviews)
      .innerJoin(users, eq(users.id, reviews.userId))
      .where(
        and(
          eq(reviews.vendorId, vendorId),
          before ? lt(reviews.createdAt, before) : undefined,
        ),
      )
      .orderBy(desc(reviews.createdAt))
      .limit(limit);
  }

  /** How many reviews gave each star. */
  async reviewBreakdown(vendorId: string) {
    return this.db
      .select({
        rating: reviews.rating,
        count: sql<number>`count(*)::int`,
      })
      .from(reviews)
      .where(eq(reviews.vendorId, vendorId))
      .groupBy(reviews.rating);
  }

  async recomputeVendorRating(vendorId: string) {
    const rows = await this.db
      .select({
        avg: sql<string>`coalesce(avg(${reviews.rating}), 0)`,
        count: sql<number>`count(*)::int`,
      })
      .from(reviews)
      .where(eq(reviews.vendorId, vendorId));

    const avg = Number(rows[0]?.avg ?? 0);
    const count = Number(rows[0]?.count ?? 0);
    await this.db
      .update(vendors)
      .set({
        ratingAverage: avg.toFixed(2),
        ratingCount: count,
        updatedAt: new Date(),
      })
      .where(eq(vendors.id, vendorId));
  }
}
