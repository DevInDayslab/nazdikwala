import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import { badRequest, notFound, unprocessable } from "../utils/errors.js";
import { fromMinorUnits, parseNumeric, toMinorUnits } from "../utils/money.js";
import {
  createRazorpayProviderOrder,
  fetchRazorpayCapturedPaymentForOrder,
  fetchRazorpayPayment,
  isRazorpayConfigured,
  razorpayRemotePaymentConfirmsOrder,
  verifyRazorpayPaymentSignature,
} from "../utils/razorpay.js";

type WalletKey = {
  ownerType: "USER" | "VENDOR";
  ownerId: string;
  walletType: "CUSTOMER" | "AD";
};

export class WalletService {
  constructor(
    private readonly repos: Repositories,
    private readonly config: Env,
  ) {}

  async getWallet(userId: string) {
    return this.getWalletByKey({
      ownerType: "USER",
      ownerId: userId,
      walletType: "CUSTOMER",
    });
  }

  async getAdWallet(vendorId: string) {
    return this.getWalletByKey({
      ownerType: "VENDOR",
      ownerId: vendorId,
      walletType: "AD",
    });
  }

  async getWalletByKey(key: WalletKey, transactionLimit = 20) {
    let wallet = await this.ensureWallet(key);
    await this.settlePendingTopUps(wallet.id);
    wallet = (await this.repos.wallet.findWallet(key)) ?? wallet;
    const transactions = await this.repos.wallet.listTransactions(
      wallet.id,
      transactionLimit,
    );
    return {
      walletId: wallet.id,
      balanceMinor: toMinorUnits(parseNumeric(wallet.currentBalance)),
      currency: wallet.currency,
      transactions: transactions.map((row) => ({
        id: row.id,
        type: row.type,
        amountMinor: toMinorUnits(parseNumeric(row.amount)),
        description: row.description ?? "Wallet movement",
        createdAt: row.createdAt.toISOString(),
      })),
    };
  }

  async createTopUp(userId: string, amountMinor: number) {
    return this.createTopUpFor(userId, amountMinor, {
      ownerType: "USER",
      ownerId: userId,
      walletType: "CUSTOMER",
    });
  }

  async createAdTopUp(userId: string, vendorId: string, amountMinor: number) {
    return this.createTopUpFor(userId, amountMinor, {
      ownerType: "VENDOR",
      ownerId: vendorId,
      walletType: "AD",
    });
  }

  async createTopUpFor(userId: string, amountMinor: number, key: WalletKey) {
    if (!Number.isInteger(amountMinor) || amountMinor < 10000 || amountMinor > 500000) {
      throw badRequest("Top-up must be between ₹100 and ₹5,000");
    }

    const wallet = await this.ensureWallet(key);
    const amount = fromMinorUnits(amountMinor);
    const isAd = key.walletType === "AD";
    let providerOrderId: string;

    if (isRazorpayConfigured(this.config.razorpay)) {
      try {
        providerOrderId = await createRazorpayProviderOrder(this.config.razorpay, {
          amountMinor,
          receipt: `${isAd ? "adw" : "wal"}_${crypto.randomUUID().replace(/-/g, "").slice(0, 18)}`,
          notes: {
            purpose: isAd ? "AD_WALLET_TOPUP" : "CUSTOMER_WALLET_TOPUP",
            walletId: wallet.id,
            userId,
          },
        });
      } catch {
        throw unprocessable("Could not start Razorpay payment");
      }
    } else if (this.config.apiEnv !== "production") {
      providerOrderId = `order_${isAd ? "adw" : "wallet"}_${crypto.randomUUID().replace(/-/g, "").slice(0, 14)}`;
    } else {
      throw unprocessable("Razorpay is not configured");
    }

    await this.repos.wallet.createTopUp({
      walletId: wallet.id,
      userId,
      amount,
      providerOrderId,
    });

    const alreadyActive =
      !isRazorpayConfigured(this.config.razorpay) &&
      this.config.apiEnv !== "production";
    if (alreadyActive) {
      await this.repos.wallet.creditTopUp(
        (await this.repos.wallet.findTopUpByProviderOrderId(providerOrderId))!.id,
      );
    }

    return {
      razorpayOrderId: providerOrderId,
      amountMinor,
      currency: "INR",
      keyId: this.config.razorpay.keyId || "rzp_test_placeholder",
      captured: alreadyActive,
    };
  }

  async verifyTopUp(
    userId: string,
    input: {
      razorpayOrderId: string;
      razorpayPaymentId: string;
      razorpaySignature: string;
    },
  ) {
    return this.verifyTopUpFor(userId, input, {
      ownerType: "USER",
      ownerId: userId,
      walletType: "CUSTOMER",
    });
  }

  async verifyAdTopUp(
    userId: string,
    vendorId: string,
    input: {
      razorpayOrderId: string;
      razorpayPaymentId: string;
      razorpaySignature: string;
    },
  ) {
    return this.verifyTopUpFor(userId, input, {
      ownerType: "VENDOR",
      ownerId: vendorId,
      walletType: "AD",
    });
  }

  async verifyTopUpFor(
    userId: string,
    input: {
      razorpayOrderId: string;
      razorpayPaymentId: string;
      razorpaySignature: string;
    },
    key: WalletKey,
  ) {
    const topUp = await this.repos.wallet.findTopUpByProviderOrderId(
      input.razorpayOrderId,
    );
    const wallet = await this.ensureWallet(key);
    if (!topUp || topUp.userId !== userId || topUp.walletId !== wallet.id) {
      throw notFound("Wallet top-up not found");
    }

    if (topUp.status !== "CAPTURED") {
      await this.assertTopUpPaid(input, topUp.amount);
      const credited = await this.creditProviderOrder(input.razorpayOrderId);
      if (!credited || credited.userId !== userId) {
        throw notFound("Wallet top-up not found");
      }
    }

    return this.getWalletByKey(key);
  }

  private async assertTopUpPaid(
    input: {
      razorpayOrderId: string;
      razorpayPaymentId: string;
      razorpaySignature: string;
    },
    topUpAmount: string,
  ) {
    const mustConfirm =
      this.config.apiEnv === "production" ||
      isRazorpayConfigured(this.config.razorpay);
    if (!mustConfirm) {
      return;
    }

    const signature = input.razorpaySignature?.trim() ?? "";
    if (
      signature &&
      verifyRazorpayPaymentSignature(this.config.razorpay, {
        razorpayOrderId: input.razorpayOrderId,
        razorpayPaymentId: input.razorpayPaymentId,
        razorpaySignature: signature,
      })
    ) {
      return;
    }

    const remote = await fetchRazorpayPayment(
      this.config.razorpay,
      input.razorpayPaymentId,
    );
    const expectedMinor = toMinorUnits(parseNumeric(topUpAmount));
    const amountOk =
      remote?.amountMinor == null || remote.amountMinor === expectedMinor;
    if (
      remote &&
      razorpayRemotePaymentConfirmsOrder(remote, input.razorpayOrderId) &&
      amountOk
    ) {
      return;
    }

    throw badRequest("Invalid Razorpay payment signature");
  }

  async creditProviderOrder(providerOrderId: string) {
    const topUp = await this.repos.wallet.findTopUpByProviderOrderId(
      providerOrderId,
    );
    if (!topUp) {
      return null;
    }
    return this.repos.wallet.creditTopUp(topUp.id);
  }

  private async settlePendingTopUps(walletId: string) {
    if (!isRazorpayConfigured(this.config.razorpay)) {
      return;
    }
    const pending = await this.repos.wallet.listPendingTopUps(walletId, 2);
    for (const topUp of pending) {
      try {
        const remote = await fetchRazorpayCapturedPaymentForOrder(
          this.config.razorpay,
          topUp.providerOrderId,
        );
        const expectedMinor = toMinorUnits(parseNumeric(topUp.amount));
        const amountOk =
          remote?.amountMinor == null || remote.amountMinor === expectedMinor;
        if (
          !remote ||
          !razorpayRemotePaymentConfirmsOrder(remote, topUp.providerOrderId) ||
          !amountOk
        ) {
          continue;
        }
        await this.repos.wallet.creditTopUp(topUp.id);
      } catch {
        // ponytail: wallet read must still succeed if Razorpay settlement lags
      }
    }
  }

  private async ensureWallet(key: WalletKey) {
    const existing = await this.repos.wallet.findWallet(key);
    if (existing) {
      return existing;
    }
    try {
      return await this.repos.wallet.createWallet(key);
    } catch {
      const raced = await this.repos.wallet.findWallet(key);
      if (!raced) {
        throw unprocessable("Could not create wallet");
      }
      return raced;
    }
  }
}
