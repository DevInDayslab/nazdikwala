import { and, desc, eq, lt, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import {
  categories,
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
