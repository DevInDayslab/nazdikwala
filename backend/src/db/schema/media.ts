import {
  integer,
  pgTable,
  text,
  timestamp,
  uuid,
  varchar,
} from "drizzle-orm/pg-core";

export const mediaAssets = pgTable("media_assets", {
  id: uuid("id").primaryKey().defaultRandom(),
  storageKey: text("storage_key").notNull(),
  url: text("url"),
  mimeType: varchar("mime_type", { length: 128 }).notNull(),
  fileSize: integer("file_size"),
  width: integer("width"),
  height: integer("height"),
  ownerType: varchar("owner_type", { length: 64 }).notNull(),
  ownerId: uuid("owner_id").notNull(),
  purpose: varchar("purpose", { length: 64 }).notNull().default("generic"),
  status: varchar("status", { length: 32 }).notNull().default("PENDING_UPLOAD"),
  createdAt: timestamp("created_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
  updatedAt: timestamp("updated_at", { withTimezone: true })
    .notNull()
    .defaultNow(),
});
