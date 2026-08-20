import type { Repositories } from "../repositories/index.js";
import { haversineDistanceMeters } from "../utils/geo.js";
import {
  serializeProductSummary,
  serializeVendorDetail,
  serializeVendorSummary,
} from "../utils/serializers.js";
import { notFound } from "../utils/errors.js";

export class DiscoveryService {
  constructor(private readonly repos: Repositories) {}

  async discover(input: {
    lat: number;
    lng: number;
    radiusMeters: number;
    query?: string;
    category?: string;
    openNow?: boolean;
    minRating?: number;
    limit: number;
  }) {
    const vendors = await this.repos.vendor.listAll();
    const categories = await this.repos.vendor.listCategories();
    const categoryById = new Map(categories.map((c) => [c.id, c.name]));
    const categoryBySlug = new Map(categories.map((c) => [c.slug, c.id]));

    let filtered = vendors
      .map((vendor) => {
        const distanceMeters = haversineDistanceMeters(
          input.lat,
          input.lng,
          Number(vendor.latitude),
          Number(vendor.longitude),
        );
        return { vendor, distanceMeters };
      })
      .filter((entry) => entry.distanceMeters <= input.radiusMeters);

    if (input.openNow) {
      filtered = filtered.filter(
        (entry) => entry.vendor.operationalStatus === "OPEN",
      );
    }

    if (input.minRating != null) {
      filtered = filtered.filter(
        (entry) => Number(entry.vendor.ratingAverage) >= input.minRating!,
      );
    }

    if (input.category) {
      const categoryId =
        categoryBySlug.get(input.category) ?? input.category;
      filtered = filtered.filter(
        (entry) => entry.vendor.categoryId === categoryId,
      );
    }

    if (input.query) {
      const q = input.query.toLowerCase();
      filtered = filtered.filter(
        (entry) =>
          entry.vendor.name.toLowerCase().includes(q) ||
          entry.vendor.locality?.toLowerCase().includes(q),
      );
    }

    filtered.sort((a, b) => {
      if (a.vendor.isSponsored !== b.vendor.isSponsored) {
        return a.vendor.isSponsored ? -1 : 1;
      }
      return a.distanceMeters - b.distanceMeters;
    });

    const sponsored = filtered
      .filter((e) => e.vendor.isSponsored)
      .slice(0, 3)
      .map((entry) =>
        serializeVendorSummary(entry.vendor, {
          lat: input.lat,
          lng: input.lng,
          categoryName: entry.vendor.categoryId
            ? categoryById.get(entry.vendor.categoryId)
            : undefined,
        }),
      );

    const results = filtered.slice(0, input.limit).map((entry) =>
      serializeVendorSummary(entry.vendor, {
        lat: input.lat,
        lng: input.lng,
        categoryName: entry.vendor.categoryId
          ? categoryById.get(entry.vendor.categoryId)
          : undefined,
      }),
    );

    return { sponsored, vendors: results };
  }

  async getVendor(vendorId: string, lat?: number, lng?: number) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) throw notFound("Vendor not found");

    const categories = await this.repos.vendor.listCategories();
    const categoryName = categories.find((c) => c.id === vendor.categoryId)?.name;

    return serializeVendorDetail(vendor, {
      lat,
      lng,
      categoryName,
    });
  }

  async getVendorByCode(nazdikwalaId: string, lat?: number, lng?: number) {
    const vendor = await this.repos.vendor.findByNazdikwalaId(nazdikwalaId);
    if (!vendor) throw notFound("Vendor not found");
    return this.getVendor(vendor.id, lat, lng);
  }

  async getVendorProducts(vendorId: string) {
    const vendor = await this.repos.vendor.findById(vendorId);
    if (!vendor) throw notFound("Vendor not found");

    const products = await this.repos.product.listByVendor(vendorId);
    return products.map(serializeProductSummary);
  }

  async search(query: string, limit = 20) {
    const rows = await this.repos.vendor.searchProducts(query, limit);
    return rows.map((row) => ({
      product: serializeProductSummary(row.product),
      vendor: {
        id: row.vendor.id,
        name: row.vendor.name,
        locality: row.vendor.locality,
        rating: Number(row.vendor.ratingAverage),
      },
    }));
  }

  async listCategories() {
    const categories = await this.repos.vendor.listCategories();
    return categories.map((category) => ({
      id: category.id,
      name: category.name,
      slug: category.slug,
      description: category.description,
      icon: category.icon,
      imageUrl: category.imageUrl,
      parentId: category.parentId,
    }));
  }
}
