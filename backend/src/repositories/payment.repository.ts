import { and, desc, eq, inArray, isNull, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { paymentEvents, refunds, orderDisputes } from "../db/schema/payments-ext.js";
import { ledgerEntries, settlements } from "../db/schema/finance.js";
import { payments } from "../db/schema/orders.js";

function vendorEarningsAmount(order: { totalAmount: string; platformFee?: string }) {
  return (
    parseFloat(order.totalAmount) - parseFloat(order.platformFee ?? "0")
  ).toFixed(2);
}

export type LedgerWrite = {
  accountType: "PLATFORM" | "VENDOR" | "CUSTOMER";
  accountId: string | null;
  entryType: "CREDIT" | "DEBIT";
  amount: string;
  referenceType: string;
  referenceId: string;
  description: string;
};

// ponytail: omit settlement_id; older local DBs never got 0018's column. 0019 adds it.
export function insertLedgerRows(
  tx: PostgresJsDatabase<typeof schema>,
  rows: LedgerWrite[],
) {
  return Promise.all(
    rows.map((row) =>
      tx.execute(sql`
        INSERT INTO ledger_entries (
          account_type, account_id, entry_type, amount,
          reference_type, reference_id, description
        ) VALUES (
          ${row.accountType}::ledger_account_type,
          ${row.accountId},
          ${row.entryType}::wallet_transaction_type,
          ${row.amount}::numeric,
          ${row.referenceType},
          ${row.referenceId}::uuid,
          ${row.description}
        )
      `),
    ),
  );
}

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

  async updateProviderOrderId(paymentId: string, providerOrderId: string) {
    const rows = await this.db
      .update(payments)
      .set({
        providerOrderId,
        updatedAt: new Date(),
      })
      .where(eq(payments.id, paymentId))
      .returning();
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

  async captureWithOrderLedger(input: {
    paymentId: string;
    providerPaymentId: string;
    status: string;
    metadata?: string;
    order: {
      id: string;
      vendorId: string;
      orderNumber: string;
      totalAmount: string;
      platformFee: string;
    };
  }) {
    return this.db.transaction(async (tx) => {
      const existingRows = await tx
        .select({ status: payments.status })
        .from(payments)
        .where(eq(payments.id, input.paymentId))
        .limit(1);
      const alreadyCaptured = existingRows[0]?.status === "CAPTURED";

      const rows = await tx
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

      if (!alreadyCaptured) {
        const totalDecimal = input.order.totalAmount.toString();
        await insertLedgerRows(tx, [
          {
            accountType: "PLATFORM",
            accountId: null,
            entryType: "CREDIT",
            amount: totalDecimal,
            referenceType: "ORDER_PAYMENT",
            referenceId: input.order.id,
            description: `Razorpay capture for order ${input.order.orderNumber}`,
          },
          {
            // ponytail: delivery fee goes to vendor here; split delivery-partner payout when delivery module ships
            accountType: "VENDOR",
            accountId: input.order.vendorId,
            entryType: "CREDIT",
            amount: vendorEarningsAmount(input.order),
            referenceType: "ORDER_PAYMENT",
            referenceId: input.order.id,
            description: `Vendor earnings accrual for order ${input.order.orderNumber}`,
          },
        ]);
      }

      return rows[0] ?? null;
    });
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

  async createRefundWithLedger(input: {
    orderId: string;
    paymentId: string;
    provider: string;
    providerRefundId?: string;
    amount: string;
    currency?: string;
    status: string;
    reason?: string;
    metadata?: string;
    order: {
      vendorId: string;
      orderNumber: string;
      totalAmount: string;
      platformFee: string;
    };
  }) {
    return this.db.transaction(async (tx) => {
      const rows = await tx.insert(refunds).values({
        orderId: input.orderId,
        paymentId: input.paymentId,
        provider: input.provider,
        providerRefundId: input.providerRefundId,
        amount: input.amount,
        currency: input.currency,
        status: input.status,
        reason: input.reason,
        metadata: input.metadata,
      }).returning();
      const refundRecord = rows[0];
      if (!refundRecord) {
        return refundRecord;
      }

      if (input.status !== "FAILED") {
        const amount = input.order.totalAmount.toString();
        await insertLedgerRows(tx, [
          {
            accountType: "PLATFORM",
            accountId: null,
            entryType: "DEBIT",
            amount,
            referenceType: "ORDER_REFUND",
            referenceId: refundRecord.id,
            description: `Refund for order ${input.order.orderNumber}`,
          },
          {
            // ponytail: delivery fee goes to vendor here; split delivery-partner payout when delivery module ships
            accountType: "VENDOR",
            accountId: input.order.vendorId,
            entryType: "DEBIT",
            amount: vendorEarningsAmount(input.order),
            referenceType: "ORDER_REFUND",
            referenceId: refundRecord.id,
            description: `Vendor earnings reversal for order ${input.order.orderNumber}`,
          },
        ]);
      }

      return refundRecord;
    });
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

  async resolveOpenDisputes(orderId: string, notes?: string) {
    await this.db
      .update(orderDisputes)
      .set({
        status: "RESOLVED",
        resolutionNotes: notes,
        resolvedAt: new Date(),
        updatedAt: new Date(),
      })
      .where(
        and(eq(orderDisputes.orderId, orderId), eq(orderDisputes.status, "OPEN")),
      );
  }

  async listDisputesForOrder(orderId: string) {
    return this.db
      .select()
      .from(orderDisputes)
      .where(eq(orderDisputes.orderId, orderId))
      .orderBy(desc(orderDisputes.createdAt));
  }

  async runVendorSettlements(): Promise<
    { vendorId: string; amount: string; settlementId: string }[]
  > {
    return this.db.transaction(async (tx) => {
      const unsettled = await tx
        .select()
        .from(ledgerEntries)
        .where(
          and(
            eq(ledgerEntries.accountType, "VENDOR"),
            eq(ledgerEntries.entryType, "CREDIT"),
            eq(ledgerEntries.referenceType, "ORDER_PAYMENT"),
            isNull(ledgerEntries.settlementId),
          ),
        );
      const unsettledRefunds = await tx
        .select()
        .from(ledgerEntries)
        .where(
          and(
            eq(ledgerEntries.accountType, "VENDOR"),
            eq(ledgerEntries.entryType, "DEBIT"),
            eq(ledgerEntries.referenceType, "ORDER_REFUND"),
            isNull(ledgerEntries.settlementId),
          ),
        );

      const byVendor = new Map<string, { ids: string[]; net: number }>();
      for (const row of [...unsettled, ...unsettledRefunds]) {
        if (!row.accountId) continue;
        const entry = byVendor.get(row.accountId) ?? { ids: [], net: 0 };
        const sign = row.entryType === "CREDIT" ? 1 : -1;
        entry.net += sign * parseFloat(row.amount);
        entry.ids.push(row.id);
        byVendor.set(row.accountId, entry);
      }

      const results: { vendorId: string; amount: string; settlementId: string }[] =
        [];
      for (const [vendorId, { ids, net }] of byVendor) {
        if (net <= 0) continue;
        const amount = net.toFixed(2);
        const settlementRows = await tx
          .insert(settlements)
          .values({
            beneficiaryType: "VENDOR",
            beneficiaryId: vendorId,
            amount,
            status: "PENDING",
            initiatedAt: new Date(),
          })
          .returning();
        const settlement = settlementRows[0];
        if (!settlement) continue;
        await tx
          .update(ledgerEntries)
          .set({ settlementId: settlement.id })
          .where(inArray(ledgerEntries.id, ids));
        results.push({ vendorId, amount, settlementId: settlement.id });
      }
      return results;
    });
  }

  async listSettlements(filters?: {
    beneficiaryId?: string;
    status?: string;
    limit?: number;
  }) {
    const limit = Math.min(filters?.limit ?? 50, 200);
    const conditions = [];
    if (filters?.beneficiaryId) {
      conditions.push(eq(settlements.beneficiaryId, filters.beneficiaryId));
    }
    if (filters?.status) {
      conditions.push(eq(settlements.status, filters.status as never));
    }
    return this.db
      .select()
      .from(settlements)
      .where(conditions.length > 0 ? and(...conditions) : undefined)
      .orderBy(desc(settlements.createdAt))
      .limit(limit);
  }
}
