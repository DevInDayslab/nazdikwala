import { and, desc, eq, inArray, ne, or, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  deliveries,
  deliveryPartners,
  deliveryStatusHistory,
} from "../db/schema/index.js";

const ACTIVE_DELIVERY_STATUSES = [
  "ASSIGNED",
  "ACCEPTED",
  "PICKED_UP",
  "OUT_FOR_DELIVERY",
] as const;

export class DeliveryRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async findPartnerByUserId(userId: string) {
    const rows = await this.db
      .select()
      .from(deliveryPartners)
      .where(eq(deliveryPartners.userId, userId))
      .limit(1);
    return rows[0] ?? null;
  }

  async findPartnerById(id: string) {
    const rows = await this.db
      .select()
      .from(deliveryPartners)
      .where(eq(deliveryPartners.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async createPartner(input: {
    userId: string;
    phone: string;
    name?: string | null;
    verificationStatus?: (typeof deliveryPartners.$inferSelect)["verificationStatus"];
    availabilityStatus?: (typeof deliveryPartners.$inferSelect)["availabilityStatus"];
    vehicleType?: string | null;
  }) {
    const rows = await this.db
      .insert(deliveryPartners)
      .values({
        userId: input.userId,
        phone: input.phone,
        name: input.name ?? null,
        verificationStatus: input.verificationStatus ?? "PENDING",
        availabilityStatus: input.availabilityStatus ?? "OFFLINE",
        vehicleType: input.vehicleType ?? null,
      })
      .returning();
    return rows[0]!;
  }

  async updatePartner(
    id: string,
    input: Partial<{
      name: string | null;
      vehicleType: string | null;
      availabilityStatus: (typeof deliveryPartners.$inferSelect)["availabilityStatus"];
      verificationStatus: (typeof deliveryPartners.$inferSelect)["verificationStatus"];
    }>,
  ) {
    const rows = await this.db
      .update(deliveryPartners)
      .set({ ...input, updatedAt: new Date() })
      .where(eq(deliveryPartners.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async listOnlineVerifiedPartners() {
    return this.db
      .select()
      .from(deliveryPartners)
      .where(
        and(
          eq(deliveryPartners.availabilityStatus, "ONLINE"),
          eq(deliveryPartners.verificationStatus, "VERIFIED"),
        ),
      )
      .orderBy(deliveryPartners.updatedAt);
  }

  async listAssignablePartners(excludePartnerIds: string[] = []) {
    const busy = await this.db
      .select({ partnerId: deliveries.deliveryPartnerId })
      .from(deliveries)
      .where(
        and(
          inArray(deliveries.status, [...ACTIVE_DELIVERY_STATUSES]),
          sql`${deliveries.deliveryPartnerId} is not null`,
        ),
      );
    const busyIds = busy
      .map((row) => row.partnerId)
      .filter((id): id is string => Boolean(id));
    const blocked = [...new Set([...busyIds, ...excludePartnerIds])];

    const partners = await this.listOnlineVerifiedPartners();
    if (blocked.length === 0) {
      return partners;
    }
    return partners.filter((partner) => !blocked.includes(partner.id));
  }

  async createDelivery(input: typeof deliveries.$inferInsert) {
    const rows = await this.db.insert(deliveries).values(input).returning();
    return rows[0]!;
  }

  async findDeliveryById(id: string) {
    const rows = await this.db
      .select()
      .from(deliveries)
      .where(eq(deliveries.id, id))
      .limit(1);
    return rows[0] ?? null;
  }

  async findCurrentDeliveryForOrder(orderId: string) {
    const rows = await this.db
      .select()
      .from(deliveries)
      .where(
        and(
          eq(deliveries.orderId, orderId),
          ne(deliveries.status, "REJECTED"),
          ne(deliveries.status, "FAILED"),
          ne(deliveries.status, "CANCELLED"),
        ),
      )
      .orderBy(desc(deliveries.createdAt))
      .limit(1);
    return rows[0] ?? null;
  }

  async listDeliveriesForOrder(orderId: string) {
    return this.db
      .select()
      .from(deliveries)
      .where(eq(deliveries.orderId, orderId))
      .orderBy(desc(deliveries.createdAt));
  }

  async listAssignmentsForPartner(partnerId: string) {
    return this.db
      .select()
      .from(deliveries)
      .where(eq(deliveries.deliveryPartnerId, partnerId))
      .orderBy(desc(deliveries.createdAt));
  }

  async updateDelivery(
    id: string,
    input: Partial<typeof deliveries.$inferInsert>,
  ) {
    const rows = await this.db
      .update(deliveries)
      .set({ ...input, updatedAt: new Date() })
      .where(eq(deliveries.id, id))
      .returning();
    return rows[0] ?? null;
  }

  async appendStatusHistory(input: {
    deliveryId: string;
    fromStatus?: (typeof deliveries.$inferSelect)["status"] | null;
    toStatus: (typeof deliveries.$inferSelect)["status"];
    changedByUserId?: string | null;
    metadata?: Record<string, unknown> | null;
  }) {
    const rows = await this.db
      .insert(deliveryStatusHistory)
      .values({
        deliveryId: input.deliveryId,
        fromStatus: input.fromStatus ?? null,
        toStatus: input.toStatus,
        changedByUserId: input.changedByUserId ?? null,
        metadata: input.metadata ?? null,
      })
      .returning();
    return rows[0]!;
  }

  async listRejectedPartnerIdsForOrder(orderId: string) {
    const rows = await this.db
      .select({ partnerId: deliveries.deliveryPartnerId })
      .from(deliveries)
      .where(
        and(
          eq(deliveries.orderId, orderId),
          or(eq(deliveries.status, "REJECTED"), eq(deliveries.status, "FAILED")),
        ),
      );
    return rows
      .map((row) => row.partnerId)
      .filter((id): id is string => Boolean(id));
  }
}
