import { and, asc, count, eq, gt, inArray } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { favorites, stories, vendors } from "../db/schema/index.js";

export class StoryRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async create(input: typeof stories.$inferInsert) {
    const rows = await this.db.insert(stories).values(input).returning();
    return rows[0]!;
  }

  async countActive(vendorId: string) {
    const rows = await this.db
      .select({ total: count() })
      .from(stories)
      .where(
        and(eq(stories.vendorId, vendorId), gt(stories.expiresAt, new Date())),
      );
    return rows[0]?.total ?? 0;
  }

  async listActiveForVendor(vendorId: string) {
    return this.db
      .select()
      .from(stories)
      .where(
        and(eq(stories.vendorId, vendorId), gt(stories.expiresAt, new Date())),
      )
      .orderBy(asc(stories.createdAt));
  }

  /** Live stories of verified shops; only the user's favourites if given. */
  async listActive(favoritesOfUserId?: string) {
    const live = and(
      gt(stories.expiresAt, new Date()),
      eq(vendors.verificationStatus, "VERIFIED"),
    );
    const query = this.db
      .select({ story: stories, vendor: vendors })
      .from(stories)
      .innerJoin(vendors, eq(vendors.id, stories.vendorId));
    const filtered = favoritesOfUserId
      ? query
          .innerJoin(
            favorites,
            and(
              eq(favorites.vendorId, stories.vendorId),
              eq(favorites.userId, favoritesOfUserId),
            ),
          )
          .where(live)
      : query.where(live);
    return filtered.orderBy(asc(stories.createdAt));
  }

  async findByIds(ids: string[]) {
    if (ids.length === 0) return [];
    return this.db.select().from(stories).where(inArray(stories.id, ids));
  }

  /** Admin take-down: any shop's story. */
  async remove(storyId: string) {
    const rows = await this.db
      .delete(stories)
      .where(eq(stories.id, storyId))
      .returning({ id: stories.id });
    return rows.length > 0;
  }

  async delete(vendorId: string, storyId: string) {
    const rows = await this.db
      .delete(stories)
      .where(and(eq(stories.id, storyId), eq(stories.vendorId, vendorId)))
      .returning({ id: stories.id });
    return rows.length > 0;
  }
}
