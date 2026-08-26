import { and, desc, eq, gte, isNull, lte, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  adCampaigns,
  adEvents,
  localEvents,
  masterProducts,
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
          gte(localEvents.startsAt, now),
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
}

export class AdRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async listActiveCampaigns(vendorId?: string) {
    const now = new Date();
    const conditions = [
      eq(adCampaigns.status, "ACTIVE"),
      lte(adCampaigns.startsAt, now),
    ];
    if (vendorId) {
      conditions.push(eq(adCampaigns.vendorId, vendorId));
    }
    return this.db
      .select()
      .from(adCampaigns)
      .where(and(...conditions))
      .orderBy(desc(adCampaigns.createdAt));
  }

  async createCampaign(input: typeof adCampaigns.$inferInsert) {
    const rows = await this.db.insert(adCampaigns).values(input).returning();
    return rows[0];
  }

  async recordEvent(input: typeof adEvents.$inferInsert) {
    const rows = await this.db.insert(adEvents).values(input).returning();
    return rows[0];
  }

  async countEvents(
    campaignId: string,
    eventType: (typeof adEvents.$inferSelect)["eventType"],
  ) {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(adEvents)
      .where(
        and(
          eq(adEvents.campaignId, campaignId),
          eq(adEvents.eventType, eventType),
        ),
      );
    return rows[0]?.count ?? 0;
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
