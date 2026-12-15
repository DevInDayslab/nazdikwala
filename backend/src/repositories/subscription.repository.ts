import { desc, eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { subscriptionPlans, subscriptions } from "../db/schema/index.js";

export class SubscriptionRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async listActivePlans() {
    return this.db
      .select()
      .from(subscriptionPlans)
      .where(eq(subscriptionPlans.isActive, true))
      .orderBy(desc(subscriptionPlans.createdAt));
  }

  async ensurePremiumPlan() {
    const existing = await this.listActivePlans();
    if (existing[0]) {
      return existing[0];
    }
    const rows = await this.db
      .insert(subscriptionPlans)
      .values({
        name: "Nazdikwala Premium",
        description: "City-wide search, expanded results, and price history.",
        price: "99.00",
        billingPeriod: "MONTHLY",
        features: ["City-wide search", "Unlimited results", "Price history"],
      })
      .returning();
    return rows[0]!;
  }

  async findPlanById(planId: string) {
    const rows = await this.db
      .select()
      .from(subscriptionPlans)
      .where(eq(subscriptionPlans.id, planId))
      .limit(1);
    return rows[0] ?? null;
  }

  async findLatestForUser(userId: string) {
    const rows = await this.db
      .select()
      .from(subscriptions)
      .where(eq(subscriptions.userId, userId))
      .orderBy(desc(subscriptions.createdAt))
      .limit(1);
    return rows[0] ?? null;
  }

  async findByProviderSubscriptionId(providerSubscriptionId: string) {
    const rows = await this.db
      .select()
      .from(subscriptions)
      .where(eq(subscriptions.providerSubscriptionId, providerSubscriptionId))
      .limit(1);
    return rows[0] ?? null;
  }

  async create(input: {
    userId: string;
    planId: string;
    status: "PENDING" | "ACTIVE" | "CANCELLED" | "EXPIRED";
    providerSubscriptionId?: string;
    startsAt?: Date;
    expiresAt?: Date;
  }) {
    const rows = await this.db.insert(subscriptions).values(input).returning();
    return rows[0]!;
  }

  async update(
    subscriptionId: string,
    input: Partial<{
      status: "PENDING" | "ACTIVE" | "CANCELLED" | "EXPIRED";
      startsAt: Date | null;
      expiresAt: Date | null;
      providerSubscriptionId: string;
    }>,
  ) {
    const rows = await this.db
      .update(subscriptions)
      .set({ ...input, updatedAt: new Date() })
      .where(eq(subscriptions.id, subscriptionId))
      .returning();
    return rows[0] ?? null;
  }

  async setProvider(subscriptionId: string, provider: "APPLE") {
    await this.db
      .update(subscriptions)
      .set({ provider, updatedAt: new Date() })
      .where(eq(subscriptions.id, subscriptionId));
  }

  async setProviderPlanId(planId: string, providerPlanId: string) {
    await this.db
      .update(subscriptionPlans)
      .set({ providerPlanId, updatedAt: new Date() })
      .where(eq(subscriptionPlans.id, planId));
  }
}
