import type { inventory, products } from "../db/schema/index.js";
import type { Repositories } from "../repositories/index.js";
import type { NotificationDispatchService } from "./notification-dispatch.service.js";
import { vendorNeedsPreparation } from "../domain/order-state-machine.js";
import { badRequest, conflict, notFound } from "../utils/errors.js";
import { fromMinorUnits } from "../utils/money.js";
import {
  serializeCatalogSection,
  serializeProductSummary,
  serializeServiceSummary,
} from "../utils/serializers.js";

function slugify(value: string) {
  const slug = value
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 128);
  if (slug) return slug;
  // ponytail: ASCII slugify drops Indic names; hash keeps uniqueness until unicode slugs.
  let hash = 0;
  const normalized = value.toLowerCase().trim();
  for (let i = 0; i < normalized.length; i += 1) {
    hash = (hash * 31 + normalized.charCodeAt(i)) | 0;
  }
  return `c-${Math.abs(hash).toString(16)}`;
}

function normalizeProductPhotos(input: {
  imageUrl?: string;
  galleryImageUrls?: string[];
}): { imageUrl: string | null; galleryUrls: string[] | null } {
  const rawGallery =
    input.galleryImageUrls?.map((url) => url.trim()).filter(Boolean) ?? [];
  const primary = input.imageUrl?.trim();
  const merged = [...rawGallery];
  if (primary && !merged.includes(primary)) {
    merged.unshift(primary);
  }
  if (merged.length === 0 && primary) {
    merged.push(primary);
  }
  const galleryUrls = merged.slice(0, 5);
  if (galleryUrls.length === 0) {
    return { imageUrl: null, galleryUrls: null };
  }
  return { imageUrl: galleryUrls[0] ?? null, galleryUrls };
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

  private async defaultRequiresPreparation(vendor: {
    categoryId: string | null;
  }) {
    if (!vendor.categoryId) return true;
    const category = await this.repos.vendor.findCategoryById(vendor.categoryId);
    return vendorNeedsPreparation(category?.slug);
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
    const [rows, sections] = await Promise.all([
      this.repos.catalog.listProductsByVendor(vendor.id),
      this.repos.catalog.listSectionsByVendor(vendor.id),
    ]);
    const sectionNames = new Map(
      sections.map((section) => [section.id, section.name]),
    );
    return {
      data: rows.map((row) =>
        serializeProductSummary(row.product, {
          inventory: row.inventory,
          sectionName: row.product.catalogSectionId
            ? (sectionNames.get(row.product.catalogSectionId) ?? null)
            : null,
        }),
      ),
      sections: sections.map(serializeCatalogSection),
    };
  }

  async listCatalogSections(userId: string) {
    const vendor = await this.requireOwnedVendor(userId);
    const sections = await this.repos.catalog.listSectionsByVendor(vendor.id);
    return { data: sections.map(serializeCatalogSection) };
  }

  async createCatalogSection(
    userId: string,
    input: { name: string; imageUrl?: string | null },
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    const trimmed = input.name.trim();
    if (!trimmed) {
      throw badRequest("Category name is required");
    }
    const sectionId = await this.findOrCreateSection(vendor.id, trimmed, {
      imageUrl: input.imageUrl,
    });
    const sections = await this.repos.catalog.listSectionsByVendor(vendor.id);
    const section = sections.find((entry) => entry.id === sectionId);
    if (!section) {
      throw conflict("Category could not be created");
    }
    return serializeCatalogSection(section);
  }

  async updateCatalogSection(
    userId: string,
    sectionId: string,
    input: { name?: string; imageUrl?: string | null },
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    const section = await this.repos.catalog.findSectionForVendor(
      sectionId,
      vendor.id,
    );
    if (!section || !section.isActive) {
      throw notFound("Category not found");
    }
    const patch: {
      name?: string;
      slug?: string;
      imageUrl?: string | null;
    } = {};
    if (input.name !== undefined) {
      const trimmed = input.name.trim();
      if (!trimmed) {
        throw badRequest("Category name is required");
      }
      patch.name = trimmed;
      patch.slug = slugify(trimmed);
    }
    if (input.imageUrl !== undefined) {
      patch.imageUrl = input.imageUrl;
    }
    const updated = await this.repos.catalog.updateSection(
      sectionId,
      vendor.id,
      patch,
    );
    if (!updated) {
      throw notFound("Category not found");
    }
    return serializeCatalogSection(updated);
  }

  async reorderCatalogSections(userId: string, sectionIds: string[]) {
    const vendor = await this.requireOwnedVendor(userId);
    const sections = await this.repos.catalog.listSectionsByVendor(vendor.id);
    const activeIds = new Set(sections.map((entry) => entry.id));
    if (
      sectionIds.length !== activeIds.size ||
      !sectionIds.every((id) => activeIds.has(id))
    ) {
      throw badRequest("sectionIds must list every active catalog section once");
    }
    await this.repos.catalog.reorderSections(vendor.id, sectionIds);
    const next = await this.repos.catalog.listSectionsByVendor(vendor.id);
    return { data: next.map(serializeCatalogSection) };
  }

  async deleteCatalogSection(userId: string, sectionId: string) {
    const vendor = await this.requireOwnedVendor(userId);
    const section = await this.repos.catalog.findSectionForVendor(
      sectionId,
      vendor.id,
    );
    if (!section || !section.isActive) {
      throw notFound("Category not found");
    }
    await this.repos.catalog.deactivateSection(vendor.id, sectionId);
    return { success: true };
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
      galleryImageUrls?: string[];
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
      requiresPreparation?: boolean;
    },
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    if (vendor.vendorKind !== "SHOP") {
      throw badRequest("Products can only be added to shop vendors");
    }

    const photos = normalizeProductPhotos(input);

    let catalogSectionId = input.catalogSectionId ?? null;
    if (input.sectionName?.trim()) {
      catalogSectionId = await this.findOrCreateSection(
        vendor.id,
        input.sectionName.trim(),
      );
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
    const requiresPreparation =
      input.requiresPreparation ??
      (await this.defaultRequiresPreparation(vendor));

    const product = await this.repos.catalog.createProduct({
      vendorId: vendor.id,
      name: input.name.trim() || master?.name || "Untitled",
      price: fromMinorUnits(input.priceMinor),
      mrp: fromMinorUnits(input.mrpMinor),
      description: input.description ?? master?.description ?? null,
      subtitle: input.subtitle ?? master?.brand ?? null,
      imageUrl: photos.imageUrl ?? master?.imageUrl ?? null,
      galleryUrls: photos.galleryUrls,
      quantityLabel: input.quantityLabel ?? master?.quantityLabel ?? null,
      catalogSectionId,
      isVeg: input.isVeg ?? master?.isVeg ?? null,
      supportsPickup: input.supportsPickup,
      supportsDelivery: input.supportsDelivery,
      deliveryFee:
        input.deliveryFeeMinor != null
          ? fromMinorUnits(input.deliveryFeeMinor)
          : undefined,
      isAvailable: input.isAvailable,
      quantity: input.quantity,
      masterProductId: master?.id ?? null,
      needsReview: !master,
      requiresPreparation,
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
      galleryImageUrls?: string[];
      quantityLabel?: string;
      catalogSectionId?: string | null;
      sectionName?: string;
      isVeg?: boolean;
      supportsPickup?: boolean;
      supportsDelivery?: boolean;
      deliveryFeeMinor?: number;
      isAvailable?: boolean;
      masterProductId?: string | null;
      requiresPreparation?: boolean;
    },
  ) {
    const { vendor, product } = await this.requireProduct(userId, productId);

    const photos =
      input.imageUrl !== undefined || input.galleryImageUrls !== undefined
        ? normalizeProductPhotos({
            imageUrl: input.imageUrl ?? product.imageUrl ?? undefined,
            galleryImageUrls:
              input.galleryImageUrls ??
              product.galleryUrls ??
              (product.imageUrl ? [product.imageUrl] : undefined),
          })
        : null;

    let catalogSectionId = input.catalogSectionId;
    if (input.sectionName !== undefined) {
      const trimmed = input.sectionName.trim();
      catalogSectionId = trimmed
        ? await this.findOrCreateSection(vendor.id, trimmed)
        : null;
    } else if (catalogSectionId) {
      const sections = await this.repos.catalog.listSectionsByVendor(vendor.id);
      if (!sections.some((section) => section.id === catalogSectionId)) {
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
      ...(photos
        ? { imageUrl: photos.imageUrl, galleryUrls: photos.galleryUrls }
        : input.imageUrl !== undefined
          ? { imageUrl: input.imageUrl }
          : {}),
      ...(input.quantityLabel !== undefined
        ? { quantityLabel: input.quantityLabel }
        : {}),
      ...(catalogSectionId !== undefined ? { catalogSectionId } : {}),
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
      ...(input.requiresPreparation !== undefined
        ? { requiresPreparation: input.requiresPreparation }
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

  private async findOrCreateSection(
    vendorId: string,
    name: string,
    options?: { imageUrl?: string | null },
  ) {
    const slug = slugify(name);
    const existing = await this.repos.catalog.findSectionByVendorSlug(
      vendorId,
      slug,
    );
    if (existing) {
      if (!existing.isActive) {
        await this.repos.catalog.setSectionActive(existing.id, true);
      }
      if (options?.imageUrl) {
        await this.repos.catalog.updateSection(existing.id, vendorId, {
          imageUrl: options.imageUrl,
        });
      }
      return existing.id;
    }
    const sortOrder =
      (await this.repos.catalog.maxSectionSortOrder(vendorId)) + 1;
    const section = await this.repos.catalog.createSection({
      vendorId,
      name,
      slug,
      imageUrl: options?.imageUrl ?? null,
      sortOrder,
    });
    return section.id;
  }

  async listServices(userId: string) {
    const vendor = await this.requireOwnedVendor(userId);
    const rows = await this.repos.catalog.listOwnedServicesByVendor(vendor.id);
    return { data: rows.map(serializeServiceSummary) };
  }

  async createService(
    userId: string,
    input: {
      name: string;
      priceMinor: number;
      description?: string;
      imageUrl?: string;
      durationMinutes?: number;
      catalogSectionId?: string;
      sectionName?: string;
      isAvailable?: boolean;
      masterProductId?: string;
    },
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    if (vendor.vendorKind !== "SERVICE_PROVIDER") {
      throw badRequest("Services can only be added to service vendors");
    }

    let catalogSectionId = input.catalogSectionId ?? null;
    if (input.sectionName?.trim()) {
      catalogSectionId = await this.findOrCreateSection(
        vendor.id,
        input.sectionName.trim(),
      );
    }

    const master = await this.resolveMasterProduct(input.masterProductId);
    const service = await this.repos.catalog.createService({
      vendorId: vendor.id,
      name: input.name.trim() || master?.name || "Untitled",
      price: fromMinorUnits(input.priceMinor),
      description: input.description ?? master?.description ?? null,
      imageUrl: input.imageUrl ?? master?.imageUrl ?? null,
      durationMinutes: input.durationMinutes ?? null,
      catalogSectionId,
      isAvailable: input.isAvailable,
      needsReview: !master,
    });
    return serializeServiceSummary(service);
  }

  async updateService(
    userId: string,
    serviceId: string,
    input: {
      name?: string;
      priceMinor?: number;
      description?: string;
      imageUrl?: string;
      durationMinutes?: number | null;
      catalogSectionId?: string | null;
      isAvailable?: boolean;
    },
  ) {
    const vendor = await this.requireOwnedVendor(userId);
    const existing = await this.repos.catalog.findServiceForVendor(
      serviceId,
      vendor.id,
    );
    if (!existing || !existing.isActive) {
      throw notFound("Service not found");
    }
    const updated = await this.repos.catalog.updateService(serviceId, {
      ...(input.name !== undefined ? { name: input.name.trim() } : {}),
      ...(input.priceMinor !== undefined
        ? { price: fromMinorUnits(input.priceMinor) }
        : {}),
      ...(input.description !== undefined
        ? { description: input.description }
        : {}),
      ...(input.imageUrl !== undefined ? { imageUrl: input.imageUrl } : {}),
      ...(input.durationMinutes !== undefined
        ? { durationMinutes: input.durationMinutes }
        : {}),
      ...(input.catalogSectionId !== undefined
        ? { catalogSectionId: input.catalogSectionId }
        : {}),
      ...(input.isAvailable !== undefined
        ? { isAvailable: input.isAvailable }
        : {}),
    });
    if (!updated) throw notFound("Service not found");
    return serializeServiceSummary(updated);
  }
}
