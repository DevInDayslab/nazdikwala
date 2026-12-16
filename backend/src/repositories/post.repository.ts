import { and, between, desc, eq, gt, lt, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  categories,
  favorites,
  postLikes,
  posts,
  vendors,
} from "../db/schema/index.js";

export class PostRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async create(input: typeof posts.$inferInsert) {
    const rows = await this.db.insert(posts).values(input).returning();
    return rows[0]!;
  }

  private base() {
    return this.db
      .select({
        post: posts,
        vendor: vendors,
        categoryName: categories.name,
      })
      .from(posts)
      .innerJoin(vendors, eq(vendors.id, posts.vendorId))
      .leftJoin(categories, eq(categories.id, vendors.categoryId));
  }

  /** Newest posts of verified shops; the service filters by distance. */
  async listRecent(limit: number, before?: Date) {
    const verified = eq(vendors.verificationStatus, "VERIFIED");
    return this.base()
      .where(before ? and(verified, lt(posts.createdAt, before)) : verified)
      .orderBy(desc(posts.createdAt))
      .limit(limit);
  }

  /**
   * The newest posts of verified shops in the last [days] days. [near] limits
   * them to a box around the user before [limit] applies, so busy areas cannot
   * crowd out local shops; the service trims the box to a circle.
   */
  async listCandidates(
    days: number,
    limit: number,
    near?: { lat: number; lng: number; radiusMeters: number },
  ) {
    const since = new Date(Date.now() - days * 24 * 60 * 60 * 1000);
    const latSpan = near ? near.radiusMeters / 111_000 : 0;
    const lngSpan = near
      ? latSpan / Math.max(Math.cos((near.lat * Math.PI) / 180), 0.01)
      : 0;
    return this.base()
      .where(
        and(
          eq(vendors.verificationStatus, "VERIFIED"),
          gt(posts.createdAt, since),
          near
            ? between(
                vendors.latitude,
                String(near.lat - latSpan),
                String(near.lat + latSpan),
              )
            : undefined,
          near
            ? between(
                vendors.longitude,
                String(near.lng - lngSpan),
                String(near.lng + lngSpan),
              )
            : undefined,
        ),
      )
      .orderBy(desc(posts.createdAt))
      .limit(limit);
  }

  /** Shops the user follows and shops whose posts they liked. */
  async affinity(userId: string) {
    const followed = await this.db
      .select({ vendorId: favorites.vendorId })
      .from(favorites)
      .where(eq(favorites.userId, userId));
    const liked = await this.db
      .select({ vendorId: posts.vendorId })
      .from(postLikes)
      .innerJoin(posts, eq(posts.id, postLikes.postId))
      .where(eq(postLikes.userId, userId));
    return {
      followed: new Set(followed.map((r) => r.vendorId)),
      liked: new Set(liked.map((r) => r.vendorId)),
    };
  }

  async listForVendor(vendorId: string) {
    return this.base()
      .where(eq(posts.vendorId, vendorId))
      .orderBy(desc(posts.createdAt));
  }

  async findById(postId: string) {
    const rows = await this.base().where(eq(posts.id, postId)).limit(1);
    return rows[0] ?? null;
  }

  /** Posts this user liked, newest like first. */
  async listLiked(userId: string) {
    return this.base()
      .innerJoin(postLikes, eq(postLikes.postId, posts.id))
      .where(eq(postLikes.userId, userId))
      .orderBy(desc(postLikes.createdAt))
      .limit(100);
  }

  async likedIds(userId: string, postIds: string[]) {
    if (postIds.length === 0) return new Set<string>();
    const rows = await this.db
      .select({ postId: postLikes.postId })
      .from(postLikes)
      .where(
        and(
          eq(postLikes.userId, userId),
          sql`${postLikes.postId} in ${postIds}`,
        ),
      );
    return new Set(rows.map((r) => r.postId));
  }

  /** Returns the new like count, or null if the post does not exist. */
  async setLike(postId: string, userId: string, liked: boolean) {
    return this.db.transaction(async (tx) => {
      const changed = liked
        ? await tx
            .insert(postLikes)
            .values({ postId, userId })
            .onConflictDoNothing()
            .returning({ postId: postLikes.postId })
        : await tx
            .delete(postLikes)
            .where(
              and(eq(postLikes.postId, postId), eq(postLikes.userId, userId)),
            )
            .returning({ postId: postLikes.postId });
      if (changed.length > 0) {
        await tx
          .update(posts)
          .set({
            likeCount: sql`greatest(${posts.likeCount} + ${liked ? 1 : -1}, 0)`,
          })
          .where(eq(posts.id, postId));
      }
      const rows = await tx
        .select({ likeCount: posts.likeCount })
        .from(posts)
        .where(eq(posts.id, postId));
      return rows[0]?.likeCount ?? null;
    });
  }

  async delete(vendorId: string, postId: string) {
    const rows = await this.db
      .delete(posts)
      .where(and(eq(posts.id, postId), eq(posts.vendorId, vendorId)))
      .returning({ id: posts.id });
    return rows.length > 0;
  }
}
