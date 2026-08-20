import { eq } from "drizzle-orm";
import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";

import {
  catalogSections,
  categories,
  coupons,
  inventory,
  jobs,
  productHighlights,
  productPriceHistory,
  products,
  services,
  vendorOperatingHours,
  vendorPaymentProfiles,
  vendors,
} from "./schema/index.js";
import { PLATFORM_CATEGORIES } from "./seed/platform-categories.js";

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) {
  console.error("DATABASE_URL is required");
  process.exit(1);
}

const client = postgres(databaseUrl, { max: 1 });
const db = drizzle(client);

const BHOPAL_LAT = 23.2599;
const BHOPAL_LNG = 77.4126;

function defaultWeekHours(opensAt: string, closesAt: string) {
  return Array.from({ length: 7 }, (_, dayOfWeek) => ({
    dayOfWeek,
    opensAt,
    closesAt,
    isClosed: false,
  }));
}

async function seedOperatingHours(
  vendorId: string,
  hours: ReturnType<typeof defaultWeekHours>,
) {
  for (const hour of hours) {
    await db
      .insert(vendorOperatingHours)
      .values({ vendorId, ...hour })
      .onConflictDoNothing();
  }
}

async function seed() {
  console.info("Seeding development data...");

  await db
    .insert(categories)
    .values(
      PLATFORM_CATEGORIES.map((category) => ({
        name: category.name,
        slug: category.slug,
        vendorKind: category.vendorKind,
        icon: category.icon,
        imageUrl: category.imageUrl,
      })),
    )
    .onConflictDoNothing();

  const allCategories = await db.select().from(categories);
  const categoryBySlug = Object.fromEntries(
    allCategories.map((category) => [category.slug, category.id]),
  );

  const vendorSeed = [
    {
      name: "Smart Bazaar",
      uniqueNazdikwalaId: "NW-SB-1042",
      categorySlug: "grocery-kirana",
      vendorKind: "SHOP" as const,
      locality: "MP Nagar",
      ratingAverage: "4.50",
      ratingCount: 320,
      completedOrdersCount: 1840,
      latitude: String(BHOPAL_LAT + 0.001),
      longitude: String(BHOPAL_LNG + 0.001),
      imageUrl:
        "https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=500&q=80",
      coverImageUrl:
        "https://images.unsplash.com/photo-1607083206869-4c7672e72a8a?w=800&q=80",
      offerLabel: "10% OFF · Free Delivery",
      openTime: "9:00 AM",
      closeTime: "10:00 PM",
      hours24: { opensAt: "09:00", closesAt: "22:00" },
      isSponsored: true,
      verificationStatus: "VERIFIED" as const,
      deliveryFee: "0.00",
    },
    {
      name: "Fresh Mart",
      uniqueNazdikwalaId: "NW-FM-2108",
      categorySlug: "grocery-kirana",
      vendorKind: "SHOP" as const,
      locality: "New Market",
      ratingAverage: "4.40",
      ratingCount: 210,
      completedOrdersCount: 960,
      latitude: String(BHOPAL_LAT + 0.002),
      longitude: String(BHOPAL_LNG + 0.002),
      imageUrl:
        "https://images.unsplash.com/photo-1578916171728-46686e7418d8?w=500&q=80",
      coverImageUrl:
        "https://images.unsplash.com/photo-1542838132-92c53300491e?w=800&q=80",
      offerLabel: "15% OFF · Same Day",
      openTime: "8:00 AM",
      closeTime: "9:30 PM",
      hours24: { opensAt: "08:00", closesAt: "21:30" },
      isSponsored: true,
      verificationStatus: "VERIFIED" as const,
      deliveryFee: "29.00",
    },
    {
      name: "Shiv Electronics",
      uniqueNazdikwalaId: "NW-SE-3310",
      categorySlug: "electronics-mobiles",
      vendorKind: "SHOP" as const,
      locality: "MP Nagar",
      ratingAverage: "4.60",
      ratingCount: 512,
      completedOrdersCount: 2470,
      latitude: String(BHOPAL_LAT + 0.0005),
      longitude: String(BHOPAL_LNG + 0.0008),
      imageUrl:
        "https://images.unsplash.com/photo-1601529350150-fdfaa3d46974?w=400&q=80",
      verificationStatus: "VERIFIED" as const,
      deliveryFee: "49.00",
      hours24: { opensAt: "10:00", closesAt: "22:30" },
    },
    {
      name: "City Pharmacy",
      uniqueNazdikwalaId: "NW-CP-0901",
      categorySlug: "pharmacy-chemist",
      vendorKind: "SHOP" as const,
      locality: "TT Nagar",
      ratingAverage: "4.50",
      ratingCount: 340,
      completedOrdersCount: 3120,
      latitude: String(BHOPAL_LAT - 0.001),
      longitude: String(BHOPAL_LNG + 0.0015),
      imageUrl:
        "https://images.unsplash.com/photo-1587854692152-cf660aba24e3?w=400&q=80",
      verificationStatus: "VERIFIED" as const,
      deliveryFee: "19.00",
      hours24: { opensAt: "08:00", closesAt: "22:00" },
    },
    {
      name: "Punjabi Dhaba",
      uniqueNazdikwalaId: "NW-PD-4412",
      categorySlug: "restaurant-food",
      vendorKind: "SHOP" as const,
      locality: "New Market",
      ratingAverage: "4.50",
      ratingCount: 1200,
      completedOrdersCount: 5280,
      latitude: String(BHOPAL_LAT + 0.003),
      longitude: String(BHOPAL_LNG - 0.002),
      imageUrl:
        "https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=400&q=80",
      offerLabel: "15% OFF up to ₹100",
      supportsBooking: true,
      verificationStatus: "VERIFIED" as const,
      deliveryFee: "39.00",
      paymentFlow: "DIRECT_UPI" as const,
      upiId: "punjabidhaba@upi",
      hours24: { opensAt: "11:00", closesAt: "23:00" },
    },
    {
      name: "Style Studio",
      uniqueNazdikwalaId: "NW-SS-7721",
      categorySlug: "salons-grooming",
      vendorKind: "SERVICE_PROVIDER" as const,
      locality: "Arera Colony",
      ratingAverage: "4.60",
      ratingCount: 860,
      completedOrdersCount: 1420,
      latitude: String(BHOPAL_LAT - 0.002),
      longitude: String(BHOPAL_LNG - 0.001),
      verificationStatus: "VERIFIED" as const,
      supportsDelivery: false,
      deliveryFee: "0.00",
      hours24: { opensAt: "10:00", closesAt: "20:00" },
    },
    {
      name: "Midnight Kitchen",
      uniqueNazdikwalaId: "NW-MK-9901",
      categorySlug: "restaurant-food",
      vendorKind: "SHOP" as const,
      locality: "MP Nagar",
      ratingAverage: "4.30",
      ratingCount: 180,
      completedOrdersCount: 640,
      latitude: String(BHOPAL_LAT + 0.0015),
      longitude: String(BHOPAL_LNG - 0.001),
      imageUrl:
        "https://images.unsplash.com/photo-1555396273-367ea4eb4db5?w=400&q=80",
      offerLabel: "Late night bites",
      isLateNight: true,
      verificationStatus: "VERIFIED" as const,
      deliveryFee: "49.00",
      openTime: "6:00 PM",
      closeTime: "2:00 AM",
      hours24: { opensAt: "18:00", closesAt: "02:00" },
    },
    {
      name: "Pending Grocery",
      uniqueNazdikwalaId: "NW-PG-0001",
      categorySlug: "grocery-kirana",
      vendorKind: "SHOP" as const,
      locality: "Hidden",
      ratingAverage: "0.00",
      ratingCount: 0,
      completedOrdersCount: 0,
      latitude: String(BHOPAL_LAT),
      longitude: String(BHOPAL_LNG),
      verificationStatus: "PENDING" as const,
      deliveryFee: "0.00",
      hours24: { opensAt: "09:00", closesAt: "21:00" },
    },
  ];

  const vendorIds: Record<string, string> = {};

  for (const v of vendorSeed) {
    const rows = await db
      .insert(vendors)
      .values({
        name: v.name,
        uniqueNazdikwalaId: v.uniqueNazdikwalaId,
        categoryId: categoryBySlug[v.categorySlug],
        vendorKind: v.vendorKind,
        locality: v.locality,
        city: "Bhopal",
        state: "Madhya Pradesh",
        ratingAverage: v.ratingAverage,
        ratingCount: v.ratingCount,
        completedOrdersCount: v.completedOrdersCount,
        latitude: v.latitude,
        longitude: v.longitude,
        imageUrl: v.imageUrl,
        coverImageUrl: v.coverImageUrl,
        offerLabel: v.offerLabel,
        openTime: v.openTime ?? "10:00 AM",
        closeTime: v.closeTime ?? "10:00 PM",
        isLateNight: v.isLateNight ?? false,
        isSponsored: v.isSponsored ?? false,
        supportsBooking: v.supportsBooking ?? false,
        supportsDelivery: v.supportsDelivery ?? true,
        verificationStatus: v.verificationStatus,
        operationalStatus: "OPEN",
        deliveryFee: v.deliveryFee ?? "29.00",
        fastDeliverySurcharge: "20.00",
        supportsFastDelivery: true,
        about: `${v.name} — trusted local shop on Nazdikwala.`,
      })
      .onConflictDoNothing()
      .returning();

    const vendor = rows[0];
    if (vendor) {
      vendorIds[v.uniqueNazdikwalaId] = vendor.id;
      await seedOperatingHours(
        vendor.id,
        defaultWeekHours(v.hours24.opensAt, v.hours24.closesAt),
      );
      await db
        .insert(vendorPaymentProfiles)
        .values({
          vendorId: vendor.id,
          paymentFlow: v.paymentFlow ?? "RAZORPAY",
          upiId: v.upiId,
          isVerified: true,
        })
        .onConflictDoNothing();
    }
  }

  const existingVendors = await db.select().from(vendors);
  for (const vendor of existingVendors) {
    vendorIds[vendor.uniqueNazdikwalaId] = vendor.id;
  }

  const smartBazaarId = vendorIds["NW-SB-1042"];
  const freshMartId = vendorIds["NW-FM-2108"];
  const shivElectronicsId = vendorIds["NW-SE-3310"];
  const punjabiDhabaId = vendorIds["NW-PD-4412"];

  if (smartBazaarId) {
    const productRows = await db
      .insert(products)
      .values([
        {
          vendorId: smartBazaarId,
          categoryId: categoryBySlug["grocery-kirana"],
          name: "Amul Taaza Milk",
          subtitle: "500 ml",
          quantityLabel: "500 ml",
          price: "27.00",
          mrp: "30.00",
          imageUrl:
            "https://images.unsplash.com/photo-1563636619-e9143d79751b?w=400&q=80",
          supportsPickup: true,
          supportsDelivery: true,
          deliveryFee: "0.00",
          ratingAverage: "4.50",
          reviewCount: 128,
        },
        {
          vendorId: smartBazaarId,
          categoryId: categoryBySlug["grocery-kirana"],
          name: "Maggi 2-Minute Noodles",
          subtitle: "70 g",
          quantityLabel: "70 g",
          price: "14.00",
          mrp: "16.00",
          imageUrl:
            "https://images.unsplash.com/photo-1626804475297-41608ea09aeb?w=400&q=80",
          supportsPickup: true,
          supportsDelivery: true,
          deliveryFee: "0.00",
          ratingAverage: "4.70",
          reviewCount: 890,
        },
        {
          vendorId: smartBazaarId,
          categoryId: categoryBySlug["grocery-kirana"],
          name: "Britannia Good Day Cookies",
          subtitle: "200 g",
          quantityLabel: "200 g",
          price: "35.00",
          mrp: "40.00",
          imageUrl:
            "https://images.unsplash.com/photo-1558961363-fa8fdf64cdf3?w=400&q=80",
          supportsPickup: true,
          supportsDelivery: true,
          ratingAverage: "4.40",
          reviewCount: 56,
        },
      ])
      .onConflictDoNothing()
      .returning();

    for (const product of productRows) {
      await db.insert(productHighlights).values([
        {
          productId: product.id,
          label: "Brand",
          value: product.name.split(" ")[0],
        },
        {
          productId: product.id,
          label: "Net quantity",
          value: product.quantityLabel ?? "",
        },
      ]);
    }
  }

  if (shivElectronicsId) {
    await db.insert(products).values([
      {
        vendorId: shivElectronicsId,
        categoryId: categoryBySlug["electronics-mobiles"],
        name: "boAt Rockerz 450",
        subtitle: "Wireless Headphones",
        price: "1499.00",
        mrp: "3990.00",
        imageUrl:
          "https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400&q=80",
        supportsPickup: true,
        supportsDelivery: true,
        deliveryFee: "49.00",
        ratingAverage: "4.60",
        reviewCount: 234,
      },
    ]);
  }

  if (punjabiDhabaId) {
    await db.insert(products).values([
      {
        vendorId: punjabiDhabaId,
        categoryId: categoryBySlug["restaurant-food"],
        name: "Butter Chicken",
        subtitle: "Full portion",
        price: "220.00",
        mrp: "260.00",
        isVeg: false,
        imageUrl:
          "https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?w=400&q=80",
        supportsPickup: true,
        supportsDelivery: true,
        deliveryFee: "39.00",
        ratingAverage: "4.50",
        reviewCount: 412,
      },
      {
        vendorId: punjabiDhabaId,
        categoryId: categoryBySlug["restaurant-food"],
        name: "Paneer Tikka",
        subtitle: "Half portion",
        price: "180.00",
        mrp: "200.00",
        isVeg: true,
        imageUrl:
          "https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=400&q=80",
        supportsPickup: true,
        supportsDelivery: true,
        deliveryFee: "39.00",
        ratingAverage: "4.60",
        reviewCount: 298,
      },
    ]);
  }

  await db
    .insert(coupons)
    .values([
      {
        code: "WELCOME50",
        fundingSource: "PLATFORM",
        discountType: "FIXED_AMOUNT",
        discountValue: "50.00",
        minimumOrderValue: "199.00",
        perUserLimit: 1,
        label: "₹50 off first order",
        isActive: true,
      },
      {
        code: "FREEDEL",
        fundingSource: "PLATFORM",
        discountType: "FREE_DELIVERY",
        discountValue: "0.00",
        minimumOrderValue: "149.00",
        label: "Free delivery",
        isActive: true,
      },
    ])
    .onConflictDoNothing();

  if (freshMartId) {
    await db.insert(jobs).values({
      vendorId: freshMartId,
      categoryId: categoryBySlug["grocery-kirana"],
      title: "Store Helper",
      description: "Assist with stocking and customer service.",
      employmentType: "Full-time",
      salaryMin: "12000.00",
      salaryMax: "15000.00",
      location: "New Market, Bhopal",
      latitude: String(BHOPAL_LAT + 0.002),
      longitude: String(BHOPAL_LNG + 0.002),
      status: "ACTIVE",
    });
  }

  const styleStudioId = vendorIds["NW-SS-7721"];
  if (styleStudioId) {
    await db.insert(services).values({
      vendorId: styleStudioId,
      categoryId: categoryBySlug["salons-grooming"],
      name: "Haircut & Styling",
      description: "Professional haircut with wash and styling.",
      price: "299.00",
      durationMinutes: 45,
      imageUrl:
        "https://images.unsplash.com/photo-1560066984-138d9834c703?w=400&q=80",
    });
  }

  await seedCatalogSectionsAndInventory({
    smartBazaarId,
    punjabiDhabaId,
    styleStudioId,
  });

  console.info("Seed complete");
  await client.end();
}

async function seedCatalogSectionsAndInventory(input: {
  smartBazaarId?: string;
  punjabiDhabaId?: string;
  styleStudioId?: string;
}) {
  if (input.smartBazaarId) {
    const dairySectionId = await getOrCreateSection(
      input.smartBazaarId,
      "Dairy",
      "dairy",
      1,
    );
    const snacksSectionId = await getOrCreateSection(
      input.smartBazaarId,
      "Snacks",
      "snacks",
      2,
    );

    const smartProducts = await db
      .select()
      .from(products)
      .where(eq(products.vendorId, input.smartBazaarId));

    for (const product of smartProducts) {
      const sectionId = product.name.toLowerCase().includes("milk")
        ? dairySectionId
        : snacksSectionId;
      await db
        .update(products)
        .set({ catalogSectionId: sectionId })
        .where(eq(products.id, product.id));

      await db
        .insert(inventory)
        .values({
          productId: product.id,
          quantity: product.name.toLowerCase().includes("milk") ? 42 : 120,
          isAvailable: true,
        })
        .onConflictDoNothing();

      if (product.name.toLowerCase().includes("milk")) {
        await db.insert(productPriceHistory).values({
          productId: product.id,
          price: "25.00",
          mrp: "28.00",
          effectiveFrom: new Date("2025-01-01T00:00:00.000Z"),
          effectiveTo: new Date("2025-06-01T00:00:00.000Z"),
        });
        await db.insert(productPriceHistory).values({
          productId: product.id,
          price: product.price,
          mrp: product.mrp,
          effectiveFrom: new Date("2025-06-01T00:00:00.000Z"),
        });
      }
    }
  }

  if (input.punjabiDhabaId) {
    const mainsSectionId = await getOrCreateSection(
      input.punjabiDhabaId,
      "Main Course",
      "main-course",
      1,
    );
    const dhabaProducts = await db
      .select()
      .from(products)
      .where(eq(products.vendorId, input.punjabiDhabaId));
    for (const product of dhabaProducts) {
      await db
        .update(products)
        .set({ catalogSectionId: mainsSectionId })
        .where(eq(products.id, product.id));
      await db
        .insert(inventory)
        .values({ productId: product.id, quantity: null, isAvailable: true })
        .onConflictDoNothing();
    }
  }

  if (input.styleStudioId) {
    const groomingSectionId = await getOrCreateSection(
      input.styleStudioId,
      "Grooming",
      "grooming",
      1,
    );
    const studioServices = await db
      .select()
      .from(services)
      .where(eq(services.vendorId, input.styleStudioId));
    for (const service of studioServices) {
      await db
        .update(services)
        .set({ catalogSectionId: groomingSectionId })
        .where(eq(services.id, service.id));
    }
  }
}

async function getOrCreateSection(
  vendorId: string,
  name: string,
  slug: string,
  sortOrder: number,
) {
  const existing = await db
    .select()
    .from(catalogSections)
    .where(eq(catalogSections.vendorId, vendorId));
  const match = existing.find((section) => section.slug === slug);
  if (match) {
    return match.id;
  }

  const rows = await db
    .insert(catalogSections)
    .values({ vendorId, name, slug, sortOrder })
    .returning();
  return rows[0]!.id;
}

seed().catch(async (error) => {
  console.error(error);
  await client.end();
  process.exit(1);
});
