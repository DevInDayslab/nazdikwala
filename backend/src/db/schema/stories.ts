import { index, pgTable, text, timestamp, uuid, varchar } from "drizzle-orm/pg-core";

import { vendors } from "./vendors.js";

/** A shop's 24-hour story: text on a colour, or a photo with a caption. */
export const stories = pgTable(
  "stories",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    type: varchar("type", { length: 8 }).$type<"text" | "image" | "video">().notNull(),
    /** The story itself for text stories, the caption for photos. */
    text: text("text"),
    bgColor: varchar("bg_color", { length: 7 }),
    imageUrl: text("image_url"),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
  },
  (table) => [
    index("stories_vendor_expires_idx").on(table.vendorId, table.expiresAt),
  ],
);
