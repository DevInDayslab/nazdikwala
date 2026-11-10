import { randomUUID } from "node:crypto";

import type { Env } from "../config/env.js";
import {
  billingBabaPostMovementIntent,
  billingBabaPostOrderWebhook,
} from "../clients/billing-baba-outbound.client.js";
import type { Repositories } from "../repositories/index.js";
import type { BillingBabaService } from "./billing-baba-integration.service.js";
import { isPgUniqueViolation } from "../utils/errors.js";

const MAX_ATTEMPTS = 8;

function backoffMs(attempts: number, capMs: number) {
  return Math.min(capMs, 2 ** attempts * 1_000);
}

export class IntegrationOutboxService {
  private timer: ReturnType<typeof setInterval> | null = null;

  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
    private readonly billingBaba: BillingBabaService,
  ) {}

  startWorker() {
    if (this.config.nodeEnv === "test") {
      return;
    }
    if (this.timer) {
      return;
    }
    this.timer = setInterval(() => {
      void this.processPending(20).catch(() => undefined);
    }, this.config.integrationOutboxPollMs);
  }

  stopWorker() {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
  }

  async enqueueMovementIntent(input: {
    integrationId: string;
    vendorIntegrationId: string;
    movementIntentId: string;
    envelope: Record<string, unknown>;
    idempotencyKey: string;
  }) {
    return this.repos.integrationOps.enqueueOutbound({
      integrationId: input.integrationId,
      vendorIntegrationId: input.vendorIntegrationId,
      kind: "MOVEMENT_INTENT",
      idempotencyKey: input.idempotencyKey,
      movementIntentId: input.movementIntentId,
      payload: input.envelope,
      status: "PENDING",
      attempts: 0,
      nextRetryAt: new Date(),
    });
  }

  async enqueueOrderWebhook(input: {
    integrationId: string;
    vendorIntegrationId: string;
    envelope: Record<string, unknown>;
    idempotencyKey: string;
  }) {
    return this.repos.integrationOps.enqueueOutbound({
      integrationId: input.integrationId,
      vendorIntegrationId: input.vendorIntegrationId,
      kind: "ORDER_WEBHOOK",
      idempotencyKey: input.idempotencyKey,
      movementIntentId: null,
      payload: input.envelope,
      status: "PENDING",
      attempts: 0,
      nextRetryAt: new Date(),
    });
  }

  async processPending(limit = 20) {
    const pending = await this.repos.integrationOps.listPendingOutbound(limit);
    for (const row of pending) {
      await this.deliverOne(row.id);
    }
  }

  async deliverOne(outboundId: string) {
    const row = await this.repos.integrationOps.findOutboundById(outboundId);
    if (!row) {
      return;
    }
    if (row.status !== "PENDING") {
      return;
    }
    const integration = await this.repos.integration.findByIntegrationId(
      row.integrationId,
    );
    if (!integration?.integrationId) {
      return;
    }
    const secret = await this.billingBaba.decryptPartnerSecret(integration);
    if (!secret) {
      await this.repos.integrationOps.updateOutbound(row.id, {
        status: "FAILED",
        lastErrorCode: "BB_NOT_CONFIGURED",
      });
      return;
    }

    const body = JSON.stringify(row.payload);
    const partner = { integrationId: row.integrationId, secret };
    try {
      const response =
        row.kind === "ORDER_WEBHOOK"
          ? await billingBabaPostOrderWebhook(this.config, partner, body)
          : await billingBabaPostMovementIntent(this.config, partner, body);

      if (response.ok) {
        await this.repos.integrationOps.updateOutboundIfPending(row.id, {
          status: "SENT",
          attempts: row.attempts + 1,
        });
        return;
      }

      const json = (await response.json().catch(() => ({}))) as {
        error?: { code?: string; retryable?: boolean };
      };
      const code = json.error?.code ?? `HTTP_${response.status}`;
      const retryable =
        json.error?.retryable ?? (response.status >= 500 || response.status === 429);
      if (code === "UNIT_NOT_MAPPED" || !retryable) {
        await this.repos.integrationOps.updateOutbound(row.id, {
          status: "FAILED",
          attempts: row.attempts + 1,
          lastErrorCode: code,
        });
        return;
      }
      await this.scheduleRetry(row.id, row.attempts + 1, code);
    } catch {
      await this.scheduleRetry(row.id, row.attempts + 1, "BB_NOT_CONFIGURED");
    }
  }

  private async scheduleRetry(id: string, attempts: number, code: string) {
    if (attempts >= MAX_ATTEMPTS) {
      await this.repos.integrationOps.updateOutbound(id, {
        status: "FAILED",
        attempts,
        lastErrorCode: code,
      });
      return;
    }
    await this.repos.integrationOps.updateOutbound(id, {
      status: "PENDING",
      attempts,
      lastErrorCode: code,
      nextRetryAt: new Date(
        Date.now() +
          backoffMs(attempts, this.config.integrationOutboxBackoffMaxMs),
      ),
    });
  }

  buildMovementIntentEnvelope(input: {
    integrationId: string;
    movementIntentId: string;
    billingBabaItemId: string;
    quantity: string;
    unitName: string;
    orderId: string;
  }) {
    return {
      schema_version: 1,
      event_id: randomUUID(),
      event_type: "sync.inventory.movement_intent_requested",
      integration_id: input.integrationId,
      occurred_at: new Date().toISOString(),
      origin_system: "NAZDIKWALA",
      origin_revision: input.movementIntentId,
      idempotency_key: input.movementIntentId,
      data: {
        movement_intent_id: input.movementIntentId,
        movement_type: "sale",
        quantity: input.quantity,
        unit_name: input.unitName,
        billing_baba_item_id: input.billingBabaItemId,
        reference_type: "nazdikwala_order",
        reference_id: input.orderId,
      },
    };
  }
}
