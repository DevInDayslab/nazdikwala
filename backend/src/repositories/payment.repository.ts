import { and, desc, eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { paymentEvents, refunds, orderDisputes } from "../db/schema/payments-ext.js";
import { payments } from "../db/schema/orders.js";

export class PaymentRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findPaymentEventByExternalId(externalId: string) {
    const rows = await this.db
      .select()
      .from(paymentEvents)
      .where(eq(paymentEvents.externalId, externalId))
      .limit(1);
    return rows[0] ?? null;
  }

  async createPaymentEvent(input: {
    externalId: string;
    provider: string;
    eventType: string;
    orderId?: string;
    paymentId?: string;
    payload?: string;
  }) {
    const rows = await this.db.insert(paymentEvents).values(input).returning();
    return rows[0];
  }

  async findPaymentByProviderOrderId(providerOrderId: string) {
    const rows = await this.db
      .select()
      .from(payments)
      .where(eq(payments.providerOrderId, providerOrderId))
      .orderBy(desc(payments.createdAt))
      .limit(1);
    return rows[0] ?? null;
  }

  async findLatestRazorpayPayment(orderId: string) {
    const rows = await this.db
      .select()
      .from(payments)
      .where(eq(payments.orderId, orderId))
      .orderBy(desc(payments.createdAt))
      .limit(1);
    return rows[0] ?? null;
  }

  async updatePaymentCapture(input: {
    paymentId: string;
    providerPaymentId: string;
    status: string;
    metadata?: string;
  }) {
    const rows = await this.db
      .update(payments)
      .set({
        providerPaymentId: input.providerPaymentId,
        status: input.status,
        metadata: input.metadata,
        capturedAt: new Date(),
        updatedAt: new Date(),
      })
      .where(eq(payments.id, input.paymentId))
      .returning();
    return rows[0] ?? null;
  }

  async createRefund(input: {
    orderId: string;
    paymentId: string;
    provider: string;
    providerRefundId?: string;
    amount: string;
    currency?: string;
    status: string;
    reason?: string;
    metadata?: string;
  }) {
    const rows = await this.db.insert(refunds).values(input).returning();
    return rows[0];
  }

  async listRefundsForOrder(orderId: string) {
    return this.db
      .select()
      .from(refunds)
      .where(eq(refunds.orderId, orderId))
      .orderBy(desc(refunds.createdAt));
  }

  async updateRefundStatus(
    refundId: string,
    status: string,
    providerRefundId?: string,
    metadata?: string,
  ) {
    const rows = await this.db
      .update(refunds)
      .set({
        status,
        providerRefundId,
        metadata,
        updatedAt: new Date(),
      })
      .where(eq(refunds.id, refundId))
      .returning();
    return rows[0] ?? null;
  }

  async createDispute(input: {
    orderId: string;
    openedByUserId: string;
    reason: string;
  }) {
    const rows = await this.db.insert(orderDisputes).values(input).returning();
    return rows[0]!;
  }

  async findOpenDispute(orderId: string) {
    const rows = await this.db
      .select()
      .from(orderDisputes)
      .where(
        and(eq(orderDisputes.orderId, orderId), eq(orderDisputes.status, "OPEN")),
      )
      .orderBy(desc(orderDisputes.createdAt))
      .limit(1);
    return rows[0] ?? null;
  }

  async listDisputesForOrder(orderId: string) {
    return this.db
      .select()
      .from(orderDisputes)
      .where(eq(orderDisputes.orderId, orderId))
      .orderBy(desc(orderDisputes.createdAt));
  }
}
