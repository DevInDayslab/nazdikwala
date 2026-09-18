import type { Repositories } from "../repositories/index.js";
import { badRequest, forbidden, notFound } from "../utils/errors.js";
import { fromMinorUnits, parseNumeric, toMinorUnits } from "../utils/money.js";
import {
  serializeAddress,
  serializeMergedCart,
  serializeProductDetail,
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
      dateOfBirth?: string | Date;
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
        ? input.dateOfBirth instanceof Date
          ? input.dateOfBirth
          : new Date(input.dateOfBirth)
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
    const row = await this.repos.catalog.findProductWithInventory(productId);
    if (!row || !row.product.isActive) {
      throw notFound("Product not found");
    }

    const vendor = await this.repos.vendor.findVerifiedById(row.product.vendorId);
    if (!vendor) {
      throw notFound("Product not found");
    }
    if (vendor.vendorKind !== "SHOP") {
      throw forbidden("This vendor does not offer products");
    }

    const highlights = await this.repos.product.listHighlights(productId);
    const priceHistory = await this.repos.catalog.listPriceHistory(productId);
    const sections = await this.repos.catalog.listSectionsByVendor(vendor.id);
    const section = sections.find((s) => s.id === row.product.catalogSectionId);

    return serializeProductDetail({
      product: row.product,
      inventory: row.inventory,
      vendor,
      highlights,
      priceHistory,
      sectionName: section?.name,
    });
  }
}

export class CartService {
  constructor(private readonly repos: Repositories) {}

  async getCart(userId: string) {
    const activeCarts = await this.repos.cart.findActiveCarts(userId);
    if (activeCarts.length === 0) return null;

    const groups = [];
    for (const cart of activeCarts) {
      const vendor = await this.repos.vendor.findById(cart.vendorId);
      if (!vendor) continue;

      const cartItems = await this.repos.cart.findCartItems(cart.id);
      const items = [];
      for (const item of cartItems) {
        const product = await this.repos.product.findById(item.productId);
        if (product) {
          items.push({
            product,
            quantity: item.quantity,
            unitPrice: item.unitPrice,
          });
        }
      }
      if (items.length > 0) {
        groups.push({ vendor, items });
      }
    }

    if (groups.length === 0) return null;
    return serializeMergedCart(groups);
  }

  async replaceCart(
    userId: string,
    vendorId: string,
    items: Array<{ productId: string; quantity: number }>,
  ) {
    const vendor = await this.repos.vendor.findVerifiedById(vendorId);
    if (!vendor) throw notFound("Vendor not found");
    if (vendor.vendorKind !== "SHOP") {
      throw forbidden("Only shop vendors support cart checkout");
    }

    const emptyCart = { items: [], subtotalMinor: 0, itemCount: 0 };

    if (items.length === 0) {
      const existing = await this.repos.cart.findActiveCart(userId, vendorId);
      if (existing) {
        await this.repos.cart.replaceCart(userId, vendorId, []);
      }
      return (await this.getCart(userId)) ?? emptyCart;
    }

    const resolvedItems = [];
    for (const item of items) {
      const row = await this.repos.catalog.findProductWithInventory(item.productId);
      if (!row || row.product.vendorId !== vendorId || !row.product.isActive) {
        throw badRequest("Invalid product for vendor");
      }
      if (!this.repos.catalog.isProductAvailable(row.product, row.inventory)) {
        throw badRequest(`${row.product.name} is not available`);
      }
      resolvedItems.push({
        productId: item.productId,
        quantity: item.quantity,
        unitPrice: row.product.price,
      });
    }

    await this.repos.cart.replaceCart(userId, vendorId, resolvedItems);
    return (await this.getCart(userId)) ?? emptyCart;
  }
}
