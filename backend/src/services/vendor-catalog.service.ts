import type { inventory, products } from "../db/schema/index.js";
import type { Repositories } from "../repositories/index.js";
import type { NotificationDispatchService } from "./notification-dispatch.service.js";
import { badRequest, conflict, notFound } from "../utils/errors.js";
import { fromMinorUnits } from "../utils/money.js";
import { serializeProductSummary } from "../utils/serializers.js";

function slugify(value: string) {
  return value
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 128);
}

export class VendorCatalogService {
  constructor(
    private readonly repos: Repositories,
    private readonly notify?: NotificationDispatchService,
  ) {}

  private async requireOwnedVendor(userId: string) {
    const vendor = await this.repos.vendor.findByOwnerUserId(userId);
    if (!vendor) {
      throw notFound("Vendor profile not found");
    }
    return vendor;
  }

  private async requireProduct(userId: string, productId: string) {
    const vendor = await this.requireOwnedVendor(userId);
    const row = await this.repos.catalog.findProductForVendor(
      productId,
      vendor.id,
    );
    if (!row || !row.product.isActive) {
      throw notFound("Product not found");
    }
    return { vendor, ...row };
  }

  private serializeProductRow(row: {
    product: typeof products.$inferSelect;
    inventory: typeof inventory.$inferSelect | null;
  }) {
    return serializeProductSummary(row.product, {
      inventory: row.inventory,
    });
  }

  async listProducts(userId: string) {
    const vendor = await this.requireOwnedVendor(userId);
    const rows = await this.repos.catalog.listProductsByVendor(vendor.id);
    return {
      data: rows.map((row) =>
        serializeProductSummary(row.product, { inventory: row.inventory }),
      ),
    };
  }

  async createProduct(
    userId: string,
    input: {
      name: string;
      priceMinor: number;
      mrpMinor: number;
      description?: string;
      subtitle?: string;
      imageUrl?: string;
      quantityLabel?: string;
      catalogSectionId?: string;
      sectionName?: string;
      isVeg?: boolean;
      supportsPickup?: boolean;
      supportsDelivery?: boolean;
      deliveryFeeMinor?: number;
      isAvailable?: boolean;
      quantity?: number;
      masterProductId?: string;
    },
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    if (vendor.vendorKind !== "SHOP") {
      throw badRequest("Products can only be added to shop vendors");
    }

    let catalogSectionId = input.catalogSectionId ?? null;
    if (input.sectionName?.trim()) {
      const section = await this.repos.catalog.createSection({
        vendorId: vendor.id,
        name: input.sectionName.trim(),
        slug: slugify(input.sectionName),
      });
      catalogSectionId = section.id;
    } else if (catalogSectionId) {
      const sections = await this.repos.catalog.listSectionsByVendor(vendor.id);
      if (!sections.some((section) => section.id === catalogSectionId)) {
        throw badRequest("Invalid catalogSectionId");
      }
    }

    if (input.mrpMinor < input.priceMinor) {
      throw badRequest("MRP cannot be less than price");
    }

    const master = await this.resolveMasterProduct(input.masterProductId);

    const product = await this.repos.catalog.createProduct({
      vendorId: vendor.id,
      name: input.name.trim() || master?.name || "Untitled",
      price: fromMinorUnits(input.priceMinor),
      mrp: fromMinorUnits(input.mrpMinor),
      description: input.description ?? master?.description ?? null,
      subtitle: input.subtitle ?? master?.brand ?? null,
      imageUrl: input.imageUrl ?? master?.imageUrl ?? null,
      quantityLabel: input.quantityLabel ?? null,
      catalogSectionId,
      isVeg: input.isVeg ?? null,
      supportsPickup: input.supportsPickup,
      supportsDelivery: input.supportsDelivery,
      deliveryFee:
        input.deliveryFeeMinor != null
          ? fromMinorUnits(input.deliveryFeeMinor)
          : undefined,
      isAvailable: input.isAvailable,
      quantity: input.quantity,
      masterProductId: master?.id ?? null,
    });

    const row = await this.repos.catalog.findProductForVendor(
      product.id,
      vendor.id,
    );

    return this.serializeProductRow(row!);
  }

  async updateProduct(
    userId: string,
    productId: string,
    input: {
      name?: string;
      priceMinor?: number;
      mrpMinor?: number;
      description?: string;
      subtitle?: string;
      imageUrl?: string;
      quantityLabel?: string;
      catalogSectionId?: string | null;
      isVeg?: boolean;
      supportsPickup?: boolean;
      supportsDelivery?: boolean;
      deliveryFeeMinor?: number;
      isAvailable?: boolean;
      masterProductId?: string | null;
    },
  ) {
    const { vendor, product } = await this.requireProduct(userId, productId);

    if (input.catalogSectionId) {
      const sections = await this.repos.catalog.listSectionsByVendor(vendor.id);
      if (!sections.some((section) => section.id === input.catalogSectionId)) {
        throw badRequest("Invalid catalogSectionId");
      }
    }

    const nextPriceMinor =
      input.priceMinor ?? Math.round(Number(product.price) * 100);
    const nextMrpMinor = input.mrpMinor ?? Math.round(Number(product.mrp) * 100);
    if (nextMrpMinor < nextPriceMinor) {
      throw badRequest("MRP cannot be less than price");
    }

    const master = await this.resolveMasterProduct(
      input.masterProductId ?? undefined,
      input.masterProductId === null,
    );

    const updated = await this.repos.catalog.updateProduct(productId, {
      ...(input.name !== undefined ? { name: input.name.trim() } : {}),
      ...(input.priceMinor !== undefined
        ? { price: fromMinorUnits(input.priceMinor) }
        : {}),
      ...(input.mrpMinor !== undefined
        ? { mrp: fromMinorUnits(input.mrpMinor) }
        : {}),
      ...(input.description !== undefined
        ? { description: input.description }
        : {}),
      ...(input.subtitle !== undefined ? { subtitle: input.subtitle } : {}),
      ...(input.imageUrl !== undefined ? { imageUrl: input.imageUrl } : {}),
      ...(input.quantityLabel !== undefined
        ? { quantityLabel: input.quantityLabel }
        : {}),
      ...(input.catalogSectionId !== undefined
        ? { catalogSectionId: input.catalogSectionId }
        : {}),
      ...(input.isVeg !== undefined ? { isVeg: input.isVeg } : {}),
      ...(input.supportsPickup !== undefined
        ? { supportsPickup: input.supportsPickup }
        : {}),
      ...(input.supportsDelivery !== undefined
        ? { supportsDelivery: input.supportsDelivery }
        : {}),
      ...(input.deliveryFeeMinor !== undefined
        ? { deliveryFee: fromMinorUnits(input.deliveryFeeMinor) }
        : {}),
      ...(input.isAvailable !== undefined
        ? { isAvailable: input.isAvailable }
        : {}),
      ...(input.masterProductId !== undefined
        ? { masterProductId: master?.id ?? null }
        : {}),
    });

    if (!updated) {
      throw notFound("Product not found");
    }

    const row = await this.repos.catalog.findProductForVendor(
      productId,
      vendor.id,
    );
    return this.serializeProductRow(row!);
  }

  async updateAvailability(
    userId: string,
    productId: string,
    isAvailable: boolean,
  ) {
    const { vendor } = await this.requireProduct(userId, productId);
    const updated = await this.repos.catalog.updateProduct(productId, {
      isAvailable,
    });
    if (!updated) {
      throw notFound("Product not found");
    }

    const row = await this.repos.catalog.findProductForVendor(
      productId,
      vendor.id,
    );
    return this.serializeProductRow(row!);
  }

  async updateInventory(
    userId: string,
    productId: string,
    input: {
      quantity?: number;
      isAvailable?: boolean;
    },
  ) {
    const { vendor } = await this.requireProduct(userId, productId);

    await this.repos.catalog.updateInventory(productId, input);

    const row = await this.repos.catalog.findProductForVendor(
      productId,
      vendor.id,
    );

    if (input.isAvailable === true || (input.quantity ?? 0) > 0) {
      const requesters =
        await this.repos.catalog.listRestockRequesters(productId);
      for (const requester of requesters) {
        await this.notify?.notify({
          userId: requester.userId,
          type: "RESTOCK",
          title: "Back in stock",
          body: `${row?.product.name ?? "An item you requested"} is available again.`,
          data: { productId, vendorId: vendor.id },
        });
      }
      if (requesters.length > 0) {
        await this.repos.catalog.fulfillRestockRequests(productId);
      }
    }

    return this.serializeProductRow(row!);
  }

  async bulkUpdateAvailability(
    userId: string,
    input: {
      catalogSectionId?: string;
      categoryId?: string;
      isAvailable: boolean;
    },
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    const updatedCount = await this.repos.catalog.bulkUpdateAvailability({
      vendorId: vendor.id,
      catalogSectionId: input.catalogSectionId,
      categoryId: input.categoryId,
      isAvailable: input.isAvailable,
    });
    return { updatedCount };
  }

  async deleteProduct(userId: string, productId: string) {
    await this.requireProduct(userId, productId);
    const deleted = await this.repos.catalog.softDeleteProduct(productId);
    if (!deleted) {
      throw conflict("Product could not be deleted");
    }
    return { success: true };
  }

  private async resolveMasterProduct(
    masterProductId?: string,
    clear = false,
  ) {
    if (clear) {
      return null;
    }
    if (!masterProductId) {
      return undefined;
    }
    const master = await this.repos.masterCatalog.findById(masterProductId);
    if (!master || !master.isActive) {
      throw badRequest("Master product not found");
    }
    return master;
  }
}
