import { and, desc, eq, like } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";

import type * as schema from "../db/schema/index.js";
import { mediaAssets } from "../db/schema/index.js";

export class MediaRepository {
  constructor(private readonly db: PostgresJsDatabase<typeof schema>) {}

  async create(input: {
    storageKey: string;
    mimeType: string;
    fileSize?: number;
    ownerType: string;
    ownerId: string;
    purpose: string;
    url?: string;
    status?: string;
  }) {
    const rows = await this.db
      .insert(mediaAssets)
      .values({
        storageKey: input.storageKey,
        mimeType: input.mimeType,
        fileSize: input.fileSize,
        ownerType: input.ownerType,
        ownerId: input.ownerId,
        purpose: input.purpose,
        url: input.url,
        status: input.status ?? "PENDING_UPLOAD",
      })
      .returning();
    return rows[0];
  }

  async findById(assetId: string) {
    const rows = await this.db
      .select()
      .from(mediaAssets)
      .where(eq(mediaAssets.id, assetId))
      .limit(1);
    return rows[0] ?? null;
  }

  async findByStorageFilename(assetId: string) {
    const rows = await this.db
      .select()
      .from(mediaAssets)
      .where(like(mediaAssets.storageKey, `%/${assetId}.%`))
      .limit(1);
    return rows[0] ?? null;
  }

  async findOwnedByUser(assetId: string, ownerId: string) {
    const rows = await this.db
      .select()
      .from(mediaAssets)
      .where(
        and(eq(mediaAssets.id, assetId), eq(mediaAssets.ownerId, ownerId)),
      )
      .limit(1);
    return rows[0] ?? null;
  }

  async findLatestUploadedByOwner(ownerId: string, purpose: string) {
    const rows = await this.db
      .select()
      .from(mediaAssets)
      .where(
        and(
          eq(mediaAssets.ownerId, ownerId),
          eq(mediaAssets.purpose, purpose),
          eq(mediaAssets.status, "UPLOADED"),
        ),
      )
      .orderBy(desc(mediaAssets.createdAt))
      .limit(1);
    return rows[0] ?? null;
  }

  async markUploaded(input: {
    assetId: string;
    url: string;
    fileSize: number;
  }) {
    const rows = await this.db
      .update(mediaAssets)
      .set({
        url: input.url,
        fileSize: input.fileSize,
        status: "UPLOADED",
        updatedAt: new Date(),
      })
      .where(eq(mediaAssets.id, input.assetId))
      .returning();
    return rows[0] ?? null;
  }
}
