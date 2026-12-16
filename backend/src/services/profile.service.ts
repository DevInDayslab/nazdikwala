import type { Repositories } from "../repositories/index.js";
import { boundingBox } from "../repositories/vendor.repository.js";
import { badRequest, conflict, forbidden, notFound, isPgUniqueViolation } from "../utils/errors.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import { mediaAssetIdFromUrl, toPublicMediaUrl } from "../utils/media-url.js";
import { fromMinorUnits, parseNumeric, toMinorUnits } from "../utils/money.js";
import {
  serializeAddress,
  serializeMergedCart,
  serializeProductDetail,
  serializeUser,
} from "../utils/serializers.js";
import { dedupeAddressRecords } from "../utils/address-dedupe.js";
import { PREMIUM_DEFAULT_RADIUS_METERS } from "./discovery.service.js";

export class ProfileService {
  constructor(private readonly repos: Repositories) {}

  async updateProfile(
    userId: string,
    input: {
      name?: string;
      email?: string;
      gender?: string;
      dateOfBirth?: string | Date;
      profileImageUrl?: string;
      orderUpdatesEnabled?: boolean;
      offersEnabled?: boolean;
      smsAlertsEnabled?: boolean;
    },
  ) {
    const profileImageUrl = input.profileImageUrl
      ? await this.requireOwnedProfileImage(userId, input.profileImageUrl)
      : undefined;
    try {
      const user = await this.repos.user.updateProfile(userId, {
        name: input.name,
        email: input.email,
        gender: input.gender,
        dateOfBirth: input.dateOfBirth
          ? input.dateOfBirth instanceof Date
            ? input.dateOfBirth
            : new Date(input.dateOfBirth)
          : undefined,
        profileImageUrl,
        orderUpdatesEnabled: input.orderUpdatesEnabled,
        offersEnabled: input.offersEnabled,
        smsAlertsEnabled: input.smsAlertsEnabled,
      });
      return serializeUser(user!);
    } catch (error) {
      if (isPgUniqueViolation(error)) {
        throw conflict("This email is already in use");
      }
      throw error;
    }
  }

  private async requireOwnedProfileImage(userId: string, rawUrl: string) {
    const nextUrl = toPublicMediaUrl(rawUrl.trim()) ?? rawUrl.trim();
    const current = await this.repos.user.getById(userId);
    const currentUrl =
      toPublicMediaUrl(current?.profileImageUrl) ??
      current?.profileImageUrl?.trim();
    if (currentUrl && nextUrl === currentUrl) {
      return nextUrl;
    }
    const assetId = mediaAssetIdFromUrl(rawUrl);
    if (!assetId) {
      throw badRequest("Profile image must be an uploaded media asset");
    }
    const asset = await this.repos.media.findOwnedByUser(assetId, userId);
    if (
      !asset ||
      asset.status !== "UPLOADED" ||
      asset.purpose !== "profile_image"
    ) {
      throw badRequest("Profile image must be an uploaded media asset");
    }
    return toPublicMediaUrl(asset.url) ?? `/v1/media/${asset.id}/content`;
  }

  /** Hard-deletes the customer user row; cascades clear personal data and free `phone`. */
  async deleteAccount(userId: string) {
    const user = await this.repos.user.getById(userId);
    if (!user) {
      throw notFound("User not found");
    }
    if (user.role !== "CUSTOMER") {
      throw forbidden("Only customer accounts can be deleted from the app");
    }
    const ownedVendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (ownedVendor) {
      throw conflict(
        "This account is linked to a vendor profile. Contact support to delete it.",
      );
    }

    await this.repos.media.deleteByOwnerId(userId);
    await this.repos.user.deleteById(userId);
  }

  async listAddresses(userId: string) {
    const addresses = await this.repos.user.listAddresses(userId);
    const unique = dedupeAddressRecords(addresses);
    return unique.map(serializeAddress);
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

  /** Resolves a share-link code, forgiving lowercase and look-alike letters. */
  async getProductIdByShortCode(code: string) {
    const normalized = code.toUpperCase().replace(/[IL]/g, "1").replace(/O/g, "0");
    const id = await this.repos.product.findIdByShortCode(normalized);
    if (!id) throw notFound("Product not found");
    return { id };
  }

  async getProduct(
    productId: string,
    options: {
      userId?: string;
      lat?: number;
      lng?: number;
      radiusMeters?: number;
    } = {},
  ) {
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

    const user = options.userId
      ? await this.repos.user.getById(options.userId)
      : null;
    const isPremium = user?.isPremium === true;

    const [highlights, priceHistory, sections, nearbySellers] =
      await Promise.all([
        this.repos.product.listHighlights(productId),
        isPremium
          ? this.repos.catalog.listPriceHistory(productId)
          : Promise.resolve([]),
        this.repos.catalog.listSectionsByVendor(vendor.id),
        isPremium
          ? this.listNearbySameSku(row.product, options)
          : Promise.resolve([]),
      ]);
    const section = sections.find((s) => s.id === row.product.catalogSectionId);

    return serializeProductDetail({
      product: row.product,
      inventory: row.inventory,
      vendor,
      highlights,
      priceHistory,
      nearbySellers,
      sectionName: section?.name,
    });
  }

  private async listNearbySameSku(
    product: { id: string; masterProductId: string | null },
    options: { lat?: number; lng?: number; radiusMeters?: number },
  ) {
    if (!product.masterProductId || options.lat == null || options.lng == null) {
      return [];
    }
    const radiusMeters = options.radiusMeters ?? PREMIUM_DEFAULT_RADIUS_METERS;
    const box = boundingBox(options.lat, options.lng, radiusMeters);
    const rows = await this.repos.catalog.listNearbySameSku({
      masterProductId: product.masterProductId,
      excludeProductId: product.id,
      ...box,
    });
    return rows
      .map((row) => ({
        productId: row.product.id,
        vendorId: row.vendor.id,
        vendorName: row.vendor.name,
        priceMinor: toMinorUnits(parseNumeric(row.product.price)),
        mrpMinor: toMinorUnits(parseNumeric(row.product.mrp)),
        distanceMeters: haversineDistanceMeters(
          options.lat!,
          options.lng!,
          Number(row.vendor.latitude),
          Number(row.vendor.longitude),
        ),
      }))
      .filter((row) => row.distanceMeters <= radiusMeters)
      .sort((a, b) => a.distanceMeters - b.distanceMeters);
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

    const productRows = await this.repos.catalog.findProductsWithInventory(
      items.map((item) => item.productId),
    );

    const resolvedItems = [];
    for (const item of items) {
      const row = productRows.get(item.productId);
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
