import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import {
  badRequest,
  conflict,
  isPgUniqueViolation,
  notFound,
  unprocessable,
} from "../utils/errors.js";
import { fromMinorUnits, parseNumeric, toMinorUnits } from "../utils/money.js";
import {
  fetchAppleTransaction,
  isAppleIapConfigured,
  transactionIdFromNotification,
  type AppleTransaction,
} from "../utils/apple-iap.js";
import {
  cancelRazorpaySubscription,
  createRazorpayPlan,
  createRazorpaySubscription,
  fetchRazorpaySubscription,
  isRazorpayConfigured,
  razorpaySubscriptionConfirmsActivation,
  verifyRazorpaySubscriptionSignature,
} from "../utils/razorpay.js";

function addMonths(from: Date, months: number) {
  const next = new Date(from);
  next.setMonth(next.getMonth() + months);
  return next;
}

export class SubscriptionService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  async syncEntitlement(userId: string) {
    const current = await this.repos.subscription.findLatestForUser(userId);
    if (
      current?.status === "ACTIVE" &&
      current.expiresAt &&
      current.expiresAt.getTime() <= Date.now()
    ) {
      await this.repos.subscription.update(current.id, { status: "EXPIRED" });
      await this.repos.user.setPremium(userId, false);
    }
  }

  async getMine(userId: string) {
    await this.syncEntitlement(userId);
    const current = await this.repos.subscription.findLatestForUser(userId);
    const plans = await this.repos.subscription.listActivePlans();
    const plan = current
      ? await this.repos.subscription.findPlanById(current.planId)
      : plans[0] ?? null;

    return {
      isPremium: (await this.repos.user.getById(userId))?.isPremium ?? false,
      subscription: current
        ? {
            id: current.id,
            status: current.status,
            provider: current.provider,
            startsAt: current.startsAt?.toISOString() ?? null,
            expiresAt: current.expiresAt?.toISOString() ?? null,
            plan: plan
              ? {
                  id: plan.id,
                  name: plan.name,
                  description: plan.description,
                  priceMinor: toMinorUnits(parseNumeric(plan.price)),
                  billingPeriod: plan.billingPeriod,
                }
              : null,
          }
        : null,
      plans: plans.map((item) => ({
        id: item.id,
        name: item.name,
        description: item.description,
        priceMinor: toMinorUnits(parseNumeric(item.price)),
        billingPeriod: item.billingPeriod,
      })),
    };
  }

  async start(userId: string) {
    const existing = await this.repos.subscription.findLatestForUser(userId);
    if (existing?.status === "ACTIVE") {
      throw conflict("Premium is already active");
    }

    const plans = await this.repos.subscription.listActivePlans();
    const plan = plans[0] ?? (await this.repos.subscription.ensurePremiumPlan());
    if (!plan) {
      throw unprocessable("No premium plan is available");
    }

    const configured = isRazorpayConfigured(this.config.razorpay);
    let providerPlanId = plan.providerPlanId;
    let providerSubscriptionId: string;
    const activateImmediately = !configured && this.config.apiEnv !== "production";

    if (configured) {
      try {
        if (!providerPlanId) {
          providerPlanId = await createRazorpayPlan(this.config.razorpay, {
            name: plan.name,
            amountMinor: toMinorUnits(parseNumeric(plan.price)),
            period: plan.billingPeriod === "YEARLY" ? "yearly" : "monthly",
            description: plan.description ?? undefined,
          });
          await this.repos.subscription.setProviderPlanId(plan.id, providerPlanId);
        }
        providerSubscriptionId = await createRazorpaySubscription(
          this.config.razorpay,
          {
            planId: providerPlanId,
            notes: { purpose: "CUSTOMER_PREMIUM", userId, planId: plan.id },
          },
        );
      } catch (error) {
        throw unprocessable(
          error instanceof Error
            ? error.message
            : "Failed to create Razorpay subscription",
        );
      }
    } else if (this.config.apiEnv !== "production") {
      providerSubscriptionId = `sub_dev_${crypto.randomUUID().replace(/-/g, "").slice(0, 14)}`;
    } else {
      throw unprocessable("Razorpay is not configured");
    }

    const now = new Date();
    const subscription = await this.repos.subscription.create({
      userId,
      planId: plan.id,
      status: activateImmediately ? "ACTIVE" : "PENDING",
      providerSubscriptionId,
      startsAt: activateImmediately ? now : undefined,
      expiresAt: activateImmediately ? addMonths(now, 1) : undefined,
    });

    if (activateImmediately) {
      await this.repos.user.setPremium(userId, true);
    }

    return {
      subscriptionId: subscription.id,
      razorpaySubscriptionId: providerSubscriptionId,
      keyId: this.config.razorpay.keyId || "rzp_test_placeholder",
      amountMinor: toMinorUnits(parseNumeric(plan.price)),
      currency: "INR",
      alreadyActive: activateImmediately,
    };
  }

  async verify(
    userId: string,
    input: {
      razorpaySubscriptionId: string;
      razorpayPaymentId: string;
      razorpaySignature: string;
    },
  ) {
    const subscription = await this.repos.subscription.findByProviderSubscriptionId(
      input.razorpaySubscriptionId,
    );
    if (!subscription || subscription.userId !== userId) {
      throw notFound("Subscription not found");
    }

    if (subscription.status === "ACTIVE") {
      return this.getMine(userId);
    }

    const mustConfirm =
      this.config.apiEnv === "production" ||
      isRazorpayConfigured(this.config.razorpay);
    let confirmed = !mustConfirm;
    if (mustConfirm) {
      confirmed = verifyRazorpaySubscriptionSignature(this.config.razorpay, input);
      if (!confirmed && !input.razorpaySignature.trim()) {
        const remote = await fetchRazorpaySubscription(
          this.config.razorpay,
          input.razorpaySubscriptionId,
        );
        confirmed = Boolean(
          remote &&
            remote.id === input.razorpaySubscriptionId &&
            razorpaySubscriptionConfirmsActivation(remote),
        );
      }
    }

    if (!confirmed) {
      throw badRequest("Invalid Razorpay payment signature");
    }

    await this.applyProviderEvent({
      providerSubscriptionId: input.razorpaySubscriptionId,
      eventType: "subscription.activated",
      userId,
    });
    return this.getMine(userId);
  }

  async payWithWallet(userId: string, idempotencyKey?: string) {
    const storedKey = idempotencyKey?.trim()
      ? `premium-wallet:${userId}:${idempotencyKey.trim()}`
      : undefined;
    if (storedKey) {
      const existing = await this.repos.order.getIdempotency(storedKey);
      if (existing) {
        if (existing.userId !== userId) {
          throw conflict("Idempotency key already used");
        }
        return this.getMine(userId);
      }
    }

    await this.syncEntitlement(userId);
    const current = await this.repos.subscription.findLatestForUser(userId);
    if (current?.status === "ACTIVE") {
      throw conflict("Premium is already active");
    }

    const plans = await this.repos.subscription.listActivePlans();
    const plan = plans[0] ?? (await this.repos.subscription.ensurePremiumPlan());
    if (!plan) {
      throw unprocessable("No premium plan is available");
    }

    const now = new Date();
    const result = await this.repos.wallet.debitCustomerForPremium({
      userId,
      planId: plan.id,
      amount: fromMinorUnits(toMinorUnits(parseNumeric(plan.price))),
      startsAt: now,
      expiresAt: addMonths(now, 1),
      providerSubscriptionId: `wal_${crypto.randomUUID().replace(/-/g, "").slice(0, 14)}`,
    });
    if (!result.ok) {
      throw unprocessable("INSUFFICIENT_WALLET");
    }

    if (storedKey) {
      try {
        await this.repos.order.saveIdempotency(
          storedKey,
          userId,
          "PREMIUM_WALLET",
          result.subscriptionId,
          JSON.stringify({ subscriptionId: result.subscriptionId }),
        );
      } catch (error) {
        if (!isPgUniqueViolation(error)) {
          throw error;
        }
      }
    }

    return this.getMine(userId);
  }

  /**
   * Activates (or renews) Premium from an Apple purchase. Apple is asked for
   * the transaction itself, so a forged id from the app buys nothing.
   */
  async verifyApple(userId: string, transactionId: string) {
    const transaction = await this.lookupAppleTransaction(transactionId);
    if (!transaction) {
      throw badRequest("Apple purchase could not be verified");
    }
    if (transaction.productId !== this.config.appleIap.productId) {
      throw badRequest("Unknown Premium product");
    }

    const existing = await this.repos.subscription.findByProviderSubscriptionId(
      transaction.originalTransactionId,
    );
    if (existing && existing.userId !== userId) {
      throw conflict(
        "This Apple purchase is already linked to another Gloxal account",
      );
    }

    if (existing) {
      await this.applyAppleTransaction(existing, transaction);
    } else {
      const plans = await this.repos.subscription.listActivePlans();
      const plan =
        plans[0] ?? (await this.repos.subscription.ensurePremiumPlan());
      const created = await this.repos.subscription.create({
        userId,
        planId: plan.id,
        status: "PENDING",
        providerSubscriptionId: transaction.originalTransactionId,
      });
      await this.repos.subscription.setProvider(created.id, "APPLE");
      await this.applyAppleTransaction(created, transaction);
    }
    return this.getMine(userId);
  }

  /** App Store Server Notifications V2: renewals, expiry, refunds. */
  async handleAppleNotification(signedPayload: string) {
    const { transactionId } = transactionIdFromNotification(signedPayload);
    if (!transactionId) return { handled: false };
    const transaction = await this.lookupAppleTransaction(transactionId);
    if (!transaction) return { handled: false };
    const subscription = await this.repos.subscription.findByProviderSubscriptionId(
      transaction.originalTransactionId,
    );
    if (!subscription) return { handled: false };
    await this.applyAppleTransaction(subscription, transaction);
    return { handled: true };
  }

  private async lookupAppleTransaction(
    transactionId: string,
  ): Promise<AppleTransaction | null> {
    if (isAppleIapConfigured(this.config.appleIap)) {
      return fetchAppleTransaction(this.config.appleIap, transactionId);
    }
    if (this.config.apiEnv === "production") {
      throw unprocessable("Apple in-app purchase is not configured");
    }
    // Local development without Apple credentials: accept the StoreKit test
    // transaction as a one-month purchase.
    return {
      transactionId,
      originalTransactionId: `apple_dev_${transactionId}`,
      productId: this.config.appleIap.productId,
      bundleId: this.config.appleIap.bundleId,
      expiresAt: addMonths(new Date(), 1),
      purchasedAt: new Date(),
      revokedAt: null,
      environment: "Sandbox",
    };
  }

  private async applyAppleTransaction(
    subscription: { id: string; userId: string; expiresAt: Date | null },
    transaction: AppleTransaction,
  ) {
    // Late notifications and restores can carry an earlier renewal. Its past
    // expiry must not end a period that is already paid for.
    if (
      subscription.expiresAt &&
      transaction.expiresAt &&
      transaction.expiresAt.getTime() < subscription.expiresAt.getTime()
    ) {
      return;
    }
    const now = Date.now();
    const active =
      !transaction.revokedAt &&
      transaction.expiresAt !== null &&
      transaction.expiresAt.getTime() > now;
    await this.repos.subscription.update(subscription.id, {
      status: active
        ? "ACTIVE"
        : transaction.revokedAt
          ? "CANCELLED"
          : "EXPIRED",
      startsAt: transaction.purchasedAt ?? new Date(),
      expiresAt: transaction.expiresAt ?? new Date(),
    });
    await this.repos.user.setPremium(subscription.userId, active);
  }

  async cancel(userId: string) {
    const current = await this.repos.subscription.findLatestForUser(userId);
    if (!current || (current.status !== "ACTIVE" && current.status !== "PENDING")) {
      throw notFound("No active subscription");
    }

    if (current.provider === "APPLE") {
      throw unprocessable(
        "Apple subscriptions are cancelled in your iPhone's Settings > Subscriptions",
      );
    }

    const skipProviderCancel =
      !current.providerSubscriptionId ||
      current.provider === "WALLET" ||
      current.providerSubscriptionId.startsWith("sub_dev_") ||
      current.providerSubscriptionId.startsWith("wal_");
    if (isRazorpayConfigured(this.config.razorpay) && !skipProviderCancel) {
      await cancelRazorpaySubscription(
        this.config.razorpay,
        current.providerSubscriptionId!,
      );
    }

    await this.repos.subscription.update(current.id, {
      status: "CANCELLED",
      expiresAt: new Date(),
    });
    await this.repos.user.setPremium(userId, false);
    return { cancelled: true };
  }

  async applyProviderEvent(input: {
    providerSubscriptionId?: string;
    eventType: string;
    userId?: string;
  }) {
    const subscription = input.providerSubscriptionId
      ? await this.repos.subscription.findByProviderSubscriptionId(
          input.providerSubscriptionId,
        )
      : input.userId
        ? await this.repos.subscription.findLatestForUser(input.userId)
        : null;
    if (!subscription) {
      return null;
    }

    const activating =
      input.eventType === "subscription.activated" ||
      input.eventType === "subscription.charged" ||
      input.eventType === "invoice.paid";
    const ending =
      input.eventType === "subscription.cancelled" ||
      input.eventType === "subscription.completed" ||
      input.eventType === "subscription.halted";

    if (activating) {
      const now = new Date();
      await this.repos.subscription.update(subscription.id, {
        status: "ACTIVE",
        startsAt: subscription.startsAt ?? now,
        expiresAt: addMonths(now, 1),
      });
      await this.repos.user.setPremium(subscription.userId, true);
    }

    if (ending) {
      await this.repos.subscription.update(subscription.id, {
        status: input.eventType === "subscription.completed" ? "EXPIRED" : "CANCELLED",
        expiresAt: new Date(),
      });
      await this.repos.user.setPremium(subscription.userId, false);
    }

    return subscription;
  }
}
