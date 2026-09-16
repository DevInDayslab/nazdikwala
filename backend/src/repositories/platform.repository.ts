import { and, desc, eq, gte, inArray, isNull, lte, or, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  adCampaigns,
  ads,
  adEvents,
  localEvents,
  eventTickets,
  masterProducts,
  masterProductRequests,
  notificationDeliveries,
  reports,
  serviceBookings,
  userDevices,
  vendorIntegrations,
  whatsappEvents,
} from "../db/schema/index.js";

export class DeviceRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async upsertDevice(input: {
    userId: string;
    fcmToken: string;
    platform: string;
    appVersion?: string;
  }) {
    const now = new Date();
    const rows = await this.db
      .insert(userDevices)
      .values({
        userId: input.userId,
        fcmToken: input.fcmToken,
        platform: input.platform,
        appVersion: input.appVersion,
        isActive: true,
        lastSeenAt: now,
        updatedAt: now,
      })
      .onConflictDoUpdate({
        target: [userDevices.userId, userDevices.fcmToken],
        set: {
          platform: input.platform,
          appVersion: input.appVersion,
          isActive: true,
          lastSeenAt: now,
          updatedAt: now,
        },
      })
      .returning();
    return rows[0];
  }

  async listActiveTokensForUser(userId: string) {
    const rows = await this.db
      .select({ fcmToken: userDevices.fcmToken })
      .from(userDevices)
      .where(
        and(eq(userDevices.userId, userId), eq(userDevices.isActive, true)),
      );
    return rows.map((row) => row.fcmToken);
  }

  async deactivateToken(userId: string, fcmToken: string) {
    await this.db
      .update(userDevices)
      .set({ isActive: false, updatedAt: new Date() })
      .where(
        and(eq(userDevices.userId, userId), eq(userDevices.fcmToken, fcmToken)),
      );
  }
}

export class ReportRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async create(input: {
    reporterUserId: string;
    vendorId?: string;
    productId?: string;
    orderId?: string;
    reason: (typeof reports.$inferInsert)["reason"];
    details?: string;
  }) {
    const rows = await this.db.insert(reports).values(input).returning();
    return rows[0];
  }

  async listByStatus(status?: (typeof reports.$inferSelect)["status"]) {
    const query = this.db.select().from(reports).orderBy(desc(reports.createdAt));
    if (status) {
      return query.where(eq(reports.status, status)).limit(100);
    }
    return query.limit(100);
  }

  async updateStatus(
    reportId: string,
    status: (typeof reports.$inferSelect)["status"],
    adminNotes?: string,
  ) {
    const rows = await this.db
      .update(reports)
      .set({
        status,
        adminNotes,
        resolvedAt: ["RESOLVED", "DISMISSED"].includes(status)
          ? new Date()
          : null,
        updatedAt: new Date(),
      })
      .where(eq(reports.id, reportId))
      .returning();
    return rows[0] ?? null;
  }
}

export class WhatsAppEventRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findByExternalId(externalId: string) {
    const rows = await this.db
      .select()
      .from(whatsappEvents)
      .where(eq(whatsappEvents.externalId, externalId))
      .limit(1);
    return rows[0] ?? null;
  }

  async create(input: {
    externalId?: string;
    eventType: string;
    orderId?: string;
    vendorId?: string;
    payload?: Record<string, unknown>;
  }) {
    const rows = await this.db.insert(whatsappEvents).values(input).returning();
    return rows[0];
  }

  async markProcessed(id: string) {
    await this.db
      .update(whatsappEvents)
      .set({ processedAt: new Date() })
      .where(eq(whatsappEvents.id, id));
  }
}

export class ServiceBookingRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async create(input: {
    serviceId: string;
    vendorId: string;
    userId: string;
    bookingDate: string;
    bookingTime: string;
    notes?: string;
  }) {
    const rows = await this.db.insert(serviceBookings).values(input).returning();
    return rows[0];
  }

  async listForUser(userId: string) {
    return this.db
      .select()
      .from(serviceBookings)
      .where(eq(serviceBookings.userId, userId))
      .orderBy(desc(serviceBookings.createdAt));
  }

  async listForVendor(vendorId: string) {
    return this.db
      .select()
      .from(serviceBookings)
      .where(eq(serviceBookings.vendorId, vendorId))
      .orderBy(desc(serviceBookings.createdAt));
  }

  async findById(id: string) {
    const rows = await this.db
      .select()
      .from(serviceBookings)
      .where(eq(serviceBookings.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async updateStatus(
    id: string,
    status: (typeof serviceBookings.$inferSelect)["status"],
  ) {
    const rows = await this.db
      .update(serviceBookings)
      .set({ status, updatedAt: new Date() })
      .where(eq(serviceBookings.id, id))
      .returning();
    return rows[0] ?? null;
  }
}

export class LocalEventRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async listPublished(input?: {
    lat?: number;
    lng?: number;
    radiusMeters?: number;
    limit?: number;
  }) {
    const now = new Date();
    return this.db
      .select()
      .from(localEvents)
      .where(
        and(
          eq(localEvents.status, "PUBLISHED"),
          or(
            gte(localEvents.startsAt, now),
            and(
              lte(localEvents.startsAt, now),
              or(isNull(localEvents.endsAt), gte(localEvents.endsAt, now)),
            ),
          ),
        ),
      )
      .orderBy(localEvents.startsAt)
      .limit(input?.limit ?? 50);
  }

  async findById(id: string) {
    const rows = await this.db
      .select()
      .from(localEvents)
      .where(eq(localEvents.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async createTicket(input: typeof eventTickets.$inferInsert) {
    const rows = await this.db.insert(eventTickets).values(input).returning();
    return rows[0];
  }

  async createTickets(input: Array<typeof eventTickets.$inferInsert>) {
    return this.db.insert(eventTickets).values(input).returning();
  }

  async findTicketById(id: string) {
    const rows = await this.db
      .select()
      .from(eventTickets)
      .where(eq(eventTickets.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async findTicketsByProviderOrderId(providerOrderId: string) {
    return this.db
      .select()
      .from(eventTickets)
      .where(eq(eventTickets.providerOrderId, providerOrderId));
  }

  async findTicketByProviderOrderId(providerOrderId: string) {
    const rows = await this.findTicketsByProviderOrderId(providerOrderId);
    return rows[0] ?? null;
  }

  async confirmTicketsByProviderOrderId(
    providerOrderId: string,
    providerPaymentId?: string,
  ) {
    return this.db
      .update(eventTickets)
      .set({
        status: "CONFIRMED",
        providerPaymentId: providerPaymentId ?? null,
        updatedAt: new Date(),
      })
      .where(eq(eventTickets.providerOrderId, providerOrderId))
      .returning();
  }

  async setTicketStatus(
    id: string,
    status: "PENDING" | "CONFIRMED" | "CANCELLED" | "USED" | "REFUNDED",
  ) {
    const rows = await this.db
      .update(eventTickets)
      .set({ status, updatedAt: new Date() })
      .where(eq(eventTickets.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async confirmTicket(id: string, providerPaymentId?: string) {
    const rows = await this.db
      .update(eventTickets)
      .set({
        status: "CONFIRMED",
        providerPaymentId: providerPaymentId ?? null,
        updatedAt: new Date(),
      })
      .where(eq(eventTickets.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async listTicketsForUser(userId: string) {
    return this.db
      .select({
        ticket: eventTickets,
        event: localEvents,
      })
      .from(eventTickets)
      .innerJoin(localEvents, eq(eventTickets.eventId, localEvents.id))
      .where(eq(eventTickets.userId, userId))
      .orderBy(desc(eventTickets.createdAt));
  }
}

export class AdRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findCampaignById(id: string) {
    const rows = await this.db
      .select()
      .from(adCampaigns)
      .where(eq(adCampaigns.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async listCampaignsByVendor(vendorId: string, limit = 50, offset = 0) {
    return this.db
      .select()
      .from(adCampaigns)
      .where(eq(adCampaigns.vendorId, vendorId))
      .orderBy(desc(adCampaigns.createdAt))
      .limit(limit)
      .offset(offset);
  }

  async createCampaign(input: typeof adCampaigns.$inferInsert) {
    const rows = await this.db.insert(adCampaigns).values(input).returning();
    return rows[0];
  }

  async updateCampaign(
    id: string,
    input: Partial<typeof adCampaigns.$inferInsert>,
  ) {
    const rows = await this.db
      .update(adCampaigns)
      .set({ ...input, updatedAt: new Date() })
      .where(eq(adCampaigns.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async createAd(input: typeof ads.$inferInsert) {
    const rows = await this.db.insert(ads).values(input).returning();
    return rows[0];
  }

  async findAdById(id: string) {
    const rows = await this.db
      .select()
      .from(ads)
      .where(eq(ads.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async listAdsByCampaign(campaignId: string) {
    return this.db
      .select()
      .from(ads)
      .where(eq(ads.campaignId, campaignId));
  }

  async updateAd(id: string, input: Partial<typeof ads.$inferInsert>) {
    const rows = await this.db
      .update(ads)
      .set({ ...input, updatedAt: new Date() })
      .where(eq(ads.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async listEligibleAds(input?: {
    adType?: (typeof ads.$inferSelect)["adType"];
    vendorIds?: string[];
    productIds?: string[];
  }) {
    const now = new Date();
    const startOfDay = new Date(now);
    startOfDay.setHours(0, 0, 0, 0);

    const conditions = [
      eq(adCampaigns.status, "ACTIVE"),
      eq(ads.status, "ACTIVE"),
      lte(adCampaigns.startsAt, now),
      or(isNull(adCampaigns.endsAt), gte(adCampaigns.endsAt, now)),
      sql`${adCampaigns.spentMinor} < ${adCampaigns.budgetMinor}`,
    ];

    if (input?.adType) {
      conditions.push(eq(ads.adType, input.adType));
    }
    if (input?.vendorIds?.length) {
      conditions.push(inArray(ads.vendorId, input.vendorIds));
    }
    if (input?.productIds?.length) {
      conditions.push(inArray(ads.productId, input.productIds));
    }

    return this.db
      .select({
        ad: ads,
        campaign: adCampaigns,
      })
      .from(ads)
      .innerJoin(adCampaigns, eq(ads.campaignId, adCampaigns.id))
      .where(and(...conditions))
      .orderBy(desc(adCampaigns.bidAmountMinor));
  }

  async getDailySpendMinor(campaignId: string, since: Date) {
    const rows = await this.db
      .select({
        clicks: sql<number>`count(*)::int`,
        bid: adCampaigns.bidAmountMinor,
      })
      .from(adEvents)
      .innerJoin(ads, eq(adEvents.adId, ads.id))
      .innerJoin(adCampaigns, eq(ads.campaignId, adCampaigns.id))
      .where(
        and(
          eq(ads.campaignId, campaignId),
          eq(adEvents.eventType, "CLICK"),
          gte(adEvents.createdAt, since),
        ),
      )
      .groupBy(adCampaigns.bidAmountMinor);
    const row = rows[0];
    return (row?.clicks ?? 0) * (row?.bid ?? 0);
  }

  async recordEvent(input: typeof adEvents.$inferInsert) {
    const rows = await this.db.insert(adEvents).values(input).returning();
    return rows[0];
  }

  async hasRecentEvent(input: {
    adId: string;
    eventType: (typeof adEvents.$inferSelect)["eventType"];
    userId?: string;
    since: Date;
  }) {
    const conditions = [
      eq(adEvents.adId, input.adId),
      eq(adEvents.eventType, input.eventType),
      gte(adEvents.createdAt, input.since),
    ];
    if (input.userId) {
      conditions.push(eq(adEvents.userId, input.userId));
    }
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(adEvents)
      .where(and(...conditions));
    return (rows[0]?.count ?? 0) > 0;
  }

  async countEventsByAd(
    adId: string,
    eventType: (typeof adEvents.$inferSelect)["eventType"],
  ) {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(adEvents)
      .where(and(eq(adEvents.adId, adId), eq(adEvents.eventType, eventType)));
    return rows[0]?.count ?? 0;
  }

  async countEventsByCampaign(
    campaignId: string,
    eventType: (typeof adEvents.$inferSelect)["eventType"],
  ) {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(adEvents)
      .innerJoin(ads, eq(adEvents.adId, ads.id))
      .where(
        and(eq(ads.campaignId, campaignId), eq(adEvents.eventType, eventType)),
      );
    return rows[0]?.count ?? 0;
  }

  async incrementCampaignSpend(campaignId: string, amountMinor: number) {
    const rows = await this.db
      .update(adCampaigns)
      .set({
        spentMinor: sql`${adCampaigns.spentMinor} + ${amountMinor}`,
        updatedAt: new Date(),
      })
      .where(
        and(
          eq(adCampaigns.id, campaignId),
          sql`${adCampaigns.spentMinor} + ${amountMinor} <= ${adCampaigns.budgetMinor}`,
        ),
      )
      .returning();
    return rows[0] ?? null;
  }
}

export class MasterCatalogRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async search(query: string, limit = 20) {
    const pattern = `%${query.trim()}%`;
    return this.db
      .select()
      .from(masterProducts)
      .where(
        and(
          eq(masterProducts.isActive, true),
          sql`(${masterProducts.name} ILIKE ${pattern} OR ${masterProducts.brand} ILIKE ${pattern})`,
        ),
      )
      .limit(limit);
  }

  async findById(id: string) {
    const rows = await this.db
      .select()
      .from(masterProducts)
      .where(eq(masterProducts.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async create(input: typeof masterProducts.$inferInsert) {
    const rows = await this.db.insert(masterProducts).values(input).returning();
    return rows[0];
  }

  async createRequest(input: typeof masterProductRequests.$inferInsert) {
    const rows = await this.db
      .insert(masterProductRequests)
      .values(input)
      .returning();
    return rows[0];
  }

  async findRequestById(id: string) {
    const rows = await this.db
      .select()
      .from(masterProductRequests)
      .where(eq(masterProductRequests.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async listRequests(input: {
    status?: (typeof masterProductRequests.$inferSelect)["status"];
    limit?: number;
    offset?: number;
  }) {
    const limit = input.limit ?? 25;
    const offset = input.offset ?? 0;
    const where = input.status
      ? eq(masterProductRequests.status, input.status)
      : undefined;

    const [countRow] = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(masterProductRequests)
      .where(where);

    const rows = await this.db
      .select()
      .from(masterProductRequests)
      .where(where)
      .orderBy(desc(masterProductRequests.createdAt))
      .limit(limit)
      .offset(offset);

    return { rows, total: countRow?.count ?? 0 };
  }

  async updateRequest(
    id: string,
    patch: Partial<typeof masterProductRequests.$inferInsert>,
  ) {
    const rows = await this.db
      .update(masterProductRequests)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(masterProductRequests.id, id))
      .returning();
    return rows[0] ?? null;
  }
}

export class IntegrationRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findByVendorAndProvider(
    vendorId: string,
    provider: (typeof vendorIntegrations.$inferSelect)["provider"],
  ) {
    const rows = await this.db
      .select()
      .from(vendorIntegrations)
      .where(
        and(
          eq(vendorIntegrations.vendorId, vendorId),
          eq(vendorIntegrations.provider, provider),
        ),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async upsert(input: {
    vendorId: string;
    provider: (typeof vendorIntegrations.$inferInsert)["provider"];
    status: (typeof vendorIntegrations.$inferInsert)["status"];
    externalStoreId?: string;
    config?: Record<string, unknown>;
    lastError?: string | null;
  }) {
    const existing = await this.findByVendorAndProvider(
      input.vendorId,
      input.provider,
    );
    if (existing) {
      const rows = await this.db
        .update(vendorIntegrations)
        .set({
          status: input.status,
          externalStoreId: input.externalStoreId,
          config: input.config,
          lastError: input.lastError,
          updatedAt: new Date(),
        })
        .where(eq(vendorIntegrations.id, existing.id))
        .returning();
      return rows[0];
    }

    const rows = await this.db
      .insert(vendorIntegrations)
      .values(input)
      .returning();
    return rows[0];
  }
}

export class NotificationDeliveryRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async create(input: {
    notificationId?: string;
    userId: string;
    channel: string;
    status: string;
    externalId?: string;
    errorMessage?: string;
  }) {
    const rows = await this.db
      .insert(notificationDeliveries)
      .values(input)
      .returning();
    return rows[0];
  }
}
