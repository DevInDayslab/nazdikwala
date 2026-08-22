import { and, eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { couponRedemptions, coupons } from "../db/schema/index.js";

export class CouponRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findByCode(code: string) {
    const rows = await this.db
      .select()
      .from(coupons)
      .where(eq(coupons.code, code.toUpperCase()))
      .limit(1);
    return rows[0] ?? null;
  }

  async countUserRedemptions(couponId: string, userId: string) {
    const rows = await this.db
      .select()
      .from(couponRedemptions)
      .where(
        and(
          eq(couponRedemptions.couponId, couponId),
          eq(couponRedemptions.userId, userId),
        ),
      );
    return rows.length;
  }

  async isCouponValid(coupon: typeof coupons.$inferSelect) {
    if (!coupon.isActive) return false;
    const now = new Date();
    if (coupon.startsAt && coupon.startsAt > now) return false;
    if (coupon.expiresAt && coupon.expiresAt < now) return false;
    return true;
  }

  async createRedemption(input: {
    couponId: string;
    userId: string;
    orderId: string;
    discountAmount: string;
  }) {
    const rows = await this.db.insert(couponRedemptions).values(input).returning();
    return rows[0];
  }
}
