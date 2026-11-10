import {
  index,
  integer,
  pgTable,
  text,
  timestamp,
  uuid,
} from "drizzle-orm/pg-core";

export const integrationPlatformSecrets = pgTable(
  "integration_platform_secrets",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    counterpart: text("counterpart").notNull(),
    direction: text("direction").notNull(),
    secretCiphertext: text("secret_ciphertext").notNull(),
    keyVersion: integer("key_version").notNull().default(1),
    status: text("status").notNull().default("active"),
    graceExpiresAt: timestamp("grace_expires_at", { withTimezone: true }),
    createdAt: timestamp("created_at", { withTimezone: true })
      .notNull()
      .defaultNow(),
    revokedAt: timestamp("revoked_at", { withTimezone: true }),
  },
  (table) => [
    index("idx_nw_integration_platform_secrets_lookup").on(
      table.counterpart,
      table.direction,
      table.status,
    ),
  ],
);
