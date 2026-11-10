import { and, eq, inArray } from "drizzle-orm";
import type { IntegrationConfig } from "../config/integration.config.js";
import { getDb } from "../db/index.js";
import { integrationPlatformSecrets } from "../db/schema/integration-platform.js";
import {
  decryptWithIntegrationKey,
  encryptWithIntegrationKey,
  generatePlatformSecret,
} from "./integration-crypto.js";

const COUNTERPART_BILLING_BABA = "billing_baba";
const DIRECTION_INBOUND = "inbound";
const DIRECTION_OUTBOUND = "outbound";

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

  private async listRows(counterpart: string, direction: string) {
    await this.revokeExpiredRotatingGrace();
    const db = this.db();
    const now = new Date();
    const rows = await db
      .select()
      .from(integrationPlatformSecrets)
      .where(
        and(
          eq(integrationPlatformSecrets.counterpart, counterpart),
          eq(integrationPlatformSecrets.direction, direction),
          inArray(integrationPlatformSecrets.status, ["active", "rotating"]),
        ),
      );
    return rows.filter(
      (row) =>
        row.status === "active" ||
        (row.graceExpiresAt !== null && row.graceExpiresAt > now),
    );
  }

  async getInboundBillingBabaVerificationSecrets(): Promise<string[]> {
    const rows = await this.listRows(COUNTERPART_BILLING_BABA, DIRECTION_INBOUND);
    if (rows.length === 0) {
      return [this.integration.billingBabaIntegrationPlatformSecret];
    }
    return rows.map((row) =>
      decryptWithIntegrationKey(
        this.integration.secretEncryptionKey,
        row.secretCiphertext,
      ),
    );
  }

  async ensureInboundBootstrapped(): Promise<void> {
    const rows = await this.listRows(COUNTERPART_BILLING_BABA, DIRECTION_INBOUND);
    if (rows.length > 0) {
      return;
    }
    const ciphertext = encryptWithIntegrationKey(
      this.integration.secretEncryptionKey,
      this.integration.billingBabaIntegrationPlatformSecret,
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

  /** Outbound: Nazdikwala → Billing Baba (must match BB `NAZDIKWALA_INTEGRATION_PLATFORM_SECRET`). */
  async getOutboundToBillingBabaSigningSecrets(): Promise<string[]> {
    const rows = await this.listRows(COUNTERPART_BILLING_BABA, DIRECTION_OUTBOUND);
    return rows.map((row) =>
      decryptWithIntegrationKey(
        this.integration.secretEncryptionKey,
        row.secretCiphertext,
      ),
    );
  }

  async getPrimaryOutboundToBillingBabaSecret(): Promise<string> {
    if (
      process.env.API_ENV !== "production" &&
      this.integration.billingBabaOutboundPlatformSecret
    ) {
      return this.integration.billingBabaOutboundPlatformSecret;
    }
    const secrets = await this.getOutboundToBillingBabaSigningSecrets();
    if (secrets.length === 0) {
      throw new Error(
        "Outbound platform secret to Billing Baba is not provisioned. " +
          "Set BILLING_BABA_OUTBOUND_PLATFORM_SECRET or seed outbound platform secret in DB.",
      );
    }
    return secrets[0]!;
  }

  async seedOutboundToBillingBabaPlatformSecret(plaintext: string): Promise<void> {
    const rows = await this.listRows(COUNTERPART_BILLING_BABA, DIRECTION_OUTBOUND);
    if (rows.length > 0) {
      return;
    }
    const ciphertext = encryptWithIntegrationKey(
      this.integration.secretEncryptionKey,
      plaintext,
    );
    await this.db().insert(integrationPlatformSecrets).values({
      counterpart: COUNTERPART_BILLING_BABA,
      direction: DIRECTION_OUTBOUND,
      secretCiphertext: ciphertext,
      keyVersion: 1,
      status: "active",
    });
  }

  async rotateOutboundToBillingBabaSecret(): Promise<{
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
            eq(integrationPlatformSecrets.direction, DIRECTION_OUTBOUND),
            eq(integrationPlatformSecrets.status, "active"),
          ),
        );
      await tx.insert(integrationPlatformSecrets).values({
        counterpart: COUNTERPART_BILLING_BABA,
        direction: DIRECTION_OUTBOUND,
        keyVersion: Math.floor(Date.now() / 1000),
        secretCiphertext: ciphertext,
        status: "active",
      });
    });

    return {
      platform_secret: plaintext,
      grace_expires_at: graceExpiresAt.toISOString(),
    };
  }
}
