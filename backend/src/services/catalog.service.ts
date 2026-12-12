import type { Repositories } from "../repositories/index.js";
import { forbidden, notFound } from "../utils/errors.js";
import { isVendorOpenForCustomersNow } from "../utils/operating-hours.js";
import { parseNumeric, toMinorUnits } from "../utils/money.js";
import {
  serializeCatalogSection,
  serializeProductCatalogItem,
  serializeProductDetail,
  serializeServiceSummary,
  serializeVendorDetail,
} from "../utils/serializers.js";

type PaginationInput = {
  limit?: number;
  cursor?: string;
  sectionId?: string;
};

export class CatalogService {
  constructor(private readonly repos: Repositories) {}

  private async requireVerifiedVendor(vendorId: string) {
    const vendor = await this.repos.vendor.findVerifiedById(vendorId);
    if (!vendor) {
      throw notFound("Vendor not found");
    }
    return vendor;
  }

  private assertShopVendor(vendorKind: string) {
    if (vendorKind !== "SHOP") {
      throw forbidden("This vendor does not offer a product catalogue");
    }
  }

  private assertServiceProviderVendor(vendorKind: string) {
    if (vendorKind !== "SERVICE_PROVIDER") {
      throw forbidden("This vendor does not offer services");
    }
  }

  async getStorefront(vendorId: string, lat?: number, lng?: number) {
    const vendor = await this.requireVerifiedVendor(vendorId);
    const [categories, hours, sections, productRows] = await Promise.all([
      this.repos.vendor.listCategories(),
      this.repos.vendor.getOperatingHours(vendorId),
      this.repos.catalog.listSectionsByVendor(vendorId),
      vendor.vendorKind === "SHOP"
        ? this.repos.catalog.listProductsByVendor(vendorId)
        : Promise.resolve([]),
    ]);
    const categoryName = categories.find((c) => c.id === vendor.categoryId)?.name;
    const hasVegProducts = productRows.some((row) => row.product.isVeg === true);

    const operatingHours = hours.map((row) => ({
      dayOfWeek: row.dayOfWeek,
      opensAt: row.opensAt,
      closesAt: row.closesAt,
      isClosed: row.isClosed,
    }));

    return {
      vendor: serializeVendorDetail(vendor, {
        lat,
        lng,
        categoryName,
        isOpenNow: isVendorOpenForCustomersNow(
          vendor.operationalStatus,
          operatingHours,
          { openTime: vendor.openTime, closeTime: vendor.closeTime },
        ),
        operatingHours,
      }),
      vendorKind: vendor.vendorKind,
      sections: sections.map(serializeCatalogSection),
      freeDeliveryMinMinor: toMinorUnits(
        parseNumeric(vendor.deliveryFee) > 0 ? 149 : 149,
      ),
      showVegFilter: hasVegProducts,
    };
  }

  async getCatalogue(vendorId: string, input: PaginationInput = {}) {
    const vendor = await this.requireVerifiedVendor(vendorId);
    this.assertShopVendor(vendor.vendorKind);

    const limit = input.limit ?? 50;
    const offset = input.cursor ? Number.parseInt(input.cursor, 10) || 0 : 0;

    const [sections, availableRows] = await Promise.all([
      this.repos.catalog.listSectionsByVendor(vendorId),
      this.repos.catalog.listAvailableProductsByVendor(vendorId),
    ]);
    if (
      input.sectionId &&
      !sections.some((section) => section.id === input.sectionId)
    ) {
      throw notFound("Section not found");
    }

    let productRows = availableRows;
    if (input.sectionId) {
      productRows = productRows.filter(
        (row) => row.product.catalogSectionId === input.sectionId,
      );
    }

    const sectionMap = new Map(
      sections.map((section) => [
        section.id,
        {
          ...serializeCatalogSection(section),
          products: [] as ReturnType<typeof serializeProductCatalogItem>[],
        },
      ]),
    );

    const unsectioned: ReturnType<typeof serializeProductCatalogItem>[] = [];

    for (const row of productRows) {
      const item = serializeProductCatalogItem(row.product, row.inventory);
      if (row.product.catalogSectionId) {
        const bucket = sectionMap.get(row.product.catalogSectionId);
        if (bucket) {
          bucket.products.push(item);
          continue;
        }
      }
      unsectioned.push(item);
    }

    let groupedSections = [...sectionMap.values()].filter(
      (section) => section.products.length > 0,
    );
    if (input.sectionId) {
      groupedSections = groupedSections.filter(
        (section) => section.id === input.sectionId,
      );
    }

    const flatProducts = input.sectionId
      ? groupedSections.flatMap((section) => section.products)
      : [
          ...groupedSections.flatMap((section) => section.products),
          ...unsectioned,
        ];
    const page = flatProducts.slice(offset, offset + limit);
    const nextOffset = offset + page.length;
    const nextCursor =
      nextOffset < flatProducts.length ? String(nextOffset) : undefined;

    return {
      sections: groupedSections,
      unsectionedProducts: unsectioned,
      products: page,
      nextCursor,
      total: flatProducts.length,
    };
  }

  async getVendorServices(vendorId: string, input: PaginationInput = {}) {
    const vendor = await this.requireVerifiedVendor(vendorId);
    this.assertServiceProviderVendor(vendor.vendorKind);

    const limit = input.limit ?? 50;
    const offset = input.cursor ? Number.parseInt(input.cursor, 10) || 0 : 0;

    const [sections, availableRows] = await Promise.all([
      this.repos.catalog.listSectionsByVendor(vendorId),
      this.repos.catalog.listAvailableProductsByVendor(vendorId),
    ]);
    if (
      input.sectionId &&
      !sections.some((section) => section.id === input.sectionId)
    ) {
      throw notFound("Section not found");
    }

    let serviceRows = await this.repos.catalog.listServicesByVendor(vendorId);
    if (input.sectionId) {
      serviceRows = serviceRows.filter(
        (service) => service.catalogSectionId === input.sectionId,
      );
    }

    const sectionMap = new Map(
      sections.map((section) => [
        section.id,
        {
          ...serializeCatalogSection(section),
          services: [] as ReturnType<typeof serializeServiceSummary>[],
        },
      ]),
    );

    const unsectioned: ReturnType<typeof serializeServiceSummary>[] = [];

    for (const service of serviceRows) {
      const item = serializeServiceSummary(service);
      if (service.catalogSectionId) {
        const bucket = sectionMap.get(service.catalogSectionId);
        if (bucket) {
          bucket.services.push(item);
          continue;
        }
      }
      unsectioned.push(item);
    }

    let groupedSections = [...sectionMap.values()].filter(
      (section) => section.services.length > 0,
    );
    if (input.sectionId) {
      groupedSections = groupedSections.filter(
        (section) => section.id === input.sectionId,
      );
    }

    const flatServices = input.sectionId
      ? groupedSections.flatMap((section) => section.services)
      : [
          ...groupedSections.flatMap((section) => section.services),
          ...unsectioned,
        ];
    const page = flatServices.slice(offset, offset + limit);
    const nextOffset = offset + page.length;
    const nextCursor =
      nextOffset < flatServices.length ? String(nextOffset) : undefined;

    return {
      sections: groupedSections,
      unsectionedServices: unsectioned,
      services: page,
      nextCursor,
      total: flatServices.length,
    };
  }

  async getProduct(productId: string) {
    const row = await this.repos.catalog.findProductWithInventory(productId);
    if (!row || !row.product.isActive) {
      throw notFound("Product not found");
    }

    const vendor = await this.repos.vendor.findVerifiedById(row.product.vendorId);
    if (!vendor) {
      throw notFound("Product not found");
    }
    this.assertShopVendor(vendor.vendorKind);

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
