import { index, integer, jsonb, pgTable, text, timestamp, uuid, varchar } from "drizzle-orm/pg-core";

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
    /** Free-floating text on the story: position, size, rotation, colour. */
    /** A video story's length, so viewers can time its progress bar. */
    videoDurationMs: integer("video_duration_ms"),
    overlays: jsonb("overlays").$type<StoryOverlay[]>(),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    expiresAt: timestamp("expires_at", { withTimezone: true }).notNull(),
  },
  (table) => [
    index("stories_vendor_expires_idx").on(table.vendorId, table.expiresAt),
  ],
);

/** Position is the text's centre as a fraction of the story's width/height. */
export type StoryOverlay = {
  text: string;
  x: number;
  y: number;
  scale: number;
  rotation: number;
  color: string;
};
