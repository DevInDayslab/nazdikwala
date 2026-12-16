import { and, asc, desc, eq, gt, ilike, inArray, ne, or, sql, type SQL } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  classifiedListings as listings,
  reports,
  userBlocks,
  users,
} from "../db/schema/index.js";

export type ListingRow = typeof listings.$inferSelect;

export type ListingFeedFilter = {
  viewerId?: string;
  category?: string;
  conditions?: string[];
  q?: string;
  minPrice?: number;
  maxPrice?: number;
  lat?: number;
  lng?: number;
  radiusKm?: number;
  sort: "nearby" | "recent" | "price_asc" | "price_desc";
  limit: number;
  offset: number;
};

/** True when [userId] and the row's seller have blocked each other. */
const blockedEitherWay = (userId: string) => sql`EXISTS (
  SELECT 1 FROM ${userBlocks} b
  WHERE (b.blocker_id = ${userId} AND b.blocked_id = ${listings.sellerId})
     OR (b.blocked_id = ${userId} AND b.blocker_id = ${listings.sellerId})
)`;

export class ListingRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async create(input: typeof listings.$inferInsert) {
    const rows = await this.db.insert(listings).values(input).returning();
    return rows[0]!;
  }

  async update(id: string, patch: Partial<typeof listings.$inferInsert>) {
    const rows = await this.db
      .update(listings)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(listings.id, id))
      .returning();
    return rows[0]!;
  }

  async findById(id: string) {
    const rows = await this.db.select().from(listings).where(eq(listings.id, id)).limit(1);
    return rows[0] ?? null;
  }

  async findByShortCode(code: string) {
    const rows = await this.db
      .select()
      .from(listings)
      .where(eq(listings.shortCode, code.toUpperCase()))
      .limit(1);
    return rows[0] ?? null;
  }

  async findManyByIds(ids: string[]) {
    if (ids.length === 0) return [];
    return this.db.select().from(listings).where(inArray(listings.id, ids));
  }

  async listBySeller(sellerId: string) {
    return this.db
      .select()
      .from(listings)
      .where(and(eq(listings.sellerId, sellerId), ne(listings.status, "removed")))
      .orderBy(desc(listings.createdAt));
  }

  /** Active listings, including ones held for review, count against the cap. */
  async countLive(sellerId: string) {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(listings)
      .where(
        and(
          eq(listings.sellerId, sellerId),
          inArray(listings.status, ["active", "under_review"]),
          gt(listings.expiresAt, new Date()),
        ),
      );
    return rows[0]?.count ?? 0;
  }

  async countSold(sellerId: string) {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(listings)
      .where(and(eq(listings.sellerId, sellerId), eq(listings.status, "sold")));
    return rows[0]?.count ?? 0;
  }

  async lastCreatedAt(sellerId: string) {
    const rows = await this.db
      .select({ createdAt: listings.createdAt })
      .from(listings)
      .where(eq(listings.sellerId, sellerId))
      .orderBy(desc(listings.createdAt))
      .limit(1);
    return rows[0]?.createdAt ?? null;
  }

  async feed(filter: ListingFeedFilter) {
    const hasPoint = filter.lat != null && filter.lng != null;
    const distanceKm = hasPoint
      ? sql<number>`6371 * 2 * asin(sqrt(
          power(sin(radians(${listings.latitude} - ${filter.lat}) / 2), 2) +
          cos(radians(${filter.lat})) * cos(radians(${listings.latitude})) *
          power(sin(radians(${listings.longitude} - ${filter.lng}) / 2), 2)
        ))`
      : sql<number | null>`NULL`;

    const where: (SQL | undefined)[] = [
      eq(listings.status, "active"),
      gt(listings.expiresAt, new Date()),
      eq(users.isActive, true),
    ];
    if (filter.viewerId) where.push(sql`NOT ${blockedEitherWay(filter.viewerId)}`);
    if (filter.category) where.push(eq(listings.category, filter.category));
    if (filter.conditions?.length) {
      where.push(inArray(listings.condition, filter.conditions));
    }
    if (filter.q) {
      const like = `%${filter.q.replace(/[\\%_]/g, "\\$&")}%`;
      where.push(or(ilike(listings.title, like), ilike(listings.description, like)));
    }
    if (filter.minPrice != null) where.push(sql`${listings.price} >= ${filter.minPrice}`);
    if (filter.maxPrice != null) where.push(sql`${listings.price} <= ${filter.maxPrice}`);
    if (hasPoint && filter.radiusKm != null) {
      where.push(sql`${distanceKm} <= ${filter.radiusKm}`);
    }

    const newest = desc(listings.createdAt);
    const order =
      filter.sort === "price_asc"
        ? [asc(listings.price), newest]
        : filter.sort === "price_desc"
          ? [desc(listings.price), newest]
          : filter.sort === "nearby" && hasPoint
            ? // Whole kilometres, so a fresh ad beats a slightly closer old one.
              [sql`floor(${distanceKm})`, newest]
            : [newest];

    return this.db
      .select({ listing: listings, distanceKm })
      .from(listings)
      .innerJoin(users, eq(users.id, listings.sellerId))
      .where(and(...where))
      .orderBy(...order)
      .limit(filter.limit)
      .offset(filter.offset);
  }

  async isBlockedEitherWay(a: string, b: string) {
    const rows = await this.db
      .select({ blockerId: userBlocks.blockerId })
      .from(userBlocks)
      .where(
        or(
          and(eq(userBlocks.blockerId, a), eq(userBlocks.blockedId, b)),
          and(eq(userBlocks.blockerId, b), eq(userBlocks.blockedId, a)),
        ),
      )
      .limit(1);
    return rows.length > 0;
  }

  /** Returns false when the block already existed. */
  async block(blockerId: string, blockedId: string) {
    const rows = await this.db
      .insert(userBlocks)
      .values({ blockerId, blockedId })
      .onConflictDoNothing()
      .returning();
    return rows.length > 0;
  }

  async unblock(blockerId: string, blockedId: string) {
    await this.db
      .delete(userBlocks)
      .where(and(eq(userBlocks.blockerId, blockerId), eq(userBlocks.blockedId, blockedId)));
  }

  async listBlocked(blockerId: string) {
    return this.db
      .select({
        userId: users.id,
        name: users.name,
        imageUrl: users.profileImageUrl,
        blockedAt: userBlocks.createdAt,
      })
      .from(userBlocks)
      .innerJoin(users, eq(users.id, userBlocks.blockedId))
      .where(eq(userBlocks.blockerId, blockerId))
      .orderBy(desc(userBlocks.createdAt));
  }

  async addReport(input: typeof reports.$inferInsert) {
    await this.db.insert(reports).values(input).onConflictDoNothing();
  }

  /** One row per reporter is enforced by the unique index. */
  async countOpenReports(listingId: string) {
    const rows = await this.db
      .select({ count: sql<number>`count(*)::int` })
      .from(reports)
      .where(and(eq(reports.listingId, listingId), ne(reports.status, "DISMISSED")));
    return rows[0]?.count ?? 0;
  }

  async dismissReports(listingId: string) {
    await this.db
      .update(reports)
      .set({ status: "DISMISSED", resolvedAt: new Date() })
      .where(eq(reports.listingId, listingId));
  }

  async listUnderReview() {
    return this.db
      .select()
      .from(listings)
      .where(eq(listings.status, "under_review"))
      .orderBy(desc(listings.updatedAt))
      .limit(100);
  }

  async acceptTerms(userId: string) {
    await this.db
      .update(users)
      .set({ marketplaceTermsAcceptedAt: new Date() })
      .where(eq(users.id, userId));
  }
}
