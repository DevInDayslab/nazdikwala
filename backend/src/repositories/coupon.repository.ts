import { and, desc, eq } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { couponRedemptions, coupons } from "../db/schema/index.js";

export class CouponRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findById(couponId: string) {
    const rows = await this.db
      .select()
      .from(coupons)
      .where(eq(coupons.id, couponId))
      .limit(1);
    return rows[0] ?? null;
  }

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

  async countTotalRedemptions(couponId: string) {
    const rows = await this.db
      .select()
      .from(couponRedemptions)
      .where(eq(couponRedemptions.couponId, couponId));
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

  async listByVendor(vendorId: string) {
    return this.db
      .select()
      .from(coupons)
      .where(eq(coupons.vendorId, vendorId))
      .orderBy(desc(coupons.createdAt));
  }

  async updateActive(couponId: string, vendorId: string, isActive: boolean) {
    const rows = await this.db
      .update(coupons)
      .set({ isActive, updatedAt: new Date() })
      .where(and(eq(coupons.id, couponId), eq(coupons.vendorId, vendorId)))
      .returning();
    return rows[0] ?? null;
  }

  async deleteByVendor(couponId: string, vendorId: string) {
    const rows = await this.db
      .delete(coupons)
      .where(and(eq(coupons.id, couponId), eq(coupons.vendorId, vendorId)))
      .returning({ id: coupons.id });
    return rows[0] ?? null;
  }

  async createVendorCoupon(input: {
    vendorId: string;
    code: string;
    discountType: "PERCENTAGE" | "FIXED_AMOUNT" | "FREE_DELIVERY";
    discountValue: string;
    maximumDiscount?: string | null;
    minimumOrderValue?: string | null;
    usageLimit?: number | null;
    perUserLimit?: number | null;
    startsAt?: Date | null;
    expiresAt?: Date | null;
    label?: string | null;
  }) {
    const rows = await this.db
      .insert(coupons)
      .values({
        vendorId: input.vendorId,
        code: input.code.toUpperCase(),
        fundingSource: "VENDOR",
        discountType: input.discountType,
        discountValue: input.discountValue,
        maximumDiscount: input.maximumDiscount ?? null,
        minimumOrderValue: input.minimumOrderValue ?? null,
        usageLimit: input.usageLimit ?? null,
        perUserLimit: input.perUserLimit ?? null,
        startsAt: input.startsAt ?? null,
        expiresAt: input.expiresAt ?? null,
        label: input.label ?? null,
        isActive: true,
      })
      .returning();
    return rows[0]!;
  }
}
