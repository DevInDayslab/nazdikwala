import { and, desc, eq, gt, gte, ilike, inArray, isNotNull, isNull, lte, or, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import { TEST_VENDOR_NAME_SQL_REGEX } from "../utils/test-vendors.js";
import type * as schema from "../db/schema/index.js";
import {
  adCampaigns,
  ads,
  categories,
  favorites,
  products,
  services,
  orders,
  vendorDeliveryContacts,
  vendorOperatingHours,
  vendorPaymentProfiles,
  vendors,
} from "../db/schema/index.js";

export type DiscoverCandidatesInput = {
  minLat: number;
  maxLat: number;
  minLng: number;
  maxLng: number;
  lat?: number;
  lng?: number;
  limit?: number;
  categoryId?: string;
  vendorKind?: "SHOP" | "SERVICE_PROVIDER";
  lateNight?: boolean;
  minRating?: number;
  query?: string;
  excludeTestVendors?: boolean;
};

export type VendorTextSearchOptions = {
  lat?: number;
  lng?: number;
  categoryId?: string;
  vendorKind?: "SHOP" | "SERVICE_PROVIDER";
  lateNight?: boolean;
  minRating?: number;
};

/** Closing times that count as "late night": 11 PM or later, past midnight, or 24 hours. */
export const LATE_CLOSE_PATTERN =
  "^(24 ?(hours|hrs)|11:[0-5][0-9] ?pm|(12|0?[1-5]):[0-5][0-9] ?am|(23|0?[0-5]):[0-5][0-9])$";

const LATE_CLOSE_REGEX = new RegExp(LATE_CLOSE_PATTERN, "i");

export function isLateNightVendor(vendor: {
  isLateNight: boolean;
  closeTime: string | null;
}) {
  return vendor.isLateNight || LATE_CLOSE_REGEX.test(vendor.closeTime?.trim() ?? "");
}

function lateNightSql() {
  return or(
    eq(vendors.isLateNight, true),
    sql`trim(${vendors.closeTime}) ~* ${LATE_CLOSE_PATTERN}`,
  )!;
}

function vendorDistanceSql(lat: number, lng: number) {
  return sql`((${vendors.latitude})::float - ${lat}) * ((${vendors.latitude})::float - ${lat}) + ((${vendors.longitude})::float - ${lng}) * ((${vendors.longitude})::float - ${lng})`;
}

function vendorFilterConditions(options?: VendorTextSearchOptions) {
  const conditions: Array<ReturnType<typeof eq> | ReturnType<typeof gte>> = [];
  if (options?.categoryId) {
    conditions.push(eq(vendors.categoryId, options.categoryId));
  }
  if (options?.vendorKind) {
    conditions.push(eq(vendors.vendorKind, options.vendorKind));
  }
  if (options?.lateNight) {
    conditions.push(lateNightSql() as ReturnType<typeof eq>);
  }
  if (options?.minRating != null) {
    conditions.push(
      gte(vendors.ratingAverage, String(options.minRating.toFixed(2))),
    );
  }
  return conditions;
}

export class VendorRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findById(vendorId: string) {
    const rows = await this.db
      .select()
      .from(vendors)
      .where(eq(vendors.id, vendorId))
      .limit(1);
    return rows[0] ?? null;
  }

  async findByOwnerUserId(ownerUserId: string) {
    const rows = await this.db
      .select()
      .from(vendors)
      .where(eq(vendors.ownerUserId, ownerUserId))
      .limit(1);
    return rows[0] ?? null;
  }

  async createVendor(input: {
    ownerUserId: string;
    name: string;
    phone: string;
    whatsappNumber: string;
    uniqueNazdikwalaId: string;
    categoryId: string | null;
    vendorKind: "SHOP" | "SERVICE_PROVIDER";
    latitude: string;
    longitude: string;
    locality: string | null;
    address: string | null;
    coverImageUrl: string | null;
    imageUrl?: string | null;
    supportsDelivery: boolean;
    supportsBooking: boolean;
    deliveryFee: string;
    openTime: string;
    closeTime: string;
    description: string | null;
    fssaiLicenseNumber?: string | null;
    customCategoryLabel?: string | null;
    verificationStatus?: "PENDING" | "VERIFIED" | "REJECTED" | "SUSPENDED";
  }) {
    const rows = await this.db
      .insert(vendors)
      .values({
        ownerUserId: input.ownerUserId,
        name: input.name,
        phone: input.phone,
        whatsappNumber: input.whatsappNumber,
        uniqueNazdikwalaId: input.uniqueNazdikwalaId,
        categoryId: input.categoryId,
        vendorKind: input.vendorKind,
        latitude: input.latitude,
        longitude: input.longitude,
        locality: input.locality,
        address: input.address,
        coverImageUrl: input.coverImageUrl,
        imageUrl: input.imageUrl ?? null,
        supportsDelivery: input.supportsDelivery,
        supportsBooking: input.supportsBooking,
        deliveryFee: input.deliveryFee,
        openTime: input.openTime,
        closeTime: input.closeTime,
        description: input.description,
        fssaiLicenseNumber: input.fssaiLicenseNumber ?? null,
        customCategoryLabel: input.customCategoryLabel ?? null,
        verificationStatus: input.verificationStatus ?? "PENDING",
        operationalStatus: "OPEN",
      })
      .returning();
    return rows[0]!;
  }

  async updateVendor(
    vendorId: string,
    input: Partial<{
      name: string;
      description: string | null;
      locality: string | null;
      address: string | null;
      city: string | null;
      latitude: string;
      longitude: string;
      coverImageUrl: string | null;
      coverMedia: Array<{ type: "IMAGE" | "VIDEO"; url: string }>;
      imageUrl: string | null;
      about: string | null;
      categoryId: string | null;
      customCategoryLabel: string | null;
      fssaiLicenseNumber: string | null;
      supportsDelivery: boolean;
      supportsBooking: boolean;
      deliveryFee: string;
      openTime: string;
      closeTime: string;
      whatsappNumber: string;
      operationalStatus: "OPEN" | "CLOSED" | "BUSY";
      isLateNight: boolean;
      verificationStatus: "PENDING" | "VERIFIED" | "REJECTED" | "SUSPENDED";
    }>,
  ) {
    const rows = await this.db
      .update(vendors)
      .set({
        ...input,
        updatedAt: new Date(),
      })
      .where(eq(vendors.id, vendorId))
      .returning();
    return rows[0] ?? null;
  }

  async replaceOperatingHours(
    vendorId: string,
    hours: Array<{
      dayOfWeek: number;
      opensAt: string;
      closesAt: string;
      isClosed: boolean;
    }>,
  ) {
    await this.db
      .delete(vendorOperatingHours)
      .where(eq(vendorOperatingHours.vendorId, vendorId));
    await this.insertOperatingHours(vendorId, hours);
  }

  async updatePaymentProfile(
    vendorId: string,
    input: Partial<{
      paymentFlow: "RAZORPAY" | "DIRECT_UPI" | "COD";
      upiId: string | null;
      upiQrUrl: string | null;
    }>,
  ) {
    const rows = await this.db
      .update(vendorPaymentProfiles)
      .set({
        ...input,
        updatedAt: new Date(),
      })
      .where(eq(vendorPaymentProfiles.vendorId, vendorId))
      .returning();
    return rows[0] ?? null;
  }

  async upsertPaymentProfile(input: {
    vendorId: string;
    paymentFlow: "RAZORPAY" | "DIRECT_UPI" | "COD";
    upiId?: string | null;
    upiQrUrl?: string | null;
  }) {
    const set: {
      paymentFlow: "RAZORPAY" | "DIRECT_UPI" | "COD";
      upiId: string | null;
      updatedAt: Date;
      upiQrUrl?: string | null;
    } = {
      paymentFlow: input.paymentFlow,
      upiId: input.upiId ?? null,
      updatedAt: new Date(),
    };
    if (input.upiQrUrl !== undefined) {
      set.upiQrUrl = input.upiQrUrl;
    }

    const rows = await this.db
      .insert(vendorPaymentProfiles)
      .values({
        vendorId: input.vendorId,
        paymentFlow: input.paymentFlow,
        upiId: input.upiId ?? null,
        upiQrUrl: input.upiQrUrl ?? null,
      })
      .onConflictDoUpdate({
        target: vendorPaymentProfiles.vendorId,
        set,
      })
      .returning();
    return rows[0];
  }

  async getDashboardStats(vendorId: string) {
    const startOfDay = new Date();
    startOfDay.setHours(0, 0, 0, 0);

    const [todayRow] = await this.db
      .select({
        ordersCount: sql<number>`count(*)::int`,
        todaySales: sql<string>`coalesce(sum(${orders.totalAmount}), 0)`,
      })
      .from(orders)
      .where(
        and(eq(orders.vendorId, vendorId), gte(orders.createdAt, startOfDay)),
      );

    const [pendingRow] = await this.db
      .select({
        pendingCount: sql<number>`count(*)::int`,
      })
      .from(orders)
      .where(
        and(
          eq(orders.vendorId, vendorId),
          eq(orders.orderStatus, "PENDING_VENDOR_ACCEPTANCE"),
        ),
      );

    return {
      todaySales: todayRow?.todaySales ?? "0",
      ordersCount: todayRow?.ordersCount ?? 0,
      pendingCount: pendingRow?.pendingCount ?? 0,
    };
  }

  async insertOperatingHours(
    vendorId: string,
    hours: Array<{
      dayOfWeek: number;
      opensAt: string;
      closesAt: string;
      isClosed: boolean;
    }>,
  ) {
    if (hours.length === 0) return;
    await this.db.insert(vendorOperatingHours).values(
      hours.map((hour) => ({
        vendorId,
        dayOfWeek: hour.dayOfWeek,
        opensAt: hour.opensAt,
        closesAt: hour.closesAt,
        isClosed: hour.isClosed,
      })),
    );
  }

  async createPaymentProfile(input: {
    vendorId: string;
    paymentFlow: "RAZORPAY" | "DIRECT_UPI" | "COD";
    upiId: string;
    upiQrUrl?: string | null;
  }) {
    const rows = await this.db
      .insert(vendorPaymentProfiles)
      .values({
        vendorId: input.vendorId,
        paymentFlow: input.paymentFlow,
        upiId: input.upiId,
        upiQrUrl: input.upiQrUrl ?? null,
      })
      .returning();
    return rows[0];
  }

  async findVerifiedById(vendorId: string) {
    const rows = await this.db
      .select()
      .from(vendors)
      .where(
        and(
          eq(vendors.id, vendorId),
          eq(vendors.verificationStatus, "VERIFIED"),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findByNazdikwalaId(nazdikwalaId: string) {
    const rows = await this.db
      .select()
      .from(vendors)
      .where(eq(vendors.uniqueNazdikwalaId, nazdikwalaId))
      .limit(1);
    return rows[0] ?? null;
  }

  async findVerifiedByNazdikwalaId(nazdikwalaId: string) {
    const rows = await this.db
      .select()
      .from(vendors)
      .where(
        and(
          eq(vendors.uniqueNazdikwalaId, nazdikwalaId),
          eq(vendors.verificationStatus, "VERIFIED"),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async listAll() {
    return this.db.select().from(vendors);
  }

  async discoverCandidates(input: DiscoverCandidatesInput) {
    const conditions = [
      eq(vendors.verificationStatus, "VERIFIED"),
      gte(vendors.latitude, String(input.minLat)),
      lte(vendors.latitude, String(input.maxLat)),
      gte(vendors.longitude, String(input.minLng)),
      lte(vendors.longitude, String(input.maxLng)),
    ];

    if (input.categoryId) {
      conditions.push(eq(vendors.categoryId, input.categoryId));
    }

    if (input.vendorKind) {
      conditions.push(eq(vendors.vendorKind, input.vendorKind));
    }

    if (input.lateNight) {
      conditions.push(lateNightSql());
    }

    if (input.minRating != null) {
      conditions.push(
        gte(vendors.ratingAverage, String(input.minRating.toFixed(2))),
      );
    }

    if (input.query) {
      const pattern = `%${input.query}%`;
      conditions.push(
        or(
          ilike(vendors.name, pattern),
          ilike(vendors.locality, pattern),
          ilike(vendors.city, pattern),
        )!,
      );
    }

    if (input.excludeTestVendors) {
      conditions.push(sql`${vendors.name} !~ ${TEST_VENDOR_NAME_SQL_REGEX}`);
    }

    const query = this.db
      .select()
      .from(vendors)
      .where(and(...conditions));

    if (input.lat != null && input.lng != null) {
      const ordered = query.orderBy(vendorDistanceSql(input.lat, input.lng));
      return input.limit != null ? ordered.limit(input.limit) : ordered;
    }

    return input.limit != null ? query.limit(input.limit) : query;
  }

  /** Name matches for typed search, ignoring geo bbox so a shop remains findable. */
  async listVerifiedVendorsByName(query: string, limit = 100) {
    const pattern = `%${query.trim()}%`;
    if (!query.trim()) {
      return [];
    }
    return this.db
      .select()
      .from(vendors)
      .where(
        and(
          eq(vendors.verificationStatus, "VERIFIED"),
          ilike(vendors.name, pattern),
          sql`${vendors.name} !~ ${TEST_VENDOR_NAME_SQL_REGEX}`,
        ),
      )
      .limit(limit);
  }

  /** Owner-registered shops for local emulator discovery (skip geo bbox). */
  async listVerifiedOwnedVendors(limit = 20) {
    const conditions = [
      eq(vendors.verificationStatus, "VERIFIED"),
      isNotNull(vendors.ownerUserId),
    ];
    return this.db
      .select()
      .from(vendors)
      .where(and(...conditions))
      .orderBy(desc(vendors.createdAt))
      .limit(limit);
  }

  async listOperatingHours(vendorIds: string[]) {
    if (vendorIds.length === 0) {
      return [];
    }

    return this.db
      .select()
      .from(vendorOperatingHours)
      .where(inArray(vendorOperatingHours.vendorId, vendorIds));
  }

  async getOperatingHours(vendorId: string) {
    return this.db
      .select()
      .from(vendorOperatingHours)
      .where(eq(vendorOperatingHours.vendorId, vendorId));
  }

  async getPaymentProfile(vendorId: string) {
    const rows = await this.db
      .select()
      .from(vendorPaymentProfiles)
      .where(eq(vendorPaymentProfiles.vendorId, vendorId))
      .limit(1);
    return rows[0] ?? null;
  }

  async listProducts(vendorId: string) {
    return this.db
      .select()
      .from(products)
      .where(and(eq(products.vendorId, vendorId), eq(products.isActive, true)));
  }

  async listActiveSponsoredVendorIds(vendorIds: string[]): Promise<Set<string>> {
    if (vendorIds.length === 0) return new Set();
    const now = new Date();
    const rows = await this.db
      .select({ vendorId: adCampaigns.vendorId })
      .from(adCampaigns)
      .innerJoin(ads, eq(ads.campaignId, adCampaigns.id))
      .where(
        and(
          inArray(adCampaigns.vendorId, vendorIds),
          eq(ads.adType, "SPONSORED_VENDOR"),
          eq(adCampaigns.status, "ACTIVE"),
          lte(adCampaigns.startsAt, now),
          or(isNull(adCampaigns.endsAt), gt(adCampaigns.endsAt, now)),
        ),
      );
    return new Set(rows.map((row) => row.vendorId));
  }

  async listFavoriteVendorIds(userId: string) {
    const rows = await this.db
      .select({ vendorId: favorites.vendorId })
      .from(favorites)
      .where(eq(favorites.userId, userId));
    return new Set(rows.map((row) => row.vendorId));
  }

  async listFavorites(userId: string) {
    return this.db
      .select({ favorite: favorites, vendor: vendors })
      .from(favorites)
      .innerJoin(vendors, eq(favorites.vendorId, vendors.id))
      .where(
        and(
          eq(favorites.userId, userId),
          eq(vendors.verificationStatus, "VERIFIED"),
        ),
      );
  }

  async addFavorite(userId: string, vendorId: string) {
    const rows = await this.db
      .insert(favorites)
      .values({ userId, vendorId })
      .onConflictDoNothing()
      .returning();
    return rows[0];
  }

  async removeFavorite(userId: string, vendorId: string) {
    await this.db
      .delete(favorites)
      .where(
        and(eq(favorites.userId, userId), eq(favorites.vendorId, vendorId)),
      );
  }

  async searchProducts(
    query: string,
    limit = 20,
    options?: VendorTextSearchOptions,
  ) {
    const pattern = `%${query.trim()}%`;
    if (!query.trim()) {
      return [];
    }

    const filters = [
      eq(products.isActive, true),
      eq(products.isAvailable, true),
      eq(vendors.verificationStatus, "VERIFIED"),
      sql`${vendors.name} !~ ${TEST_VENDOR_NAME_SQL_REGEX}`,
      ilike(products.name, pattern),
      ...vendorFilterConditions(options),
    ];

    const rows = this.db
      .select({ product: products, vendor: vendors })
      .from(products)
      .innerJoin(vendors, eq(products.vendorId, vendors.id))
      .where(and(...filters));

    if (options?.lat != null && options?.lng != null) {
      return rows
        .orderBy(vendorDistanceSql(options.lat, options.lng))
        .limit(limit);
    }

    return rows.limit(limit);
  }

  async listProductTitlesByVendorIds(vendorIds: string[], limit = 16) {
    if (vendorIds.length === 0) {
      return [];
    }

    return this.db
      .select({
        name: products.name,
        vendorName: vendors.name,
        categoryId: vendors.categoryId,
      })
      .from(products)
      .innerJoin(vendors, eq(products.vendorId, vendors.id))
      .where(
        and(
          inArray(products.vendorId, vendorIds),
          eq(products.isActive, true),
          eq(products.isAvailable, true),
        ),
      )
      .limit(limit);
  }

  async searchVendors(
    query: string,
    limit = 20,
    options?: VendorTextSearchOptions,
  ) {
    const pattern = `%${query.trim()}%`;
    if (!query.trim()) {
      return [];
    }

    const filters = [
      eq(vendors.verificationStatus, "VERIFIED"),
      sql`${vendors.name} !~ ${TEST_VENDOR_NAME_SQL_REGEX}`,
      or(
        ilike(vendors.name, pattern),
        ilike(vendors.locality, pattern),
        ilike(vendors.city, pattern),
        ilike(vendors.uniqueNazdikwalaId, pattern),
        // A provider is also found by a job it offers, or by its trade.
        sql`exists (select 1 from ${services} where ${services.vendorId} = ${vendors.id} and ${services.isActive} and ${services.isAvailable} and ${services.name} ilike ${pattern})`,
        sql`exists (select 1 from ${categories} where ${categories.id} = ${vendors.categoryId} and ${categories.vendorKind} = 'SERVICE_PROVIDER' and ${categories.name} ilike ${pattern})`,
      )!,
      ...vendorFilterConditions(options),
    ];

    const rows = this.db.select().from(vendors).where(and(...filters));

    if (options?.lat != null && options?.lng != null) {
      return rows
        .orderBy(vendorDistanceSql(options.lat, options.lng))
        .limit(limit);
    }

    return rows.limit(limit);
  }

  async listCategories(vendorKind?: "SHOP" | "SERVICE_PROVIDER") {
    const conditions = [eq(categories.isActive, true)];
    if (vendorKind) {
      conditions.push(eq(categories.vendorKind, vendorKind));
    }

    return this.db
      .select()
      .from(categories)
      .where(and(...conditions))
      .orderBy(categories.name);
  }

  async findCategoryBySlug(slug: string) {
    const rows = await this.db
      .select()
      .from(categories)
      .where(and(eq(categories.slug, slug), eq(categories.isActive, true)))
      .limit(1);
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

  async listByVerificationStatus(
    status: "PENDING" | "VERIFIED" | "REJECTED" | "SUSPENDED",
  ) {
    return this.db
      .select()
      .from(vendors)
      .where(eq(vendors.verificationStatus, status))
      .orderBy(vendors.createdAt);
  }

  async listDeliveryContacts(vendorId: string) {
    return this.db
      .select()
      .from(vendorDeliveryContacts)
      .where(eq(vendorDeliveryContacts.vendorId, vendorId))
      .orderBy(desc(vendorDeliveryContacts.updatedAt));
  }

  async upsertDeliveryContact(
    vendorId: string,
    name: string,
    phone: string,
  ) {
    const normalizedPhone = phone.replace(/\D/g, "").slice(-10);
    const rows = await this.db
      .insert(vendorDeliveryContacts)
      .values({
        vendorId,
        name: name.trim(),
        phone: normalizedPhone,
      })
      .onConflictDoUpdate({
        target: [
          vendorDeliveryContacts.vendorId,
          vendorDeliveryContacts.phone,
        ],
        set: {
          name: name.trim(),
          updatedAt: new Date(),
        },
      })
      .returning();
    return rows[0]!;
  }

  async deleteDeliveryContact(vendorId: string, contactId: string) {
    const rows = await this.db
      .delete(vendorDeliveryContacts)
      .where(
        and(
          eq(vendorDeliveryContacts.id, contactId),
          eq(vendorDeliveryContacts.vendorId, vendorId),
        ),
      )
      .returning({ id: vendorDeliveryContacts.id });
    return rows[0] ?? null;
  }

  async updateDeliveryContact(
    vendorId: string,
    contactId: string,
    name: string,
    phone: string,
  ) {
    const normalizedPhone = phone.replace(/\D/g, "").slice(-10);
    const rows = await this.db
      .update(vendorDeliveryContacts)
      .set({
        name: name.trim(),
        phone: normalizedPhone,
        updatedAt: new Date(),
      })
      .where(
        and(
          eq(vendorDeliveryContacts.id, contactId),
          eq(vendorDeliveryContacts.vendorId, vendorId),
        ),
      )
      .returning();
    return rows[0] ?? null;
  }

  async updateVerificationStatus(
    vendorId: string,
    status: "VERIFIED" | "REJECTED" | "SUSPENDED",
    _notes?: string,
  ) {
    const rows = await this.db
      .update(vendors)
      .set({
        verificationStatus: status,
        updatedAt: new Date(),
      })
      .where(eq(vendors.id, vendorId))
      .returning();
    return rows[0] ?? null;
  }

  async detachOwner(vendorId: string) {
    const rows = await this.db
      .update(vendors)
      .set({
        ownerUserId: null,
        operationalStatus: "CLOSED",
        updatedAt: new Date(),
      })
      .where(eq(vendors.id, vendorId))
      .returning();
    return rows[0] ?? null;
  }

  async deleteById(vendorId: string) {
    const rows = await this.db
      .delete(vendors)
      .where(eq(vendors.id, vendorId))
      .returning();
    return rows[0] ?? null;
  }
}

export function boundingBox(
  lat: number,
  lng: number,
  radiusMeters: number,
): { minLat: number; maxLat: number; minLng: number; maxLng: number } {
  const latDelta = radiusMeters / 111_320;
  const lngDelta =
    radiusMeters / (111_320 * Math.max(Math.cos((lat * Math.PI) / 180), 0.01));

  return {
    minLat: lat - latDelta,
    maxLat: lat + latDelta,
    minLng: lng - lngDelta,
    maxLng: lng + lngDelta,
  };
}
