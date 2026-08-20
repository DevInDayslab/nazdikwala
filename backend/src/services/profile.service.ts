import type { Repositories } from "../repositories/index.js";
import { badRequest, notFound } from "../utils/errors.js";
import { fromMinorUnits, parseNumeric, toMinorUnits } from "../utils/money.js";
import {
  serializeAddress,
  serializeCart,
  serializeProductSummary,
  serializeUser,
} from "../utils/serializers.js";

export class ProfileService {
  constructor(private readonly repos: Repositories) {}

  async updateProfile(
    userId: string,
    input: {
      name?: string;
      email?: string;
      gender?: string;
      dateOfBirth?: string;
      orderUpdatesEnabled?: boolean;
      offersEnabled?: boolean;
      smsAlertsEnabled?: boolean;
    },
  ) {
    const user = await this.repos.user.updateProfile(userId, {
      name: input.name,
      email: input.email,
      gender: input.gender,
      dateOfBirth: input.dateOfBirth
        ? new Date(input.dateOfBirth)
        : undefined,
      orderUpdatesEnabled: input.orderUpdatesEnabled,
      offersEnabled: input.offersEnabled,
      smsAlertsEnabled: input.smsAlertsEnabled,
    });
    return serializeUser(user!);
  }

  async listAddresses(userId: string) {
    const addresses = await this.repos.user.listAddresses(userId);
    return addresses.map(serializeAddress);
  }

  async createAddress(
    userId: string,
    input: {
      label: string;
      addressLine: string;
      landmark?: string;
      city: string;
      state?: string;
      postalCode: string;
      latitude?: number;
      longitude?: number;
      isDefault?: boolean;
    },
  ) {
    const address = await this.repos.user.createAddress(userId, {
      ...input,
      latitude: input.latitude?.toString(),
      longitude: input.longitude?.toString(),
    });
    return serializeAddress(address);
  }

  async updateAddress(
    userId: string,
    addressId: string,
    input: Partial<{
      label: string;
      addressLine: string;
      landmark: string;
      city: string;
      state: string;
      postalCode: string;
      latitude: number;
      longitude: number;
      isDefault: boolean;
    }>,
  ) {
    const address = await this.repos.user.updateAddress(userId, addressId, {
      ...input,
      latitude: input.latitude?.toString(),
      longitude: input.longitude?.toString(),
    });
    if (!address) throw notFound("Address not found");
    return serializeAddress(address);
  }

  async deleteAddress(userId: string, addressId: string) {
    const deleted = await this.repos.user.deleteAddress(userId, addressId);
    if (!deleted) throw notFound("Address not found");
    return { success: true };
  }

  async listFavorites(userId: string) {
    const rows = await this.repos.vendor.listFavorites(userId);
    return rows.map((row) => ({
      vendorId: row.vendor.id,
      name: row.vendor.name,
      nazdikwalaId: row.vendor.uniqueNazdikwalaId,
      locality: row.vendor.locality,
      imageUrl: row.vendor.imageUrl,
      favoritedAt: row.favorite.createdAt.toISOString(),
    }));
  }

  async addFavorite(userId: string, vendorId: string) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) throw notFound("Vendor not found");
    await this.repos.vendor.addFavorite(userId, vendorId);
    return { success: true };
  }

  async removeFavorite(userId: string, vendorId: string) {
    await this.repos.vendor.removeFavorite(userId, vendorId);
    return { success: true };
  }
}

export class ProductService {
  constructor(private readonly repos: Repositories) {}

  async getProduct(productId: string) {
    const product = await this.repos.product.findById(productId);
    if (!product) throw notFound("Product not found");

    const vendor = await this.repos.vendor.findById(product.vendorId);
    if (!vendor) throw notFound("Vendor not found");

    const highlights = await this.repos.product.listHighlights(productId);
    const summary = serializeProductSummary(product);

    return {
      ...summary,
      description: product.description,
      galleryImageUrls: product.galleryUrls ?? [],
      returnPolicyLabel: product.returnPolicyLabel,
      information: product.information,
      highlights: highlights.map((h) => ({ label: h.label, value: h.value })),
      seller: {
        shopId: vendor.id,
        name: vendor.name,
        rating: Number(vendor.ratingAverage),
        locality: vendor.locality,
        imageUrl: vendor.imageUrl,
      },
      fulfillmentOptions: [
        product.supportsPickup && {
          type: "pickup",
          title: "Pickup by Self",
          subtitle: "No delivery charges",
        },
        product.supportsDelivery && {
          type: "delivery",
          title: "Delivery to Address",
          subtitle:
            parseNumeric(product.deliveryFee) > 0
              ? `Delivery charges ₹${parseNumeric(product.deliveryFee)}`
              : "No delivery charges",
        },
      ].filter(Boolean),
    };
  }
}

export class CartService {
  constructor(private readonly repos: Repositories) {}

  async getCart(userId: string) {
    const cart = await this.repos.cart.findActiveCart(userId);
    if (!cart) return null;

    const vendor = await this.repos.vendor.findById(cart.vendorId);
    if (!vendor) return null;

    const cartItems = await this.repos.cart.findCartItems(cart.id);
    const enriched = [];
    for (const item of cartItems) {
      const product = await this.repos.product.findById(item.productId);
      if (product) {
        enriched.push({
          product,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
        });
      }
    }

    return serializeCart(vendor, enriched);
  }

  async replaceCart(
    userId: string,
    vendorId: string,
    items: Array<{ productId: string; quantity: number }>,
  ) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) throw notFound("Vendor not found");

    const resolvedItems = [];
    for (const item of items) {
      const product = await this.repos.product.findById(item.productId);
      if (!product || product.vendorId !== vendorId) {
        throw badRequest("Invalid product for vendor");
      }
      if (!product.isAvailable) {
        throw badRequest(`${product.name} is not available`);
      }
      resolvedItems.push({
        productId: item.productId,
        quantity: item.quantity,
        unitPrice: product.price,
      });
    }

    await this.repos.cart.replaceCart(userId, vendorId, resolvedItems);
    return this.getCart(userId);
  }
}
