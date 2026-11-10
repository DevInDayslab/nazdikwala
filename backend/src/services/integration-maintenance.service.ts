import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import type { IntegrationPricingService } from "./integration-pricing.service.js";
import type { IntegrationReconcileService } from "./integration-reconcile.service.js";
import type { IntegrationOrderBridgeService } from "./integration-order-bridge.service.js";
import { PARTNER_HMAC_REPLAY_WINDOW_SECONDS } from "../utils/partner-hmac.js";

export class IntegrationMaintenanceService {
  private timer: ReturnType<typeof setInterval> | null = null;

  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
    private readonly reconcile: IntegrationReconcileService,
    private readonly pricing: IntegrationPricingService,
    private readonly orderBridge: IntegrationOrderBridgeService,
  ) {}

  start() {
    if (this.config.nodeEnv === "test") {
      return;
    }
    void this.runStartupSweep().catch(() => undefined);
    void this.sweepMissingOrderOutbox().catch(() => undefined);
    if (this.timer) {
      return;
    }
    this.timer = setInterval(() => {
      void this.cleanupNonces().catch(() => undefined);
      void this.repos.integrationOps.expireReservationsBefore(new Date()).catch(
        () => undefined,
      );
      void this.sweepMissingOrderOutbox().catch(() => undefined);
    }, 60_000);
  }

  stop() {
    if (this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
  }

  async runStartupSweep() {
    const cutoff = new Date(Date.now() - this.config.integrationSyncStaleMs);
    const stale = await this.repos.integrationOps.claimStaleRunningSyncRuns(
      cutoff,
    );
    for (const run of stale) {
      if (run.runType === "PRICE_POLICY_RECONCILE") {
        void this.pricing.executePriceRun(run.id).catch(() => undefined);
      } else if (run.runType === "INITIAL_RECONCILE") {
        void this.reconcile.resumeRun(run.id).catch(() => undefined);
      } else {
        await this.repos.integrationSync.updateSyncRun(run.id, {
          status: "FAILED",
          completedAt: new Date(),
          errorMessage: "Stale RUNNING sync run exceeded heartbeat threshold",
        });
      }
    }
  }

  async sweepMissingOrderOutbox() {
    const cutoff = new Date(
      Date.now() - this.config.integrationOrderOutboxGraceMs,
    );
    const orderIds = await this.repos.integrationOps.listOrdersMissingBbSync(
      cutoff,
      25,
    );
    for (const orderId of orderIds) {
      await this.orderBridge.onOrderChanged(orderId);
    }
  }

  async cleanupNonces() {
    const marginMs =
      (PARTNER_HMAC_REPLAY_WINDOW_SECONDS +
        this.config.integrationNonceCleanupMarginSec) *
      1000;
    const cutoff = new Date(Date.now() - marginMs);
    await this.repos.integrationOps.deleteExpiredNonces(cutoff);
  }
}
