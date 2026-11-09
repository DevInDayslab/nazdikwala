import {
  index,
  integer,
  jsonb,
  pgEnum,
  pgTable,
  timestamp,
  text,
  uniqueIndex,
  uuid,
} from "drizzle-orm/pg-core";
import { vendors } from "./vendors.js";
import { vendorIntegrations } from "./platform.js";

const tz = { withTimezone: true } as const;

export const integrationCredentialStatusEnum = pgEnum(
  "integration_credential_status",
  ["active", "rotating", "revoked"],
);

export const integrationAuditActorEnum = pgEnum("integration_audit_actor", [
  "user_jwt",
  "platform_hmac",
  "partner_hmac",
  "system",
]);

export const integrationPartnerCredentials = pgTable(
  "integration_partner_credentials",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    integrationId: uuid("integration_id")
      .notNull()
      .references(() => vendorIntegrations.integrationId, { onDelete: "cascade" }),
    secretCiphertext: text("secret_ciphertext").notNull(),
    keyVersion: integer("key_version").notNull().default(1),
    status: integrationCredentialStatusEnum("status").notNull().default("active"),
    graceExpiresAt: timestamp("grace_expires_at", tz),
    createdAt: timestamp("created_at", tz).notNull().defaultNow(),
    revokedAt: timestamp("revoked_at", tz),
  },
  (table) => [
    index("idx_integration_partner_creds_integration").on(table.integrationId),
    index("idx_integration_partner_creds_status").on(
      table.integrationId,
      table.status,
    ),
  ],
);

export const integrationRequestNonces = pgTable(
  "integration_request_nonces",
  {
    integrationId: uuid("integration_id")
      .notNull()
      .references(() => vendorIntegrations.integrationId, { onDelete: "cascade" }),
    nonce: uuid("nonce").notNull(),
    seenAt: timestamp("seen_at", tz).notNull().defaultNow(),
  },
  (table) => [
    uniqueIndex("uq_integration_request_nonces").on(
      table.integrationId,
      table.nonce,
    ),
  ],
);

export const integrationIdempotencyKeys = pgTable(
  "integration_idempotency_keys",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    scope: text("scope").notNull(),
    vendorId: uuid("vendor_id").references(() => vendors.id, { onDelete: "cascade" }),
    integrationId: uuid("integration_id").references(
      () => vendorIntegrations.integrationId,
      { onDelete: "set null" },
    ),
    idempotencyKey: text("idempotency_key").notNull(),
    requestHash: text("request_hash").notNull(),
    responseJson: jsonb("response_json").notNull(),
    createdAt: timestamp("created_at", tz).notNull().defaultNow(),
  },
  (table) => [
    uniqueIndex("uq_integration_idempotency_scope_key").on(
      table.scope,
      table.idempotencyKey,
    ),
  ],
);

export const integrationAuditEvents = pgTable(
  "integration_audit_events",
  {
    id: uuid("id").primaryKey().defaultRandom(),
    integrationId: uuid("integration_id").references(
      () => vendorIntegrations.integrationId,
      { onDelete: "set null" },
    ),
    vendorId: uuid("vendor_id")
      .notNull()
      .references(() => vendors.id, { onDelete: "cascade" }),
    eventType: text("event_type").notNull(),
    actor: integrationAuditActorEnum("actor").notNull(),
    accountId: uuid("account_id"),
    correlationId: text("correlation_id"),
    metadata: jsonb("metadata").notNull().default({}),
    createdAt: timestamp("created_at", tz).notNull().defaultNow(),
  },
  (table) => [
    index("idx_integration_audit_integration").on(table.integrationId),
    index("idx_integration_audit_vendor").on(table.vendorId),
  ],
);
