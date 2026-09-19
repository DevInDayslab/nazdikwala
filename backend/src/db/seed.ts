import { eq } from "drizzle-orm";
import { drizzle } from "drizzle-orm/postgres-js";
import { existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import postgres from "postgres";

import {
  catalogSections,
  categories,
  coupons,
  inventory,
  jobs,
  localEvents,
  productHighlights,
  productPriceHistory,
  products,
  services,
  subscriptionPlans,
  users,
  vendorOperatingHours,
  vendorPaymentProfiles,
  vendors,
} from "./schema/index.js";
import { PLATFORM_CATEGORIES } from "./seed/platform-categories.js";
import { seedMasterCatalogues } from "./seed/seed-master-catalogues.js";
import { hashPassword } from "../utils/password.js";

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) {
  console.error("DATABASE_URL is required");
  process.exit(1);
}

const client = postgres(databaseUrl, { max: 1 });
const db = drizzle(client);

const BHOPAL_LAT = Number.parseFloat(process.env.SEED_LAT ?? "23.2599");
const BHOPAL_LNG = Number.parseFloat(process.env.SEED_LNG ?? "77.4126");

const CATEGORY_IMAGE_DIR = join(
  dirname(fileURLToPath(import.meta.url)),
  "../../static/categories",
);

function bundledCategoryImageUrl(slug: string) {
  return existsSync(join(CATEGORY_IMAGE_DIR, `${slug}.png`))
    ? `/static/categories/${slug}.png`
    : undefined;
}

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

async function seedAdminUser() {
  const email = process.env.ADMIN_EMAIL?.trim().toLowerCase();
  const password = process.env.ADMIN_PASSWORD;
  if (!email || !password) {
    return;
  }

  const phone = process.env.ADMIN_PHONE?.trim() ?? "+910000000001";
  const passwordHash = await hashPassword(password);
  const existing = await db
    .select()
    .from(users)
    .where(eq(users.email, email))
    .limit(1);

  if (existing[0]) {
    if (existing[0].role !== "ADMIN") {
      console.warn(
        `Skipping admin seed: ${email} already exists with role ${existing[0].role}`,
      );
      return;
    }
    await db
      .update(users)
      .set({
        passwordHash,
        name: process.env.ADMIN_NAME?.trim() || existing[0].name || "Admin",
        updatedAt: new Date(),
      })
      .where(eq(users.id, existing[0].id));
    console.info(`Updated admin user password for ${email}`);
    return;
  }

  await db.insert(users).values({
    phone,
    email,
    passwordHash,
    name: process.env.ADMIN_NAME?.trim() || "Admin",
    role: "ADMIN",
    isVerified: true,
  });
  console.info(`Seeded admin user ${email}`);
}

async function seed() {
  console.info("Seeding development data...");

  await seedAdminUser();

  await db
    .insert(categories)
    .values(
      PLATFORM_CATEGORIES.map((category) => ({
        name: category.name,
        slug: category.slug,
        vendorKind: category.vendorKind,
        icon: category.icon,
        imageUrl: bundledCategoryImageUrl(category.slug),
      })),
    )
    .onConflictDoNothing();

  const allCategories = await db.select().from(categories);
  for (const row of allCategories) {
    const imageUrl = bundledCategoryImageUrl(row.slug);
    if (!imageUrl || row.imageUrl === imageUrl) continue;
    if (row.imageUrl?.startsWith("/v1/media/")) continue;
    await db
      .update(categories)
      .set({ imageUrl, updatedAt: new Date() })
      .where(eq(categories.id, row.id));
  }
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
    {
      name: "Lakeview Inn",
      uniqueNazdikwalaId: "NW-HV-4410",
      categorySlug: "hotels-stays",
      vendorKind: "SHOP" as const,
      locality: "Shyamla Hills",
      ratingAverage: "4.30",
      ratingCount: 188,
      completedOrdersCount: 420,
      latitude: String(BHOPAL_LAT + 0.003),
      longitude: String(BHOPAL_LNG - 0.002),
      imageUrl:
        "https://images.unsplash.com/photo-1566073771259-6a8506099945?w=500&q=80",
      coverImageUrl:
        "https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?w=800&q=80",
      offerLabel: "Walk-in rooms",
      openTime: "24 Hours",
      closeTime: "24 Hours",
      hours24: { opensAt: "00:00", closesAt: "23:59" },
      verificationStatus: "VERIFIED" as const,
      deliveryFee: "0.00",
      supportsDelivery: false,
    },
    {
      name: "City PG Rooms",
      uniqueNazdikwalaId: "NW-PG-5521",
      categorySlug: "pg-rooms",
      vendorKind: "SHOP" as const,
      locality: "MP Nagar",
      ratingAverage: "4.10",
      ratingCount: 96,
      completedOrdersCount: 210,
      latitude: String(BHOPAL_LAT - 0.002),
      longitude: String(BHOPAL_LNG + 0.003),
      imageUrl:
        "https://images.unsplash.com/photo-1522708323590-d24dbb6b0267?w=500&q=80",
      verificationStatus: "VERIFIED" as const,
      deliveryFee: "0.00",
      supportsDelivery: false,
      hours24: { opensAt: "08:00", closesAt: "22:00" },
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
  const cityPharmacyId = vendorIds["NW-CP-0901"];
  const punjabiDhabaId = vendorIds["NW-PD-4412"];
  const midnightKitchenId = vendorIds["NW-MK-9901"];

  // Ensure every verified shop has a payment profile (idempotent).
  for (const vendor of existingVendors) {
    if (vendor.verificationStatus !== "VERIFIED") continue;
    const isDirectUpi = vendor.uniqueNazdikwalaId === "NW-PD-4412";
    await db
      .insert(vendorPaymentProfiles)
      .values({
        vendorId: vendor.id,
        paymentFlow: isDirectUpi ? "DIRECT_UPI" : "RAZORPAY",
        upiId: isDirectUpi
          ? "punjabidhaba@upi"
          : `${vendor.uniqueNazdikwalaId.toLowerCase()}@upi`,
        upiQrUrl: isDirectUpi
          ? "https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=upi://pay?pa=punjabidhaba@upi"
          : null,
        isVerified: true,
      })
      .onConflictDoNothing();
  }

  await upsertProducts(smartBazaarId, categoryBySlug["grocery-kirana"], [
    {
      name: "Amul Taaza Milk",
      subtitle: "500 ml",
      quantityLabel: "500 ml",
      price: "27.00",
      mrp: "30.00",
      imageUrl:
        "https://images.unsplash.com/photo-1563636619-e9143d79751b?w=400&q=80",
      deliveryFee: "0.00",
      ratingAverage: "4.50",
      reviewCount: 128,
    },
    {
      name: "Maggi 2-Minute Noodles",
      subtitle: "70 g",
      quantityLabel: "70 g",
      price: "14.00",
      mrp: "16.00",
      imageUrl:
        "https://images.unsplash.com/photo-1626804475297-41608ea09aeb?w=400&q=80",
      deliveryFee: "0.00",
      ratingAverage: "4.70",
      reviewCount: 890,
    },
    {
      name: "Britannia Good Day Cookies",
      subtitle: "200 g",
      quantityLabel: "200 g",
      price: "35.00",
      mrp: "40.00",
      imageUrl:
        "https://images.unsplash.com/photo-1558961363-fa8fdf64cdf3?w=400&q=80",
      ratingAverage: "4.40",
      reviewCount: 56,
    },
    {
      name: "Tata Salt",
      subtitle: "1 kg",
      quantityLabel: "1 kg",
      price: "28.00",
      mrp: "30.00",
      imageUrl:
        "https://images.unsplash.com/photo-1596040033229-a9821ebd058d?w=400&q=80",
      ratingAverage: "4.80",
      reviewCount: 210,
    },
    {
      name: "Fortune Sunflower Oil",
      subtitle: "1 L",
      quantityLabel: "1 L",
      price: "145.00",
      mrp: "165.00",
      imageUrl:
        "https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=400&q=80",
      ratingAverage: "4.30",
      reviewCount: 88,
    },
  ]);

  await upsertProducts(freshMartId, categoryBySlug["grocery-kirana"], [
    {
      name: "Farm Fresh Tomatoes",
      subtitle: "500 g",
      quantityLabel: "500 g",
      price: "32.00",
      mrp: "40.00",
      imageUrl:
        "https://images.unsplash.com/photo-1546470427-e26264be0b27?w=400&q=80",
      deliveryFee: "29.00",
      ratingAverage: "4.40",
      reviewCount: 64,
    },
    {
      name: "Onion",
      subtitle: "1 kg",
      quantityLabel: "1 kg",
      price: "28.00",
      mrp: "35.00",
      imageUrl:
        "https://images.unsplash.com/photo-1518977676601-b53f82aba655?w=400&q=80",
      deliveryFee: "29.00",
      ratingAverage: "4.20",
      reviewCount: 41,
    },
    {
      name: "Banana Robusta",
      subtitle: "1 dozen",
      quantityLabel: "12 pcs",
      price: "48.00",
      mrp: "60.00",
      imageUrl:
        "https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=400&q=80",
      deliveryFee: "29.00",
      ratingAverage: "4.50",
      reviewCount: 73,
    },
  ]);

  await upsertProducts(shivElectronicsId, categoryBySlug["electronics-mobiles"], [
    {
      name: "boAt Rockerz 450",
      subtitle: "Wireless Headphones",
      price: "1499.00",
      mrp: "3990.00",
      imageUrl:
        "https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400&q=80",
      deliveryFee: "49.00",
      ratingAverage: "4.60",
      reviewCount: 234,
    },
    {
      name: "Mi Power Bank 10000mAh",
      subtitle: "Fast Charge",
      price: "999.00",
      mrp: "1499.00",
      imageUrl:
        "https://images.unsplash.com/photo-1609091839311-d5365f9ff1c5?w=400&q=80",
      deliveryFee: "49.00",
      ratingAverage: "4.40",
      reviewCount: 512,
    },
    {
      name: "Samsung Type-C Cable",
      subtitle: "1.5 m",
      price: "299.00",
      mrp: "499.00",
      imageUrl:
        "https://images.unsplash.com/photo-1583394838336-acd977736f90?w=400&q=80",
      deliveryFee: "49.00",
      ratingAverage: "4.20",
      reviewCount: 98,
    },
  ]);

  await upsertProducts(cityPharmacyId, categoryBySlug["pharmacy-chemist"], [
    {
      name: "Dolo 650",
      subtitle: "Strip of 15",
      quantityLabel: "15 tablets",
      price: "30.00",
      mrp: "35.00",
      imageUrl:
        "https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=400&q=80",
      deliveryFee: "19.00",
      ratingAverage: "4.70",
      reviewCount: 320,
    },
    {
      name: "Volini Spray",
      subtitle: "40 g",
      quantityLabel: "40 g",
      price: "145.00",
      mrp: "165.00",
      imageUrl:
        "https://images.unsplash.com/photo-1471864190281-a93a3070b6de?w=400&q=80",
      deliveryFee: "19.00",
      ratingAverage: "4.50",
      reviewCount: 140,
    },
    {
      name: "Hand Sanitizer",
      subtitle: "200 ml",
      quantityLabel: "200 ml",
      price: "89.00",
      mrp: "120.00",
      imageUrl:
        "https://images.unsplash.com/photo-1584483766114-2cea6facdf57?w=400&q=80",
      deliveryFee: "19.00",
      ratingAverage: "4.30",
      reviewCount: 76,
    },
  ]);

  await upsertProducts(punjabiDhabaId, categoryBySlug["restaurant-food"], [
    {
      name: "Butter Chicken",
      subtitle: "Full portion",
      price: "220.00",
      mrp: "260.00",
      isVeg: false,
      imageUrl:
        "https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?w=400&q=80",
      deliveryFee: "39.00",
      ratingAverage: "4.50",
      reviewCount: 412,
    },
    {
      name: "Paneer Tikka",
      subtitle: "Half portion",
      price: "180.00",
      mrp: "200.00",
      isVeg: true,
      imageUrl:
        "https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=400&q=80",
      deliveryFee: "39.00",
      ratingAverage: "4.60",
      reviewCount: 298,
    },
    {
      name: "Dal Makhani",
      subtitle: "Full portion",
      price: "160.00",
      mrp: "180.00",
      isVeg: true,
      imageUrl:
        "https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=400&q=80",
      deliveryFee: "39.00",
      ratingAverage: "4.70",
      reviewCount: 510,
    },
    {
      name: "Butter Naan",
      subtitle: "2 pcs",
      price: "50.00",
      mrp: "60.00",
      isVeg: true,
      imageUrl:
        "https://images.unsplash.com/photo-1601050690597-df0568f70950?w=400&q=80",
      deliveryFee: "39.00",
      ratingAverage: "4.40",
      reviewCount: 188,
    },
  ]);

  await upsertProducts(midnightKitchenId, categoryBySlug["restaurant-food"], [
    {
      name: "Chicken Biryani",
      subtitle: "Single",
      price: "199.00",
      mrp: "249.00",
      isVeg: false,
      imageUrl:
        "https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=400&q=80",
      deliveryFee: "49.00",
      ratingAverage: "4.40",
      reviewCount: 156,
    },
    {
      name: "Veg Fried Rice",
      subtitle: "Full plate",
      price: "120.00",
      mrp: "140.00",
      isVeg: true,
      imageUrl:
        "https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=400&q=80",
      deliveryFee: "49.00",
      ratingAverage: "4.20",
      reviewCount: 82,
    },
    {
      name: "Masala Maggi Bowl",
      subtitle: "Late night special",
      price: "79.00",
      mrp: "99.00",
      isVeg: true,
      imageUrl:
        "https://images.unsplash.com/photo-1612929632978-da6dcba7b4f4?w=400&q=80",
      deliveryFee: "49.00",
      ratingAverage: "4.10",
      reviewCount: 45,
    },
  ]);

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
    await upsertServices(styleStudioId, categoryBySlug["salons-grooming"], [
      {
        name: "Haircut & Styling",
        description: "Professional haircut with wash and styling.",
        price: "299.00",
        durationMinutes: 45,
        imageUrl:
          "https://images.unsplash.com/photo-1560066984-138d9834c703?w=400&q=80",
      },
      {
        name: "Beard Trim",
        description: "Clean beard shaping and trim.",
        price: "149.00",
        durationMinutes: 20,
        imageUrl:
          "https://images.unsplash.com/photo-1621605815971-fbc98d665033?w=400&q=80",
      },
      {
        name: "Hair Spa",
        description: "Deep conditioning hair spa treatment.",
        price: "499.00",
        durationMinutes: 60,
        imageUrl:
          "https://images.unsplash.com/photo-1522337660859-02fbefca4702?w=400&q=80",
      },
    ]);
  }

  await seedCatalogSectionsAndInventory({
    smartBazaarId,
    freshMartId,
    shivElectronicsId,
    cityPharmacyId,
    punjabiDhabaId,
    midnightKitchenId,
    styleStudioId,
  });

  const masterCount = await seedMasterCatalogues(db);
  console.log(`Seeded ${masterCount} master catalogue items`);

  const existingEvents = await db.select().from(localEvents).limit(1);
  if (existingEvents.length === 0) {
    await db.insert(localEvents).values([
      {
        title: "MP Nagar Night Market",
        description: "Food stalls, live music, and local crafts.",
        venueName: "MP Nagar Zone 2",
        address: "MP Nagar, Bhopal",
        latitude: String(BHOPAL_LAT),
        longitude: String(BHOPAL_LNG),
        startsAt: new Date(Date.now() + 2 * 24 * 60 * 60 * 1000),
        endsAt: new Date(Date.now() + 2 * 24 * 60 * 60 * 1000 + 5 * 60 * 60 * 1000),
        status: "PUBLISHED",
      },
      {
        title: "Lake Drive Open Mic",
        description: "Local artists at Upper Lake.",
        venueName: "Boat Club",
        address: "Upper Lake, Bhopal",
        latitude: String(BHOPAL_LAT - 0.01),
        longitude: String(BHOPAL_LNG - 0.01),
        startsAt: new Date(Date.now() + 5 * 24 * 60 * 60 * 1000),
        status: "PUBLISHED",
      },
    ]);
  }

  const existingPlans = await db.select().from(subscriptionPlans).limit(1);
  if (existingPlans.length === 0) {
    await db.insert(subscriptionPlans).values({
      name: "Nazdikwala Premium",
      description: "City-wide search, expanded results, and price history.",
      price: "99.00",
      billingPeriod: "MONTHLY",
      features: [
        "City-wide search",
        "Unlimited results",
        "Price history",
      ],
    });
  }

  console.info("Seed complete");
  await client.end();
}

type ProductSeed = {
  name: string;
  subtitle?: string;
  quantityLabel?: string;
  price: string;
  mrp: string;
  imageUrl?: string;
  deliveryFee?: string;
  ratingAverage?: string;
  reviewCount?: number;
  isVeg?: boolean;
};

async function upsertProducts(
  vendorId: string | undefined,
  categoryId: string | undefined,
  items: ProductSeed[],
) {
  if (!vendorId || !categoryId) return;

  const existing = await db
    .select()
    .from(products)
    .where(eq(products.vendorId, vendorId));
  const byName = new Map(existing.map((row) => [row.name, row]));

  for (const item of items) {
    const found = byName.get(item.name);
    if (found) {
      await db
        .update(products)
        .set({
          subtitle: item.subtitle,
          quantityLabel: item.quantityLabel,
          price: item.price,
          mrp: item.mrp,
          imageUrl: item.imageUrl,
          deliveryFee: item.deliveryFee ?? found.deliveryFee,
          ratingAverage: item.ratingAverage ?? found.ratingAverage,
          reviewCount: item.reviewCount ?? found.reviewCount,
          isVeg: item.isVeg ?? found.isVeg,
          isActive: true,
          isAvailable: true,
          supportsPickup: true,
          supportsDelivery: true,
          updatedAt: new Date(),
        })
        .where(eq(products.id, found.id));
      continue;
    }

    const rows = await db
      .insert(products)
      .values({
        vendorId,
        categoryId,
        name: item.name,
        subtitle: item.subtitle,
        quantityLabel: item.quantityLabel,
        price: item.price,
        mrp: item.mrp,
        imageUrl: item.imageUrl,
        supportsPickup: true,
        supportsDelivery: true,
        deliveryFee: item.deliveryFee ?? "0.00",
        ratingAverage: item.ratingAverage ?? "0.00",
        reviewCount: item.reviewCount ?? 0,
        isVeg: item.isVeg ?? true,
        isActive: true,
        isAvailable: true,
      })
      .returning();

    const product = rows[0];
    if (!product) continue;

    await db.insert(productHighlights).values([
      {
        productId: product.id,
        label: "Brand",
        value: product.name.split(" ")[0] ?? product.name,
      },
      {
        productId: product.id,
        label: "Net quantity",
        value: product.quantityLabel ?? product.subtitle ?? "1 unit",
      },
    ]);
  }
}

async function upsertServices(
  vendorId: string,
  categoryId: string | undefined,
  items: Array<{
    name: string;
    description: string;
    price: string;
    durationMinutes: number;
    imageUrl?: string;
  }>,
) {
  if (!categoryId) return;
  const existing = await db
    .select()
    .from(services)
    .where(eq(services.vendorId, vendorId));
  const byName = new Map(existing.map((row) => [row.name, row]));

  for (const item of items) {
    const found = byName.get(item.name);
    if (found) {
      await db
        .update(services)
        .set({
          description: item.description,
          price: item.price,
          durationMinutes: item.durationMinutes,
          imageUrl: item.imageUrl,
          isActive: true,
          updatedAt: new Date(),
        })
        .where(eq(services.id, found.id));
      continue;
    }

    await db.insert(services).values({
      vendorId,
      categoryId,
      name: item.name,
      description: item.description,
      price: item.price,
      durationMinutes: item.durationMinutes,
      imageUrl: item.imageUrl,
      isActive: true,
    });
  }
}

async function seedCatalogSectionsAndInventory(input: {
  smartBazaarId?: string;
  freshMartId?: string;
  shivElectronicsId?: string;
  cityPharmacyId?: string;
  punjabiDhabaId?: string;
  midnightKitchenId?: string;
  styleStudioId?: string;
}) {
  async function assignSectionAndInventory(
    vendorId: string,
    sectionName: string,
    sectionSlug: string,
    quantity: number | null = 50,
  ) {
    const sectionId = await getOrCreateSection(
      vendorId,
      sectionName,
      sectionSlug,
      1,
    );
    const vendorProducts = await db
      .select()
      .from(products)
      .where(eq(products.vendorId, vendorId));

    for (const product of vendorProducts) {
      await db
        .update(products)
        .set({ catalogSectionId: sectionId })
        .where(eq(products.id, product.id));

      const existingInventory = await db
        .select()
        .from(inventory)
        .where(eq(inventory.productId, product.id));
      if (existingInventory.length === 0) {
        await db.insert(inventory).values({
          productId: product.id,
          quantity,
          isAvailable: true,
        });
      } else {
        await db
          .update(inventory)
          .set({ isAvailable: true, quantity })
          .where(eq(inventory.productId, product.id));
      }
    }
  }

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
    const staplesSectionId = await getOrCreateSection(
      input.smartBazaarId,
      "Staples",
      "staples",
      3,
    );

    const smartProducts = await db
      .select()
      .from(products)
      .where(eq(products.vendorId, input.smartBazaarId));

    for (const product of smartProducts) {
      const lower = product.name.toLowerCase();
      const sectionId = lower.includes("milk")
        ? dairySectionId
        : lower.includes("salt") || lower.includes("oil")
          ? staplesSectionId
          : snacksSectionId;
      await db
        .update(products)
        .set({ catalogSectionId: sectionId })
        .where(eq(products.id, product.id));

      const existingInventory = await db
        .select()
        .from(inventory)
        .where(eq(inventory.productId, product.id));
      if (existingInventory.length === 0) {
        await db.insert(inventory).values({
          productId: product.id,
          quantity: lower.includes("milk") ? 42 : 120,
          isAvailable: true,
        });
      } else {
        await db
          .update(inventory)
          .set({
            isAvailable: true,
            quantity: lower.includes("milk") ? 42 : 120,
          })
          .where(eq(inventory.productId, product.id));
      }

      if (lower.includes("milk")) {
        const history = await db
          .select()
          .from(productPriceHistory)
          .where(eq(productPriceHistory.productId, product.id));
        if (history.length === 0) {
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
  }

  if (input.freshMartId) {
    await assignSectionAndInventory(
      input.freshMartId,
      "Fresh Produce",
      "fresh-produce",
      80,
    );
  }
  if (input.shivElectronicsId) {
    await assignSectionAndInventory(
      input.shivElectronicsId,
      "Gadgets",
      "gadgets",
      25,
    );
  }
  if (input.cityPharmacyId) {
    await assignSectionAndInventory(
      input.cityPharmacyId,
      "Medicines",
      "medicines",
      100,
    );
  }
  if (input.punjabiDhabaId) {
    await assignSectionAndInventory(
      input.punjabiDhabaId,
      "Main Course",
      "main-course",
      null,
    );
  }
  if (input.midnightKitchenId) {
    await assignSectionAndInventory(
      input.midnightKitchenId,
      "Late Night Menu",
      "late-night",
      null,
    );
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
