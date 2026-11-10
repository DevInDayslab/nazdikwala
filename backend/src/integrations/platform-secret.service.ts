import { and, eq, inArray } from "drizzle-orm";
import type { IntegrationConfig } from "../config/integration.config.js";
import { getDb } from "../db/index.js";
import { integrationPlatformSecrets } from "../db/schema/integration-platform.js";
import {
  decryptWithIntegrationKey,
  encryptWithIntegrationKey,
  generatePlatformSecret,
} from "./integration-crypto.js";
import { IntegrationErrors } from "./integration-app-error.js";

const COUNTERPART_BILLING_BABA = "billing_baba";
const DIRECTION_INBOUND = "inbound";

function dedupeSecrets(secrets: string[]): string[] {
  return [...new Set(secrets.filter((s) => s.length > 0))];
}

export class PlatformSecretService {
  constructor(
    private readonly integration: IntegrationConfig,
    private readonly databaseUrl: string,
  ) {}

  private db() {
    const database = getDb(this.databaseUrl);
    if (!database) {
      throw new Error("Database is not configured");
    }
    return database;
  }

  private async revokeExpiredRotatingGrace(): Promise<void> {
    const db = this.db();
    const now = new Date();
    const rows = await db
      .select()
      .from(integrationPlatformSecrets)
      .where(eq(integrationPlatformSecrets.status, "rotating"));
    for (const row of rows) {
      if (row.graceExpiresAt && row.graceExpiresAt.getTime() <= now.getTime()) {
        await db
          .update(integrationPlatformSecrets)
          .set({ status: "revoked", revokedAt: now, graceExpiresAt: null })
          .where(eq(integrationPlatformSecrets.id, row.id));
      }
    }
  }

  private async listInboundRows() {
    await this.revokeExpiredRotatingGrace();
    const db = this.db();
    const now = new Date();
    const rows = await db
      .select()
      .from(integrationPlatformSecrets)
      .where(
        and(
          eq(integrationPlatformSecrets.counterpart, COUNTERPART_BILLING_BABA),
          eq(integrationPlatformSecrets.direction, DIRECTION_INBOUND),
          inArray(integrationPlatformSecrets.status, ["active", "rotating"]),
        ),
      );
    return rows.filter(
      (row) =>
        row.status === "active" ||
        (row.graceExpiresAt !== null && row.graceExpiresAt > now),
    );
  }

  /** Always includes configured env secret; DB rows extend verification during rotation grace. */
  async getInboundBillingBabaVerificationSecrets(): Promise<string[]> {
    const configured = this.integration.platformSecret;
    const rows = await this.listInboundRows();
    const fromDb: string[] = [];
    for (const row of rows) {
      try {
        fromDb.push(
          decryptWithIntegrationKey(
            this.integration.secretEncryptionKey,
            row.secretCiphertext,
          ),
        );
      } catch {
        // Stale rotation row or wrong encryption key — env secret still verifies.
      }
    }
    const merged = dedupeSecrets([configured, ...fromDb]);
    if (merged.length === 0) {
      throw IntegrationErrors.notConfigured();
    }
    return merged;
  }

  /** Signs Nazdikwala → Billing Baba Platform-HMAC (env-configured). */
  getOutboundToBillingBabaSigningSecret(): string {
    return this.integration.platformSecret;
  }

  async getPrimaryOutboundToBillingBabaSecret(): Promise<string> {
    return this.getOutboundToBillingBabaSigningSecret();
  }

  /**
   * Optional: seed encrypted inbound row for rotation overlap tests or legacy migrations.
   */
  async ensureInboundBootstrapped(): Promise<void> {
    const rows = await this.listInboundRows();
    if (rows.length > 0) {
      return;
    }
    const ciphertext = encryptWithIntegrationKey(
      this.integration.secretEncryptionKey,
      this.integration.platformSecret,
    );
    await this.db().insert(integrationPlatformSecrets).values({
      counterpart: COUNTERPART_BILLING_BABA,
      direction: DIRECTION_INBOUND,
      secretCiphertext: ciphertext,
      keyVersion: 1,
      status: "active",
    });
  }

  async rotateInboundBillingBabaSecret(): Promise<{
    platform_secret: string;
    grace_expires_at: string;
  }> {
    const plaintext = generatePlatformSecret();
    const ciphertext = encryptWithIntegrationKey(
      this.integration.secretEncryptionKey,
      plaintext,
    );
    const graceExpiresAt = new Date(
      Date.now() +
        this.integration.operational.platformSecretGraceHours * 3_600_000,
    );

    await this.db().transaction(async (tx) => {
      await tx
        .update(integrationPlatformSecrets)
        .set({ status: "rotating", graceExpiresAt })
        .where(
          and(
            eq(integrationPlatformSecrets.counterpart, COUNTERPART_BILLING_BABA),
            eq(integrationPlatformSecrets.direction, DIRECTION_INBOUND),
            eq(integrationPlatformSecrets.status, "active"),
          ),
        );
      await tx.insert(integrationPlatformSecrets).values({
        counterpart: COUNTERPART_BILLING_BABA,
        direction: DIRECTION_INBOUND,
        secretCiphertext: ciphertext,
        keyVersion: Math.floor(Date.now() / 1000),
        status: "active",
      });
    });

    return {
      platform_secret: plaintext,
      grace_expires_at: graceExpiresAt.toISOString(),
    };
  }

  /**
   * @deprecated Outbound platform secrets are env-configured. Retained for acceptance DB fixtures only.
   */
  async seedOutboundToBillingBabaPlatformSecret(plaintext: string): Promise<void> {
    const { eq, and } = await import("drizzle-orm");
    const rows = await this.db()
      .select()
      .from(integrationPlatformSecrets)
      .where(
        and(
          eq(integrationPlatformSecrets.counterpart, COUNTERPART_BILLING_BABA),
          eq(integrationPlatformSecrets.direction, "outbound"),
        ),
      );
    if (rows.length > 0) {
      return;
    }
    const ciphertext = encryptWithIntegrationKey(
      this.integration.secretEncryptionKey,
      plaintext,
    );
    await this.db().insert(integrationPlatformSecrets).values({
      counterpart: COUNTERPART_BILLING_BABA,
      direction: "outbound",
      secretCiphertext: ciphertext,
      keyVersion: 1,
      status: "active",
    });
  }

  /** @deprecated Use env rotation workflow; updates DB inbound rows only. */
  async rotateOutboundToBillingBabaSecret(): Promise<{
    platform_secret: string;
    grace_expires_at: string;
  }> {
    return this.rotateInboundBillingBabaSecret();
  }
}
