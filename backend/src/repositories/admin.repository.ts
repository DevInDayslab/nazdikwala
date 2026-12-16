import {
  and,
  asc,
  desc,
  eq,
  ilike,
  inArray,
  ne,
  or,
  sql,
  type SQL,
} from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  adCampaigns,
  categories,
  coupons,
  couponRedemptions,
  deliveryPartners,
  deliveries,
  homeBanners,
  jobs,
  localEvents,
  masterProductRequests,
  masterProducts,
  notifications,
  orders,
  payments,
  products,
  refunds,
  reports,
  services,
  tableBookings,
  users,
  vendors,
} from "../db/schema/index.js";

type ListPagination = { limit?: number; offset?: number };

export class AdminRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async getDashboardMetrics() {
    const [userCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(users)
      .where(ne(users.role, "ADMIN"));

    const [vendorCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(vendors);

    const [orderCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(orders);

    const [completedOrderCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(orders)
      .where(eq(orders.orderStatus, "COMPLETED"));

    const [revenueRow] = await this.db
      .select({
        totalRevenue: sql<string>`coalesce(sum(${orders.totalAmount}), 0)`,
        platformFees: sql<string>`coalesce(sum(${orders.platformFee}), 0)`,
        deliveryFees: sql<string>`coalesce(sum(${orders.deliveryFee}), 0)`,
      })
      .from(orders)
      .where(
        inArray(orders.orderStatus, ["COMPLETED", "DELIVERED"]),
      );

    const [pendingVendorCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(vendors)
      .where(eq(vendors.verificationStatus, "PENDING"));

    const [pendingReportCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(reports)
      .where(eq(reports.status, "PENDING"));

    const [disputedPaymentCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(orders)
      .where(
        or(
          eq(orders.paymentStatus, "DISPUTED"),
          eq(orders.orderStatus, "DISPUTED"),
        ),
      );

    const [activeAdCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(adCampaigns)
      .where(eq(adCampaigns.status, "ACTIVE"));

    const [deliveryPartnerCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(deliveryPartners);

    const [activeCouponCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(coupons)
      .where(eq(coupons.isActive, true));

    const [pendingProductRequestCount] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(masterProductRequests)
      .where(eq(masterProductRequests.status, "PENDING"));

    return {
      userCount: userCount?.count ?? 0,
      vendorCount: vendorCount?.count ?? 0,
      orderCount: orderCount?.count ?? 0,
      completedOrderCount: completedOrderCount?.count ?? 0,
      totalRevenue: revenueRow?.totalRevenue ?? "0",
      platformFees: revenueRow?.platformFees ?? "0",
      deliveryFees: revenueRow?.deliveryFees ?? "0",
      pendingVendorCount: pendingVendorCount?.count ?? 0,
      pendingReportCount: pendingReportCount?.count ?? 0,
      pendingProductRequestCount: pendingProductRequestCount?.count ?? 0,
      disputedOrderCount: disputedPaymentCount?.count ?? 0,
      activeAdCampaignCount: activeAdCount?.count ?? 0,
      deliveryPartnerCount: deliveryPartnerCount?.count ?? 0,
      activeCouponCount: activeCouponCount?.count ?? 0,
    };
  }

  async listUsers(input: {
    search?: string;
    role?: (typeof users.$inferSelect)["role"];
    isActive?: boolean;
    limit?: number;
    offset?: number;
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions = [ne(users.role, "ADMIN")];

    if (input.role) {
      conditions.push(eq(users.role, input.role));
    }
    if (input.isActive !== undefined) {
      conditions.push(eq(users.isActive, input.isActive));
    }
    if (input.search) {
      const pattern = `%${input.search.trim()}%`;
      conditions.push(
        or(
          ilike(users.name, pattern),
          ilike(users.phone, pattern),
          ilike(users.email, pattern),
          sql`exists (
            select 1 from ${vendors}
            where ${vendors.ownerUserId} = ${users.id}
              and ${vendors.name} ilike ${pattern}
          )`,
        )!,
      );
    }

    const where = and(...conditions);
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(users)
      .where(where);

    const rows = await this.db
      .select({
        id: users.id,
        phone: users.phone,
        email: users.email,
        name: users.name,
        role: users.role,
        isActive: users.isActive,
        isPremium: users.isPremium,
        isVerified: users.isVerified,
        createdAt: users.createdAt,
      })
      .from(users)
      .where(where)
      .orderBy(desc(users.createdAt))
      .limit(limit)
      .offset(offset);

    const vendorOwnerIds = rows
      .filter((row) => row.role === "VENDOR")
      .map((row) => row.id);
    const shops =
      vendorOwnerIds.length === 0
        ? []
        : await this.db
            .select({
              ownerUserId: vendors.ownerUserId,
              shopName: vendors.name,
            })
            .from(vendors)
            .where(inArray(vendors.ownerUserId, vendorOwnerIds))
            .orderBy(desc(vendors.createdAt));

    const shopNameByOwner = new Map<string, string>();
    for (const shop of shops) {
      if (shop.ownerUserId && !shopNameByOwner.has(shop.ownerUserId)) {
        shopNameByOwner.set(shop.ownerUserId, shop.shopName);
      }
    }

    return {
      rows: rows.map((row) => ({
        ...row,
        shopName: shopNameByOwner.get(row.id) ?? null,
      })),
      total: countRow?.count ?? 0,
    };
  }

  async getUserById(userId: string) {
    const rows = await this.db
      .select()
      .from(users)
      .where(eq(users.id, userId))
      .limit(1);
    return rows[0] ?? null;
  }

  async updateUserActive(userId: string, isActive: boolean) {
    const rows = await this.db
      .update(users)
      .set({ isActive, updatedAt: new Date() })
      .where(eq(users.id, userId))
      .returning();
    return rows[0] ?? null;
  }

  async listVendors(input: {
    search?: string;
    verificationStatus?: (typeof vendors.$inferSelect)["verificationStatus"];
    operationalStatus?: (typeof vendors.$inferSelect)["operationalStatus"];
    limit?: number;
    offset?: number;
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: ReturnType<typeof eq>[] = [];

    if (input.verificationStatus) {
      conditions.push(eq(vendors.verificationStatus, input.verificationStatus));
    }
    if (input.operationalStatus) {
      conditions.push(eq(vendors.operationalStatus, input.operationalStatus));
    }
    if (input.search) {
      const pattern = `%${input.search.trim()}%`;
      conditions.push(
        or(
          ilike(vendors.name, pattern),
          ilike(vendors.phone, pattern),
          ilike(vendors.locality, pattern),
          ilike(vendors.uniqueNazdikwalaId, pattern),
        )!,
      );
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(vendors)
      .where(where);

    const rows = await this.db
      .select()
      .from(vendors)
      .where(where)
      .orderBy(desc(vendors.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listOrders(input: {
    orderStatus?: (typeof orders.$inferSelect)["orderStatus"];
    paymentStatus?: (typeof orders.$inferSelect)["paymentStatus"];
    paymentMode?: (typeof orders.$inferSelect)["paymentMode"];
    vendorId?: string;
    userId?: string;
    search?: string;
    limit?: number;
    offset?: number;
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: ReturnType<typeof eq>[] = [];

    if (input.orderStatus) {
      conditions.push(eq(orders.orderStatus, input.orderStatus));
    }
    if (input.paymentStatus) {
      conditions.push(eq(orders.paymentStatus, input.paymentStatus));
    }
    if (input.paymentMode) {
      conditions.push(eq(orders.paymentMode, input.paymentMode));
    }
    if (input.vendorId) {
      conditions.push(eq(orders.vendorId, input.vendorId));
    }
    if (input.userId) {
      conditions.push(eq(orders.userId, input.userId));
    }
    if (input.search) {
      conditions.push(ilike(orders.orderNumber, `%${input.search.trim()}%`));
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(orders)
      .where(where);

    const rows = await this.db
      .select()
      .from(orders)
      .where(where)
      .orderBy(desc(orders.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listDisputedOrders(limit = 100) {
    return this.db
      .select()
      .from(orders)
      .where(
        or(
          eq(orders.paymentStatus, "DISPUTED"),
          eq(orders.orderStatus, "DISPUTED"),
          // Disputes on already-paid orders leave the order status alone.
          sql`exists (select 1 from order_disputes d where d.order_id = ${orders.id} and d.status = 'OPEN')`,
        ),
      )
      .orderBy(desc(orders.createdAt))
      .limit(limit);
  }

  async listPayments(input: ListPagination & {
    status?: string;
    paymentMode?: (typeof payments.$inferSelect)["paymentMode"];
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: ReturnType<typeof eq>[] = [];

    if (input.status) {
      conditions.push(eq(payments.status, input.status));
    }
    if (input.paymentMode) {
      conditions.push(eq(payments.paymentMode, input.paymentMode));
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(payments)
      .where(where);

    const rows = await this.db
      .select()
      .from(payments)
      .where(where)
      .orderBy(desc(payments.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listRefunds(input: ListPagination) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;

    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(refunds);

    const rows = await this.db
      .select()
      .from(refunds)
      .orderBy(desc(refunds.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listDeliveryPartners(input: ListPagination & {
    verificationStatus?: (typeof deliveryPartners.$inferSelect)["verificationStatus"];
    availabilityStatus?: (typeof deliveryPartners.$inferSelect)["availabilityStatus"];
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: ReturnType<typeof eq>[] = [];

    if (input.verificationStatus) {
      conditions.push(
        eq(deliveryPartners.verificationStatus, input.verificationStatus),
      );
    }
    if (input.availabilityStatus) {
      conditions.push(
        eq(deliveryPartners.availabilityStatus, input.availabilityStatus),
      );
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(deliveryPartners)
      .where(where);

    const rows = await this.db
      .select()
      .from(deliveryPartners)
      .where(where)
      .orderBy(desc(deliveryPartners.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listDeliveriesForPartner(partnerId: string, limit = 50) {
    return this.db
      .select()
      .from(deliveries)
      .where(eq(deliveries.deliveryPartnerId, partnerId))
      .orderBy(desc(deliveries.createdAt))
      .limit(limit);
  }

  async listAdCampaigns(input: ListPagination & {
    status?: (typeof adCampaigns.$inferSelect)["status"];
    vendorId?: string;
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: ReturnType<typeof eq>[] = [];

    if (input.status) {
      conditions.push(eq(adCampaigns.status, input.status));
    }
    if (input.vendorId) {
      conditions.push(eq(adCampaigns.vendorId, input.vendorId));
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(adCampaigns)
      .where(where);

    const rows = await this.db
      .select()
      .from(adCampaigns)
      .where(where)
      .orderBy(desc(adCampaigns.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listCoupons(input: ListPagination & {
    fundingSource?: (typeof coupons.$inferSelect)["fundingSource"];
    isActive?: boolean;
    vendorId?: string;
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: ReturnType<typeof eq>[] = [];

    if (input.fundingSource) {
      conditions.push(eq(coupons.fundingSource, input.fundingSource));
    }
    if (input.isActive !== undefined) {
      conditions.push(eq(coupons.isActive, input.isActive));
    }
    if (input.vendorId) {
      conditions.push(eq(coupons.vendorId, input.vendorId));
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(coupons)
      .where(where);

    const rows = await this.db
      .select()
      .from(coupons)
      .where(where)
      .orderBy(desc(coupons.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async countCouponRedemptions(couponId: string) {
    const [row] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(couponRedemptions)
      .where(eq(couponRedemptions.couponId, couponId));
    return row?.count ?? 0;
  }

  async updateCouponActive(couponId: string, isActive: boolean) {
    const rows = await this.db
      .update(coupons)
      .set({ isActive, updatedAt: new Date() })
      .where(eq(coupons.id, couponId))
      .returning();
    return rows[0] ?? null;
  }

  async createPlatformCoupon(input: typeof coupons.$inferInsert) {
    const rows = await this.db.insert(coupons).values(input).returning();
    return rows[0];
  }

  async listCategories() {
    return this.db
      .select()
      .from(categories)
      .orderBy(asc(categories.name));
  }

  async createCategory(input: typeof categories.$inferInsert) {
    const rows = await this.db.insert(categories).values(input).returning();
    return rows[0];
  }

  async updateCategory(
    categoryId: string,
    patch: Partial<typeof categories.$inferInsert>,
  ) {
    const rows = await this.db
      .update(categories)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(categories.id, categoryId))
      .returning();
    return rows[0] ?? null;
  }

  async findCategoryById(categoryId: string) {
    const rows = await this.db
      .select()
      .from(categories)
      .where(eq(categories.id, categoryId))
      .limit(1);
    return rows[0] ?? null;
  }

  async findCategoryBySlug(slug: string) {
    const rows = await this.db
      .select()
      .from(categories)
      .where(eq(categories.slug, slug))
      .limit(1);
    return rows[0] ?? null;
  }

  async categoryIsInUse(categoryId: string) {
    const [vendorRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(vendors)
      .where(eq(vendors.categoryId, categoryId));
    if ((vendorRow?.count ?? 0) > 0) return true;

    const [productRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(products)
      .where(eq(products.categoryId, categoryId));
    if ((productRow?.count ?? 0) > 0) return true;

    const [serviceRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(services)
      .where(eq(services.categoryId, categoryId));
    if ((serviceRow?.count ?? 0) > 0) return true;

    const [jobRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(jobs)
      .where(eq(jobs.categoryId, categoryId));
    return (jobRow?.count ?? 0) > 0;
  }

  async deleteCategory(categoryId: string) {
    const rows = await this.db
      .delete(categories)
      .where(eq(categories.id, categoryId))
      .returning({ id: categories.id });
    return rows[0] ?? null;
  }

  async listMasterProducts(
    input: ListPagination & { search?: string; categorySlug?: string },
  ) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: SQL[] = [];

    if (input.categorySlug) {
      conditions.push(eq(masterProducts.categorySlug, input.categorySlug));
    }

    if (input.search) {
      const pattern = `%${input.search.trim()}%`;
      conditions.push(
        or(
          ilike(masterProducts.name, pattern),
          ilike(masterProducts.brand, pattern),
        )!,
      );
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(masterProducts)
      .where(where);

    const rows = await this.db
      .select()
      .from(masterProducts)
      .where(where)
      .orderBy(asc(masterProducts.name))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listProductsByVendor(vendorId: string, limit = 100) {
    return this.db
      .select()
      .from(products)
      .where(eq(products.vendorId, vendorId))
      .orderBy(asc(products.name))
      .limit(limit);
  }

  async listJobs(input: ListPagination & {
    status?: (typeof jobs.$inferSelect)["status"];
    vendorId?: string;
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: ReturnType<typeof eq>[] = [];

    if (input.status) {
      conditions.push(eq(jobs.status, input.status));
    }
    if (input.vendorId) {
      conditions.push(eq(jobs.vendorId, input.vendorId));
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(jobs)
      .where(where);

    const rows = await this.db
      .select()
      .from(jobs)
      .where(where)
      .orderBy(desc(jobs.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listServices(input: ListPagination & { vendorId?: string }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: ReturnType<typeof eq>[] = [];

    if (input.vendorId) {
      conditions.push(eq(services.vendorId, input.vendorId));
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(services)
      .where(where);

    const rows = await this.db
      .select()
      .from(services)
      .where(where)
      .orderBy(desc(services.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listTableBookings(input: ListPagination & {
    status?: (typeof tableBookings.$inferSelect)["status"];
    vendorId?: string;
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: ReturnType<typeof eq>[] = [];

    if (input.status) {
      conditions.push(eq(tableBookings.status, input.status));
    }
    if (input.vendorId) {
      conditions.push(eq(tableBookings.vendorId, input.vendorId));
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(tableBookings)
      .where(where);

    const rows = await this.db
      .select()
      .from(tableBookings)
      .where(where)
      .orderBy(desc(tableBookings.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listEvents(input: ListPagination & {
    status?: (typeof localEvents.$inferSelect)["status"];
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const conditions: ReturnType<typeof eq>[] = [];

    if (input.status) {
      conditions.push(eq(localEvents.status, input.status));
    }

    const where = conditions.length > 0 ? and(...conditions) : undefined;
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(localEvents)
      .where(where);

    const rows = await this.db
      .select()
      .from(localEvents)
      .where(where)
      .orderBy(desc(localEvents.startsAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async listRecentNotifications(limit = 50) {
    return this.db
      .select()
      .from(notifications)
      .orderBy(desc(notifications.createdAt))
      .limit(limit);
  }

  async getAnalyticsOverview() {
    const metrics = await this.getDashboardMetrics();

    const ordersByStatus = await this.db
      .select({
        status: orders.orderStatus,
        count: sql<number>`count(*)::int`,
      })
      .from(orders)
      .groupBy(orders.orderStatus);

    const ordersByPaymentMode = await this.db
      .select({
        mode: orders.paymentMode,
        count: sql<number>`count(*)::int`,
      })
      .from(orders)
      .groupBy(orders.paymentMode);

    const vendorsByVerification = await this.db
      .select({
        status: vendors.verificationStatus,
        count: sql<number>`count(*)::int`,
      })
      .from(vendors)
      .groupBy(vendors.verificationStatus);

    const usersByRole = await this.db
      .select({
        role: users.role,
        count: sql<number>`count(*)::int`,
      })
      .from(users)
      .where(ne(users.role, "ADMIN"))
      .groupBy(users.role);

    return {
      metrics,
      ordersByStatus,
      ordersByPaymentMode,
      vendorsByVerification,
      usersByRole,
    };
  }

  async countOrdersForUser(userId: string) {
    const [row] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(orders)
      .where(eq(orders.userId, userId));
    return row?.count ?? 0;
  }

  async countOrdersForVendor(vendorId: string) {
    const [row] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(orders)
      .where(eq(orders.vendorId, vendorId));
    return row?.count ?? 0;
  }

  async listCustomProductListings(input: ListPagination) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const where = eq(products.needsReview, true);
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(products)
      .where(where);
    const rows = await this.db
      .select({
        product: products,
        vendorName: vendors.name,
      })
      .from(products)
      .innerJoin(vendors, eq(products.vendorId, vendors.id))
      .where(where)
      .orderBy(desc(products.createdAt))
      .limit(limit)
      .offset(offset);
    return { rows, total: countRow?.count ?? 0 };
  }

  async listCustomServiceListings(input: ListPagination) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const where = eq(services.needsReview, true);
    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(services)
      .where(where);
    const rows = await this.db
      .select({
        service: services,
        vendorName: vendors.name,
      })
      .from(services)
      .innerJoin(vendors, eq(services.vendorId, vendors.id))
      .where(where)
      .orderBy(desc(services.createdAt))
      .limit(limit)
      .offset(offset);
    return { rows, total: countRow?.count ?? 0 };
  }

  async findProductById(id: string) {
    const rows = await this.db
      .select()
      .from(products)
      .where(eq(products.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async findServiceById(id: string) {
    const rows = await this.db
      .select()
      .from(services)
      .where(eq(services.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async clearProductReview(id: string) {
    const rows = await this.db
      .update(products)
      .set({ needsReview: false, updatedAt: new Date() })
      .where(eq(products.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async clearServiceReview(id: string) {
    const rows = await this.db
      .update(services)
      .set({ needsReview: false, updatedAt: new Date() })
      .where(eq(services.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async attachMasterProduct(productId: string, masterProductId: string) {
    const rows = await this.db
      .update(products)
      .set({
        masterProductId,
        needsReview: false,
        updatedAt: new Date(),
      })
      .where(eq(products.id, productId))
      .returning();
    return rows[0] ?? null;
  }

  async listHomeBanners(options: { activeOnly?: boolean } = {}) {
    return this.db
      .select()
      .from(homeBanners)
      .where(options.activeOnly ? eq(homeBanners.isActive, true) : undefined)
      .orderBy(asc(homeBanners.sortOrder), asc(homeBanners.createdAt));
  }

  async findHomeBannerById(bannerId: string) {
    const rows = await this.db
      .select()
      .from(homeBanners)
      .where(eq(homeBanners.id, bannerId))
      .limit(1);
    return rows[0] ?? null;
  }

  async createHomeBanner(input: typeof homeBanners.$inferInsert) {
    const rows = await this.db.insert(homeBanners).values(input).returning();
    return rows[0]!;
  }

  async updateHomeBanner(
    bannerId: string,
    patch: Partial<typeof homeBanners.$inferInsert>,
  ) {
    const rows = await this.db
      .update(homeBanners)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(homeBanners.id, bannerId))
      .returning();
    return rows[0] ?? null;
  }

  async deleteHomeBanner(bannerId: string) {
    await this.db.delete(homeBanners).where(eq(homeBanners.id, bannerId));
  }
}
