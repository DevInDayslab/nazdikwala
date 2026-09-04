import type { Env } from "../config/env.js";
import type { Repositories } from "../repositories/index.js";
import { badRequest, notFound, unprocessable } from "../utils/errors.js";
import { fromMinorUnits, parseNumeric, toMinorUnits } from "../utils/money.js";
import {
  createRazorpayProviderOrder,
  isRazorpayConfigured,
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
    const wallet = await this.ensureWallet(key);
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
      providerOrderId = await createRazorpayProviderOrder(this.config.razorpay, {
        amountMinor,
        receipt: `${isAd ? "adw" : "wallet"}_${wallet.id.slice(0, 8)}`,
        notes: {
          purpose: isAd ? "AD_WALLET_TOPUP" : "CUSTOMER_WALLET_TOPUP",
          walletId: wallet.id,
          userId,
        },
      });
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
    if (this.config.apiEnv === "production" || isRazorpayConfigured(this.config.razorpay)) {
      const valid = verifyRazorpayPaymentSignature(this.config.razorpay, input);
      if (!valid) {
        throw badRequest("Invalid Razorpay payment signature");
      }
    }

    const credited = await this.creditProviderOrder(input.razorpayOrderId);
    if (!credited) {
      throw notFound("Wallet top-up not found");
    }
    if (credited.userId !== userId) {
      throw notFound("Wallet top-up not found");
    }

    return this.getWalletByKey(key);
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
