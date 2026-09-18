import { and, desc, eq, inArray, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  adCampaigns,
  subscriptions,
  users,
  walletTopUps,
  walletTransactions,
  wallets,
} from "../db/schema/index.js";
import { insertLedgerRows } from "./payment.repository.js";

type WalletKey = {
  ownerType: "USER" | "VENDOR";
  ownerId: string;
  walletType: "CUSTOMER" | "AD";
};

export class WalletRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findWallet(key: WalletKey) {
    const rows = await this.db
      .select()
      .from(wallets)
      .where(
        and(
          eq(wallets.ownerType, key.ownerType),
          eq(wallets.ownerId, key.ownerId),
          eq(wallets.walletType, key.walletType),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findCustomerWallet(userId: string) {
    return this.findWallet({
      ownerType: "USER",
      ownerId: userId,
      walletType: "CUSTOMER",
    });
  }

  async createWallet(key: WalletKey) {
    const rows = await this.db
      .insert(wallets)
      .values({
        ownerType: key.ownerType,
        ownerId: key.ownerId,
        walletType: key.walletType,
      })
      .returning();
    return rows[0]!;
  }

  async createCustomerWallet(userId: string) {
    return this.createWallet({
      ownerType: "USER",
      ownerId: userId,
      walletType: "CUSTOMER",
    });
  }

  async findAdBalancesByVendorIds(vendorIds: string[]) {
    if (vendorIds.length === 0) {
      return new Map<string, string>();
    }
    const rows = await this.db
      .select()
      .from(wallets)
      .where(
        and(
          eq(wallets.ownerType, "VENDOR"),
          eq(wallets.walletType, "AD"),
          inArray(wallets.ownerId, vendorIds),
        ),
      );
    return new Map(rows.map((row) => [row.ownerId, row.currentBalance]));
  }

  async listTransactions(walletId: string, limit = 20) {
    return this.db
      .select()
      .from(walletTransactions)
      .where(eq(walletTransactions.walletId, walletId))
      .orderBy(desc(walletTransactions.createdAt))
      .limit(limit);
  }

  async findTopUpByProviderOrderId(providerOrderId: string) {
    const rows = await this.db
      .select()
      .from(walletTopUps)
      .where(eq(walletTopUps.providerOrderId, providerOrderId))
      .limit(1);
    return rows[0] ?? null;
  }

  async listPendingTopUps(walletId: string, limit = 5) {
    return this.db
      .select()
      .from(walletTopUps)
      .where(
        and(eq(walletTopUps.walletId, walletId), eq(walletTopUps.status, "PENDING")),
      )
      .orderBy(desc(walletTopUps.createdAt))
      .limit(limit);
  }

  async createTopUp(input: {
    walletId: string;
    userId: string;
    amount: string;
    providerOrderId: string;
  }) {
    const rows = await this.db.insert(walletTopUps).values(input).returning();
    return rows[0]!;
  }

  async creditTopUp(topUpId: string) {
    return this.db.transaction(async (tx) => {
      await tx.execute(
        sql`select id from wallet_top_ups where id = ${topUpId} for update`,
      );
      const topUpRows = await tx
        .select()
        .from(walletTopUps)
        .where(eq(walletTopUps.id, topUpId))
        .limit(1);
      const topUp = topUpRows[0];
      if (!topUp || topUp.status === "CAPTURED") {
        return topUp ?? null;
      }

      await tx.execute(
        sql`select id from wallets where id = ${topUp.walletId} for update`,
      );
      const walletRows = await tx
        .select()
        .from(wallets)
        .where(eq(wallets.id, topUp.walletId))
        .limit(1);
      const wallet = walletRows[0];
      if (!wallet) {
        return null;
      }

      const before = Number(wallet.currentBalance);
      const amount = Number(topUp.amount);
      const after = before + amount;

      await tx.insert(walletTransactions).values({
        walletId: wallet.id,
        type: "CREDIT",
        amount: topUp.amount,
        balanceBefore: before.toFixed(2),
        balanceAfter: after.toFixed(2),
        referenceType: "WALLET_TOP_UP",
        referenceId: topUp.id,
        description:
          wallet.walletType === "AD" ? "Ad wallet top-up" : "Wallet top-up",
      });

      const isAdWallet = wallet.walletType === "AD";
      await insertLedgerRows(tx, [
        {
          accountType: isAdWallet ? "VENDOR" : "CUSTOMER",
          accountId: isAdWallet ? wallet.ownerId : topUp.userId,
          entryType: "CREDIT",
          amount: topUp.amount,
          referenceType: "WALLET_TOP_UP",
          referenceId: topUp.id,
          description: isAdWallet
            ? "Ad wallet top-up"
            : "Customer wallet top-up",
        },
        {
          accountType: "PLATFORM",
          accountId: null,
          entryType: "CREDIT",
          amount: topUp.amount,
          referenceType: "WALLET_TOP_UP",
          referenceId: topUp.id,
          description: isAdWallet
            ? "Ad wallet prepaid liability"
            : "Customer prepaid wallet liability",
        },
      ]);

      await tx
        .update(wallets)
        .set({
          currentBalance: after.toFixed(2),
          updatedAt: new Date(),
        })
        .where(eq(wallets.id, wallet.id));

      const updated = await tx
        .update(walletTopUps)
        .set({ status: "CAPTURED", updatedAt: new Date() })
        .where(eq(walletTopUps.id, topUp.id))
        .returning();

      return updated[0] ?? null;
    });
  }

  async chargeAdClick(input: {
    vendorId: string;
    campaignId: string;
    amountMinor: number;
  }): Promise<
    | { ok: true; spentMinor: number; budgetMinor: number }
    | { ok: false; reason: "INSUFFICIENT_WALLET" | "BUDGET_EXHAUSTED" }
  > {
    const amount = (input.amountMinor / 100).toFixed(2);
    return this.db.transaction(async (tx) => {
      let walletRows = await tx
        .select()
        .from(wallets)
        .where(
          and(
            eq(wallets.ownerType, "VENDOR"),
            eq(wallets.ownerId, input.vendorId),
            eq(wallets.walletType, "AD"),
          ),
        )
        .limit(1);
      if (!walletRows[0]) {
        walletRows = await tx
          .insert(wallets)
          .values({
            ownerType: "VENDOR",
            ownerId: input.vendorId,
            walletType: "AD",
          })
          .returning();
      }
      const wallet = walletRows[0]!;
      await tx.execute(
        sql`select id from wallets where id = ${wallet.id} for update`,
      );
      const lockedRows = await tx
        .select()
        .from(wallets)
        .where(eq(wallets.id, wallet.id))
        .limit(1);
      const locked = lockedRows[0]!;
      const before = Number(locked.currentBalance);
      const debitAmount = Number(amount);
      if (before + 1e-9 < debitAmount) {
        return { ok: false as const, reason: "INSUFFICIENT_WALLET" as const };
      }
      const after = before - debitAmount;

      const campaignRows = await tx
        .update(adCampaigns)
        .set({
          spentMinor: sql`${adCampaigns.spentMinor} + ${input.amountMinor}`,
          updatedAt: new Date(),
        })
        .where(
          and(
            eq(adCampaigns.id, input.campaignId),
            sql`${adCampaigns.spentMinor} + ${input.amountMinor} <= ${adCampaigns.budgetMinor}`,
          ),
        )
        .returning();
      const campaign = campaignRows[0];
      if (!campaign) {
        return { ok: false as const, reason: "BUDGET_EXHAUSTED" as const };
      }

      await tx.insert(walletTransactions).values({
        walletId: locked.id,
        type: "DEBIT",
        amount,
        balanceBefore: before.toFixed(2),
        balanceAfter: after.toFixed(2),
        referenceType: "AD_CLICK",
        referenceId: input.campaignId,
        description: "Ad click charge",
      });
      await insertLedgerRows(tx, [
        {
          accountType: "VENDOR",
          accountId: input.vendorId,
          entryType: "DEBIT",
          amount,
          referenceType: "AD_CLICK",
          referenceId: input.campaignId,
          description: "Ad click charge",
        },
        {
          accountType: "PLATFORM",
          accountId: null,
          entryType: "CREDIT",
          amount,
          referenceType: "AD_CLICK",
          referenceId: input.campaignId,
          description: "Ad click revenue",
        },
      ]);
      await tx
        .update(wallets)
        .set({
          currentBalance: after.toFixed(2),
          updatedAt: new Date(),
        })
        .where(eq(wallets.id, locked.id));

      return {
        ok: true as const,
        spentMinor: campaign.spentMinor,
        budgetMinor: campaign.budgetMinor,
      };
    });
  }

  async debitCustomerForPremium(input: {
    userId: string;
    planId: string;
    amount: string;
    startsAt: Date;
    expiresAt: Date;
    providerSubscriptionId: string;
  }): Promise<
    | { ok: true; subscriptionId: string }
    | { ok: false; reason: "INSUFFICIENT_WALLET" }
  > {
    return this.db.transaction(async (tx) => {
      const walletRows = await tx
        .select()
        .from(wallets)
        .where(
          and(
            eq(wallets.ownerType, "USER"),
            eq(wallets.ownerId, input.userId),
            eq(wallets.walletType, "CUSTOMER"),
          ),
        )
        .limit(1);
      const wallet = walletRows[0];
      if (!wallet) {
        return { ok: false as const, reason: "INSUFFICIENT_WALLET" as const };
      }

      await tx.execute(
        sql`select id from wallets where id = ${wallet.id} for update`,
      );
      const lockedRows = await tx
        .select()
        .from(wallets)
        .where(eq(wallets.id, wallet.id))
        .limit(1);
      const locked = lockedRows[0]!;
      const before = Number(locked.currentBalance);
      const debitAmount = Number(input.amount);
      if (before + 1e-9 < debitAmount) {
        return { ok: false as const, reason: "INSUFFICIENT_WALLET" as const };
      }
      const after = before - debitAmount;

      const subscriptionRows = await tx
        .insert(subscriptions)
        .values({
          userId: input.userId,
          planId: input.planId,
          status: "ACTIVE",
          provider: "WALLET",
          providerSubscriptionId: input.providerSubscriptionId,
          startsAt: input.startsAt,
          expiresAt: input.expiresAt,
        })
        .returning();
      const subscription = subscriptionRows[0]!;

      await tx.insert(walletTransactions).values({
        walletId: locked.id,
        type: "DEBIT",
        amount: input.amount,
        balanceBefore: before.toFixed(2),
        balanceAfter: after.toFixed(2),
        referenceType: "PREMIUM_SUBSCRIPTION",
        referenceId: subscription.id,
        description: "Nazdikwala Premium",
      });
      await insertLedgerRows(tx, [
        {
          accountType: "CUSTOMER",
          accountId: input.userId,
          entryType: "DEBIT",
          amount: input.amount,
          referenceType: "PREMIUM_SUBSCRIPTION",
          referenceId: subscription.id,
          description: "Nazdikwala Premium",
        },
        {
          accountType: "PLATFORM",
          accountId: null,
          entryType: "CREDIT",
          amount: input.amount,
          referenceType: "PREMIUM_SUBSCRIPTION",
          referenceId: subscription.id,
          description: "Customer Premium revenue",
        },
      ]);
      await tx
        .update(wallets)
        .set({
          currentBalance: after.toFixed(2),
          updatedAt: new Date(),
        })
        .where(eq(wallets.id, locked.id));
      await tx
        .update(users)
        .set({ isPremium: true, updatedAt: new Date() })
        .where(eq(users.id, input.userId));

      return { ok: true as const, subscriptionId: subscription.id };
    });
  }

  reconstructBalance(rows: { type: string; amount: string }[]) {
    return rows.reduce((sum, row) => {
      const amount = Number(row.amount);
      if (row.type === "DEBIT") {
        return sum - amount;
      }
      return sum + amount;
    }, 0);
  }

  async lockWallet(walletId: string) {
    await this.db.execute(
      sql`select id from wallets where id = ${walletId} for update`,
    );
  }
}
