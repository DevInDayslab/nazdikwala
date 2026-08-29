import {
  and,
  count,
  desc,
  eq,
  gte,
  ilike,
  inArray,
  lte,
  or,
  sql,
} from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  adCampaigns,
  ads,
  adEvents,
  auditLogs,
  categories,
  coupons,
  couponRedemptions,
  deliveries,
  deliveryPartners,
  jobs,
  masterProducts,
  orders,
  payments,
  paymentEvents,
  platformSettings,
  refunds,
  reports,
  services,
  users,
  vendors,
  whatsappEvents,
} from "../db/schema/index.js";

export type AdminListInput = {
  limit?: number;
  offset?: number;
  query?: string;
  status?: string;
  role?: string;
  sortBy?: string;
  sortDir?: "asc" | "desc";
};

export class AdminRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async createAuditLog(input: {
    adminUserId: string;
    action: string;
    entityType: string;
    entityId?: string;
    beforeValue?: Record<string, unknown> | null;
    afterValue?: Record<string, unknown> | null;
    metadata?: Record<string, unknown> | null;
    ipAddress?: string;
  }) {
    const rows = await this.db.insert(auditLogs).values(input).returning();
    return rows[0];
  }

  async listAuditLogs(input: AdminListInput & { action?: string; entityType?: string }) {
    const limit = input.limit ?? 50;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.action) conditions.push(eq(auditLogs.action, input.action));
    if (input.entityType) conditions.push(eq(auditLogs.entityType, input.entityType));
    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(
        or(
          ilike(auditLogs.action, pattern),
          ilike(auditLogs.entityType, pattern),
          ilike(auditLogs.entityId, pattern),
        )!,
      );
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    return this.db
      .select({
        log: auditLogs,
        adminName: users.name,
        adminPhone: users.phone,
      })
      .from(auditLogs)
      .leftJoin(users, eq(auditLogs.adminUserId, users.id))
      .where(whereClause)
      .orderBy(desc(auditLogs.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async getSetting(key: string) {
    const rows = await this.db
      .select()
      .from(platformSettings)
      .where(eq(platformSettings.key, key))
      .limit(1);
    return rows[0] ?? null;
  }

  async listSettings() {
    return this.db
      .select()
      .from(platformSettings)
      .orderBy(platformSettings.key);
  }

  async upsertSetting(input: {
    key: string;
    value: unknown;
    description?: string;
    updatedByUserId: string;
  }) {
    const existing = await this.getSetting(input.key);
    if (existing) {
      const rows = await this.db
        .update(platformSettings)
        .set({
          value: input.value,
          description: input.description ?? existing.description,
          updatedByUserId: input.updatedByUserId,
          updatedAt: new Date(),
        })
        .where(eq(platformSettings.key, input.key))
        .returning();
      return rows[0];
    }
    const rows = await this.db
      .insert(platformSettings)
      .values({
        key: input.key,
        value: input.value,
        description: input.description,
        updatedByUserId: input.updatedByUserId,
      })
      .returning();
    return rows[0];
  }

  async listUsers(input: AdminListInput) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.role) {
      conditions.push(
        eq(users.role, input.role as (typeof users.$inferSelect)["role"]),
      );
    }
    if (input.status === "active") conditions.push(eq(users.isActive, true));
    if (input.status === "blocked") conditions.push(eq(users.isActive, false));
    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(
        or(
          ilike(users.name, pattern),
          ilike(users.phone, pattern),
          ilike(users.email, pattern),
        )!,
      );
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    return this.db
      .select()
      .from(users)
      .where(whereClause)
      .orderBy(desc(users.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async countUsers(input: Pick<AdminListInput, "query" | "role" | "status"> = {}) {
    const conditions = [];
    if (input.role) {
      conditions.push(
        eq(users.role, input.role as (typeof users.$inferSelect)["role"]),
      );
    }
    if (input.status === "active") conditions.push(eq(users.isActive, true));
    if (input.status === "blocked") conditions.push(eq(users.isActive, false));
    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(
        or(
          ilike(users.name, pattern),
          ilike(users.phone, pattern),
          ilike(users.email, pattern),
        )!,
      );
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    const rows = await this.db
      .select({ total: count() })
      .from(users)
      .where(whereClause);
    return rows[0]?.total ?? 0;
  }

  async setUserActive(userId: string, isActive: boolean) {
    const rows = await this.db
      .update(users)
      .set({ isActive, updatedAt: new Date() })
      .where(eq(users.id, userId))
      .returning();
    return rows[0] ?? null;
  }

  async listVendors(input: AdminListInput) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.status) {
      conditions.push(
        eq(
          vendors.verificationStatus,
          input.status as (typeof vendors.$inferSelect)["verificationStatus"],
        ),
      );
    }
    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(
        or(
          ilike(vendors.name, pattern),
          ilike(vendors.phone, pattern),
          ilike(vendors.locality, pattern),
          ilike(vendors.uniqueNazdikwalaId, pattern),
        )!,
      );
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    return this.db
      .select()
      .from(vendors)
      .where(whereClause)
      .orderBy(desc(vendors.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async countVendors(input: Pick<AdminListInput, "query" | "status"> = {}) {
    const conditions = [];
    if (input.status) {
      conditions.push(
        eq(
          vendors.verificationStatus,
          input.status as (typeof vendors.$inferSelect)["verificationStatus"],
        ),
      );
    }
    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(
        or(
          ilike(vendors.name, pattern),
          ilike(vendors.phone, pattern),
          ilike(vendors.locality, pattern),
        )!,
      );
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    const rows = await this.db
      .select({ total: count() })
      .from(vendors)
      .where(whereClause);
    return rows[0]?.total ?? 0;
  }

  async listOrders(input: AdminListInput & {
    paymentStatus?: string;
    vendorId?: string;
    userId?: string;
    paymentMode?: string;
  }) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.status) {
      conditions.push(
        eq(
          orders.orderStatus,
          input.status as (typeof orders.$inferSelect)["orderStatus"],
        ),
      );
    }
    if (input.paymentStatus) {
      conditions.push(
        eq(
          orders.paymentStatus,
          input.paymentStatus as (typeof orders.$inferSelect)["paymentStatus"],
        ),
      );
    }
    if (input.paymentMode) {
      conditions.push(
        eq(
          orders.paymentMode,
          input.paymentMode as (typeof orders.$inferSelect)["paymentMode"],
        ),
      );
    }
    if (input.vendorId) conditions.push(eq(orders.vendorId, input.vendorId));
    if (input.userId) conditions.push(eq(orders.userId, input.userId));
    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(ilike(orders.orderNumber, pattern));
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    return this.db
      .select()
      .from(orders)
      .where(whereClause)
      .orderBy(desc(orders.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async countOrders(input: Pick<AdminListInput, "status" | "query"> & {
    paymentStatus?: string;
  } = {}) {
    const conditions = [];
    if (input.status) {
      conditions.push(
        eq(
          orders.orderStatus,
          input.status as (typeof orders.$inferSelect)["orderStatus"],
        ),
      );
    }
    if (input.paymentStatus) {
      conditions.push(
        eq(
          orders.paymentStatus,
          input.paymentStatus as (typeof orders.$inferSelect)["paymentStatus"],
        ),
      );
    }
    if (input.query) {
      conditions.push(ilike(orders.orderNumber, `%${input.query}%`));
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    const rows = await this.db
      .select({ total: count() })
      .from(orders)
      .where(whereClause);
    return rows[0]?.total ?? 0;
  }

  async listPaymentDisputedOrders() {
    return this.db
      .select()
      .from(orders)
      .where(eq(orders.paymentStatus, "DISPUTED"))
      .orderBy(desc(orders.createdAt))
      .limit(100);
  }

  async listPayments(input: AdminListInput) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.status) conditions.push(eq(payments.status, input.status));
    return this.db
      .select({
        payment: payments,
        orderNumber: orders.orderNumber,
        orderStatus: orders.orderStatus,
        paymentMode: orders.paymentMode,
      })
      .from(payments)
      .innerJoin(orders, eq(payments.orderId, orders.id))
      .where(conditions.length > 0 ? and(...conditions) : undefined)
      .orderBy(desc(payments.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async listPaymentEvents(input: AdminListInput) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    return this.db
      .select()
      .from(paymentEvents)
      .orderBy(desc(paymentEvents.processedAt))
      .limit(limit)
      .offset(offset);
  }

  async listRefunds(input: AdminListInput) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.status) conditions.push(eq(refunds.status, input.status));
    return this.db
      .select({
        refund: refunds,
        orderNumber: orders.orderNumber,
      })
      .from(refunds)
      .innerJoin(orders, eq(refunds.orderId, orders.id))
      .where(conditions.length > 0 ? and(...conditions) : undefined)
      .orderBy(desc(refunds.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async listDeliveryPartners(input: AdminListInput) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.status) {
      conditions.push(
        eq(
          deliveryPartners.verificationStatus,
          input.status as (typeof deliveryPartners.$inferSelect)["verificationStatus"],
        ),
      );
    }
    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(
        or(
          ilike(deliveryPartners.name, pattern),
          ilike(deliveryPartners.phone, pattern),
        )!,
      );
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    return this.db
      .select()
      .from(deliveryPartners)
      .where(whereClause)
      .orderBy(desc(deliveryPartners.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async updateDeliveryPartner(
    id: string,
    input: Partial<{
      verificationStatus: (typeof deliveryPartners.$inferSelect)["verificationStatus"];
      availabilityStatus: (typeof deliveryPartners.$inferSelect)["availabilityStatus"];
      cashLimit: string;
      name: string | null;
    }>,
  ) {
    const rows = await this.db
      .update(deliveryPartners)
      .set({ ...input, updatedAt: new Date() })
      .where(eq(deliveryPartners.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async listDeliveriesForPartner(partnerId: string, limit = 50) {
    return this.db
      .select({
        delivery: deliveries,
        orderNumber: orders.orderNumber,
        orderTotal: orders.totalAmount,
      })
      .from(deliveries)
      .innerJoin(orders, eq(deliveries.orderId, orders.id))
      .where(eq(deliveries.deliveryPartnerId, partnerId))
      .orderBy(desc(deliveries.createdAt))
      .limit(limit);
  }

  async listAdCampaigns(input: AdminListInput & { vendorId?: string }) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.status) {
      conditions.push(
        eq(
          adCampaigns.status,
          input.status as (typeof adCampaigns.$inferSelect)["status"],
        ),
      );
    }
    if (input.vendorId) conditions.push(eq(adCampaigns.vendorId, input.vendorId));
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    return this.db
      .select({
        campaign: adCampaigns,
        vendorName: vendors.name,
      })
      .from(adCampaigns)
      .innerJoin(vendors, eq(adCampaigns.vendorId, vendors.id))
      .where(whereClause)
      .orderBy(desc(adCampaigns.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async updateAdCampaignStatus(
    id: string,
    status: (typeof adCampaigns.$inferSelect)["status"],
  ) {
    const rows = await this.db
      .update(adCampaigns)
      .set({ status, updatedAt: new Date() })
      .where(eq(adCampaigns.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async getAdCampaignAnalytics(campaignId: string) {
    const impressions = await this.db
      .select({ total: count() })
      .from(adEvents)
      .innerJoin(ads, eq(adEvents.adId, ads.id))
      .where(
        and(eq(ads.campaignId, campaignId), eq(adEvents.eventType, "IMPRESSION")),
      );
    const clicks = await this.db
      .select({ total: count() })
      .from(adEvents)
      .innerJoin(ads, eq(adEvents.adId, ads.id))
      .where(
        and(eq(ads.campaignId, campaignId), eq(adEvents.eventType, "CLICK")),
      );
    return {
      impressions: impressions[0]?.total ?? 0,
      clicks: clicks[0]?.total ?? 0,
    };
  }

  async listCoupons(input: AdminListInput & { fundingSource?: string }) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.fundingSource) {
      conditions.push(
        eq(
          coupons.fundingSource,
          input.fundingSource as (typeof coupons.$inferSelect)["fundingSource"],
        ),
      );
    }
    if (input.status === "active") conditions.push(eq(coupons.isActive, true));
    if (input.status === "inactive") conditions.push(eq(coupons.isActive, false));
    if (input.query) {
      conditions.push(ilike(coupons.code, `%${input.query}%`));
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    return this.db
      .select({
        coupon: coupons,
        vendorName: vendors.name,
        redemptionCount: sql<number>`(
          SELECT count(*)::int FROM ${couponRedemptions}
          WHERE ${couponRedemptions.couponId} = ${coupons.id}
        )`,
      })
      .from(coupons)
      .leftJoin(vendors, eq(coupons.vendorId, vendors.id))
      .where(whereClause)
      .orderBy(desc(coupons.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async createPlatformCoupon(input: {
    code: string;
    discountType: (typeof coupons.$inferSelect)["discountType"];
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
        vendorId: null,
        code: input.code.toUpperCase(),
        fundingSource: "PLATFORM",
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
    return rows[0];
  }

  async setCouponActive(couponId: string, isActive: boolean) {
    const rows = await this.db
      .update(coupons)
      .set({ isActive, updatedAt: new Date() })
      .where(eq(coupons.id, couponId))
      .returning();
    return rows[0] ?? null;
  }

  async listMasterProducts(input: AdminListInput) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(
        or(
          ilike(masterProducts.name, pattern),
          ilike(masterProducts.brand, pattern),
          ilike(masterProducts.barcode, pattern),
        )!,
      );
    }
    if (input.status === "active") conditions.push(eq(masterProducts.isActive, true));
    if (input.status === "inactive") conditions.push(eq(masterProducts.isActive, false));
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    return this.db
      .select()
      .from(masterProducts)
      .where(whereClause)
      .orderBy(desc(masterProducts.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async upsertMasterProduct(input: {
    id?: string;
    name: string;
    brand?: string | null;
    categorySlug?: string | null;
    barcode?: string | null;
    imageUrl?: string | null;
    description?: string | null;
    suggestedMrp?: string | null;
    isActive?: boolean;
  }) {
    if (input.id) {
      const rows = await this.db
        .update(masterProducts)
        .set({
          name: input.name,
          brand: input.brand ?? null,
          categorySlug: input.categorySlug ?? null,
          barcode: input.barcode ?? null,
          imageUrl: input.imageUrl ?? null,
          description: input.description ?? null,
          suggestedMrp: input.suggestedMrp ?? null,
          isActive: input.isActive ?? true,
          updatedAt: new Date(),
        })
        .where(eq(masterProducts.id, input.id))
        .returning();
      return rows[0];
    }
    const rows = await this.db
      .insert(masterProducts)
      .values({
        name: input.name,
        brand: input.brand ?? null,
        categorySlug: input.categorySlug ?? null,
        barcode: input.barcode ?? null,
        imageUrl: input.imageUrl ?? null,
        description: input.description ?? null,
        suggestedMrp: input.suggestedMrp ?? null,
        isActive: input.isActive ?? true,
      })
      .returning();
    return rows[0];
  }

  async listAllCategories() {
    return this.db.select().from(categories).orderBy(categories.name);
  }

  async upsertCategory(input: {
    id?: string;
    name: string;
    slug: string;
    description?: string | null;
    icon?: string | null;
    imageUrl?: string | null;
    vendorKind?: (typeof categories.$inferSelect)["vendorKind"];
    parentId?: string | null;
    isActive?: boolean;
  }) {
    if (input.id) {
      const rows = await this.db
        .update(categories)
        .set({
          name: input.name,
          slug: input.slug,
          description: input.description ?? null,
          icon: input.icon ?? null,
          imageUrl: input.imageUrl ?? null,
          vendorKind: input.vendorKind ?? "SHOP",
          parentId: input.parentId ?? null,
          isActive: input.isActive ?? true,
          updatedAt: new Date(),
        })
        .where(eq(categories.id, input.id))
        .returning();
      return rows[0];
    }
    const rows = await this.db
      .insert(categories)
      .values({
        name: input.name,
        slug: input.slug,
        description: input.description ?? null,
        icon: input.icon ?? null,
        imageUrl: input.imageUrl ?? null,
        vendorKind: input.vendorKind ?? "SHOP",
        parentId: input.parentId ?? null,
        isActive: input.isActive ?? true,
      })
      .returning();
    return rows[0];
  }

  async listJobs(input: AdminListInput) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.status) {
      conditions.push(
        eq(jobs.status, input.status as (typeof jobs.$inferSelect)["status"]),
      );
    }
    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(ilike(jobs.title, pattern));
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    return this.db
      .select({
        job: jobs,
        vendorName: vendors.name,
      })
      .from(jobs)
      .innerJoin(vendors, eq(jobs.vendorId, vendors.id))
      .where(whereClause)
      .orderBy(desc(jobs.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async updateJobStatus(id: string, status: (typeof jobs.$inferSelect)["status"]) {
    const rows = await this.db
      .update(jobs)
      .set({ status, updatedAt: new Date() })
      .where(eq(jobs.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async listServices(input: AdminListInput) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    const conditions = [];
    if (input.query) {
      conditions.push(ilike(services.name, `%${input.query}%`));
    }
    const whereClause = conditions.length > 0 ? and(...conditions) : undefined;
    return this.db
      .select({
        service: services,
        vendorName: vendors.name,
      })
      .from(services)
      .innerJoin(vendors, eq(services.vendorId, vendors.id))
      .where(whereClause)
      .orderBy(desc(services.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async listWhatsAppEvents(input: AdminListInput) {
    const limit = input.limit ?? 20;
    const offset = input.offset ?? 0;
    return this.db
      .select()
      .from(whatsappEvents)
      .orderBy(desc(whatsappEvents.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async getDashboardStats() {
    const [
      userCount,
      vendorCount,
      partnerCount,
      orderCount,
      pendingVendors,
      pendingReports,
      disputedPayments,
      activeAds,
      gmv,
    ] = await Promise.all([
      this.db.select({ total: count() }).from(users),
      this.db.select({ total: count() }).from(vendors),
      this.db.select({ total: count() }).from(deliveryPartners),
      this.db.select({ total: count() }).from(orders),
      this.db
        .select({ total: count() })
        .from(vendors)
        .where(eq(vendors.verificationStatus, "PENDING")),
      this.db
        .select({ total: count() })
        .from(reports)
        .where(eq(reports.status, "PENDING")),
      this.db
        .select({ total: count() })
        .from(orders)
        .where(eq(orders.paymentStatus, "DISPUTED")),
      this.db
        .select({ total: count() })
        .from(adCampaigns)
        .where(eq(adCampaigns.status, "ACTIVE")),
      this.db
        .select({
          total: sql<string>`coalesce(sum(${orders.totalAmount}), 0)`,
        })
        .from(orders)
        .where(inArray(orders.orderStatus, ["COMPLETED", "DELIVERED"])),
    ]);

    const last7Days = new Date();
    last7Days.setDate(last7Days.getDate() - 7);
    const recentOrders = await this.db
      .select({ total: count() })
      .from(orders)
      .where(gte(orders.createdAt, last7Days));

    return {
      totalUsers: userCount[0]?.total ?? 0,
      totalVendors: vendorCount[0]?.total ?? 0,
      totalDeliveryPartners: partnerCount[0]?.total ?? 0,
      totalOrders: orderCount[0]?.total ?? 0,
      pendingVendorCount: pendingVendors[0]?.total ?? 0,
      pendingReportCount: pendingReports[0]?.total ?? 0,
      disputedPaymentCount: disputedPayments[0]?.total ?? 0,
      activeAdCampaignCount: activeAds[0]?.total ?? 0,
      gmvTotal: gmv[0]?.total ?? "0",
      ordersLast7Days: recentOrders[0]?.total ?? 0,
    };
  }
}
