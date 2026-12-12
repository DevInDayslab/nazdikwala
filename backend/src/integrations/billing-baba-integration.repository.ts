import { and, eq, gt, inArray, isNull, or, sql } from "drizzle-orm";
import type { PostgresJsDatabase } from "drizzle-orm/postgres-js";
import * as schema from "../db/schema/index.js";
import { vendorIntegrations } from "../db/schema/platform.js";
import {
  integrationAuditEvents,
  integrationIdempotencyKeys,
  integrationPartnerCredentials,
  integrationRequestNonces,
} from "../db/schema/integration-billing-baba.js";

type Db = PostgresJsDatabase<typeof schema>;

export class BillingBabaIntegrationRepository {
  constructor(private readonly db: Db) {}

  async findVendorIntegration(vendorId: string) {
    const [row] = await this.db
      .select()
      .from(vendorIntegrations)
      .where(
        and(
          eq(vendorIntegrations.vendorId, vendorId),
          eq(vendorIntegrations.provider, "BILLING_BABA"),
        ),
      )
      .limit(1);
    return row ?? null;
  }

  async ensurePendingRow(vendorId: string) {
    const existing = await this.findVendorIntegration(vendorId);
    if (existing) {
      return existing;
    }
    const [row] = await this.db
      .insert(vendorIntegrations)
      .values({
        vendorId,
        provider: "BILLING_BABA",
        status: "PENDING",
      })
      .returning();
    return row;
  }

  async lockVendorIntegrationRow(vendorId: string) {
    const [row] = await this.db
      .select()
      .from(vendorIntegrations)
      .where(
        and(
          eq(vendorIntegrations.vendorId, vendorId),
          eq(vendorIntegrations.provider, "BILLING_BABA"),
        ),
      )
      .for("update")
      .limit(1);
    return row ?? null;
  }

  async findByIntegrationId(integrationId: string) {
    const [row] = await this.db
      .select()
      .from(vendorIntegrations)
      .where(eq(vendorIntegrations.integrationId, integrationId))
      .limit(1);
    return row ?? null;
  }

  async updateIntegration(
    vendorIntegrationId: string,
    patch: Partial<typeof vendorIntegrations.$inferInsert>,
  ) {
    const [row] = await this.db
      .update(vendorIntegrations)
      .set({ ...patch, updatedAt: new Date() })
      .where(eq(vendorIntegrations.id, vendorIntegrationId))
      .returning();
    return row;
  }

  async insertPartnerCredential(input: {
    integrationId: string;
    secretCiphertext: string;
    keyVersion: number;
    status: "active" | "rotating" | "revoked";
    graceExpiresAt?: Date | null;
  }) {
    const [row] = await this.db
      .insert(integrationPartnerCredentials)
      .values({
        integrationId: input.integrationId,
        secretCiphertext: input.secretCiphertext,
        keyVersion: input.keyVersion,
        status: input.status,
        graceExpiresAt: input.graceExpiresAt ?? null,
      })
      .returning();
    return row;
  }

  /** Clear rows that FK vendor_integrations.integration_id before that column is nulled. */
  async detachIntegrationReferences(integrationId: string) {
    await this.db
      .delete(integrationRequestNonces)
      .where(eq(integrationRequestNonces.integrationId, integrationId));
    await this.db
      .delete(integrationPartnerCredentials)
      .where(eq(integrationPartnerCredentials.integrationId, integrationId));
    await this.db
      .update(integrationIdempotencyKeys)
      .set({ integrationId: null })
      .where(eq(integrationIdempotencyKeys.integrationId, integrationId));
    await this.db
      .update(integrationAuditEvents)
      .set({ integrationId: null })
      .where(eq(integrationAuditEvents.integrationId, integrationId));
  }

  async revokeAllCredentials(integrationId: string) {
    await this.db
      .update(integrationPartnerCredentials)
      .set({ status: "revoked", revokedAt: new Date() })
      .where(
        and(
          eq(integrationPartnerCredentials.integrationId, integrationId),
          inArray(integrationPartnerCredentials.status, ["active", "rotating"]),
        ),
      );
  }

  async markOtherCredentialsRotating(
    integrationId: string,
    activeId: string,
    graceExpiresAt: Date,
  ) {
    await this.db
      .update(integrationPartnerCredentials)
      .set({ status: "rotating", graceExpiresAt })
      .where(
        and(
          eq(integrationPartnerCredentials.integrationId, integrationId),
          sql`${integrationPartnerCredentials.id} <> ${activeId}`,
          eq(integrationPartnerCredentials.status, "active"),
        ),
      );
  }

  async listVerifiableCredentials(integrationId: string, now: Date) {
    return this.db
      .select()
      .from(integrationPartnerCredentials)
      .where(
        and(
          eq(integrationPartnerCredentials.integrationId, integrationId),
          or(
            eq(integrationPartnerCredentials.status, "active"),
            and(
              eq(integrationPartnerCredentials.status, "rotating"),
              or(
                isNull(integrationPartnerCredentials.graceExpiresAt),
                gt(integrationPartnerCredentials.graceExpiresAt, now),
              ),
            ),
          ),
        ),
      );
  }

  async insertNonce(integrationId: string, nonce: string): Promise<boolean> {
    try {
      await this.db.insert(integrationRequestNonces).values({
        integrationId,
        nonce,
      });
      return true;
    } catch {
      return false;
    }
  }
}
