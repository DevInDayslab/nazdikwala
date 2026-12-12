/**
 * Demo data for client testing: populates every category with realistic
 * shops / service providers in Madhya Pradesh (Jabalpur, Bhopal, Indore) and
 * Delhi (Connaught Place, Karol Bagh, Lajpat Nagar), each stocked from the
 * master catalogues, plus jobs and local events in each city.
 *
 * Idempotent: every seeded vendor has a `NW-SD-` id; vendors that already exist
 * are skipped, and jobs/events are matched by title + location.
 *
 *   bun run db:seed-regions            # add demo data
 *   bun run db:seed-regions --reset    # delete all NW-SD-* demo data first
 */
import { and, eq, inArray, like } from "drizzle-orm";
import { drizzle } from "drizzle-orm/postgres-js";
import postgres from "postgres";

import {
  catalogSections,
  categories,
  inventory,
  jobs,
  localEvents,
  productHighlights,
  products,
  services,
  vendorOperatingHours,
  vendorPaymentProfiles,
  vendors,
} from "./schema/index.js";
import {
  loadMasterCatalogues,
  masterCatalogImagePath,
} from "./seed/catalogues/load-catalogues.js";

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) {
  console.error("DATABASE_URL is required");
  process.exit(1);
}

const client = postgres(databaseUrl, { max: 4 });
const db = drizzle(client);

const ID_PREFIX = "NW-SD-";
const ITEMS_PER_VENDOR = 10;

// ---------------------------------------------------------------- locations

type Locality = {
  city: string;
  state: string;
  locality: string;
  postalCode: string;
  lat: number;
  lng: number;
};

const MP_LOCALITIES: Locality[] = [
  // Jabalpur — clustered near where existing Jabalpur test accounts sit (23.186, 79.975)
  { city: "Jabalpur", state: "Madhya Pradesh", locality: "Madan Mahal", postalCode: "482002", lat: 23.1795, lng: 79.9610 },
  { city: "Jabalpur", state: "Madhya Pradesh", locality: "Adhartal", postalCode: "482004", lat: 23.1985, lng: 79.9790 },
  { city: "Jabalpur", state: "Madhya Pradesh", locality: "Wright Town", postalCode: "482002", lat: 23.1712, lng: 79.9378 },
  { city: "Jabalpur", state: "Madhya Pradesh", locality: "Civil Lines", postalCode: "482001", lat: 23.1675, lng: 79.9505 },
  // Bhopal
  { city: "Bhopal", state: "Madhya Pradesh", locality: "MP Nagar", postalCode: "462011", lat: 23.2332, lng: 77.4343 },
  { city: "Bhopal", state: "Madhya Pradesh", locality: "Arera Colony", postalCode: "462016", lat: 23.2156, lng: 77.4304 },
  { city: "Bhopal", state: "Madhya Pradesh", locality: "New Market", postalCode: "462003", lat: 23.2336, lng: 77.4006 },
  // Indore
  { city: "Indore", state: "Madhya Pradesh", locality: "Vijay Nagar", postalCode: "452010", lat: 22.7533, lng: 75.8937 },
  { city: "Indore", state: "Madhya Pradesh", locality: "Palasia", postalCode: "452001", lat: 22.7244, lng: 75.8839 },
  { city: "Indore", state: "Madhya Pradesh", locality: "Rajwada", postalCode: "452004", lat: 22.7186, lng: 75.8553 },
];

const DELHI_LOCALITIES: Locality[] = [
  { city: "New Delhi", state: "Delhi", locality: "Connaught Place", postalCode: "110001", lat: 28.6315, lng: 77.2167 },
  { city: "New Delhi", state: "Delhi", locality: "Janpath", postalCode: "110001", lat: 28.6260, lng: 77.2190 },
  { city: "New Delhi", state: "Delhi", locality: "Paharganj", postalCode: "110055", lat: 28.6430, lng: 77.2120 },
  { city: "New Delhi", state: "Delhi", locality: "Gole Market", postalCode: "110001", lat: 28.6355, lng: 77.2030 },
  { city: "New Delhi", state: "Delhi", locality: "Karol Bagh", postalCode: "110005", lat: 28.6519, lng: 77.1909 },
  { city: "New Delhi", state: "Delhi", locality: "Rajinder Nagar", postalCode: "110060", lat: 28.6400, lng: 77.1850 },
  { city: "New Delhi", state: "Delhi", locality: "Patel Nagar", postalCode: "110008", lat: 28.6508, lng: 77.1700 },
  { city: "New Delhi", state: "Delhi", locality: "Lajpat Nagar", postalCode: "110024", lat: 28.5677, lng: 77.2433 },
  { city: "New Delhi", state: "Delhi", locality: "Defence Colony", postalCode: "110024", lat: 28.5733, lng: 77.2320 },
  { city: "New Delhi", state: "Delhi", locality: "South Extension", postalCode: "110049", lat: 28.5690, lng: 77.2210 },
];

const REGIONS = [
  { code: "MP", localities: MP_LOCALITIES, surnames: ["Sharma", "Agrawal", "Jain", "Tiwari", "Patel", "Dubey", "Shukla", "Mishra", "Chouhan", "Rathore"] },
  { code: "DL", localities: DELHI_LOCALITIES, surnames: ["Arora", "Khanna", "Malhotra", "Kapoor", "Bansal", "Sethi", "Chawla", "Ahuja", "Goyal", "Bhatia"] },
] as const;

// ---------------------------------------------------------------- category naming

const CATEGORY_SUFFIXES: Record<string, string[]> = {
  "grocery-kirana": ["Kirana Store", "General Store", "Super Mart", "Daily Needs", "Provision Store"],
  "fruits-vegetables": ["Fresh Fruits & Veggies", "Sabzi Mandi", "Organic Greens", "Farm Fresh", "Fruit Corner"],
  "restaurant-food": ["Bhojanalaya", "Family Restaurant", "Dhaba", "Rasoi", "Biryani House"],
  "bakery-sweets": ["Sweets & Bakers", "Mithai Bhandar", "Cake Studio", "Bakery", "Halwai"],
  "cafe-beverages": ["Chai Point", "Café", "Coffee House", "Juice Bar", "Tea Stall"],
  "pharmacy-chemist": ["Medical Store", "Chemist", "Pharmacy", "Health Care", "Medicos"],
  "electronics-mobiles": ["Mobile World", "Electronics", "Digital Hub", "Gadget Store", "Mobile Point"],
  "fashion-clothing": ["Garments", "Fashion House", "Cloth Emporium", "Saree Centre", "Boutique"],
  "footwear": ["Shoe Palace", "Footwear", "Shoe Mart", "Chappal House", "Boot House"],
  "jewellery": ["Jewellers", "Gold House", "Ornaments", "Silver Palace", "Gems & Jewels"],
  "hardware-paints": ["Hardware", "Paints & Hardware", "Sanitary Store", "Tools Centre", "Building Material"],
  "home-decor": ["Home Decor", "Furnishings", "Interiors", "Décor Studio", "Home Store"],
  "gifts-flowers": ["Gift Gallery", "Florist", "Flower Shop", "Gifts & Novelties", "Bouquet Studio"],
  "stationery-books": ["Book Depot", "Stationers", "Book House", "Pustak Bhandar", "Office Supplies"],
  "hotels-stays": ["Residency", "Guest House", "Hotel", "Inn", "Stay Suites"],
  "pg-rooms": ["PG for Boys", "PG for Girls", "Hostel", "Rooms", "Co-living"],
  "salons-grooming": ["Hair Salon", "Unisex Salon", "Beauty Parlour", "Men's Grooming", "Spa & Salon"],
  "ac-appliance-repair": ["AC Services", "Appliance Repair", "Cooling Solutions", "Electronics Repair", "Service Centre"],
  "electricians": ["Electricals", "Electric Works", "Wiring Services", "Electric Solutions", "Power Services"],
  "plumbers": ["Plumbing Works", "Plumbing Services", "Sanitary Services", "Pipe Fitters", "Water Solutions"],
  "carpenters-furniture": ["Furniture Works", "Carpentry", "Woodcraft", "Furniture Studio", "Kaarigar"],
  "painters": ["Painting Contractors", "Paint Works", "Wall Art", "Colour Studio", "Painters"],
  "cleaning-pest-control": ["Cleaning Services", "Pest Control", "Home Cleaning", "Hygiene Services", "Sanitisation"],
  "movers-packers": ["Packers & Movers", "Shifting Services", "Relocations", "Transport", "Cargo Movers"],
  "cooks-catering": ["Caterers", "Tiffin Service", "Home Cooks", "Catering Services", "Rasoi Services"],
  "tailoring-alterations": ["Tailors", "Stitching Centre", "Alteration Point", "Boutique Tailors", "Darzi"],
};

// Categories without a master catalogue file.
const INLINE_CATALOGUES: Record<
  string,
  Array<{ name: string; section: string; mrp: number; quantityLabel: string }>
> = {
  "hotels-stays": [
    { name: "Standard Room (Non-AC)", section: "Rooms", mrp: 999, quantityLabel: "per night" },
    { name: "Deluxe Room (AC)", section: "Rooms", mrp: 1799, quantityLabel: "per night" },
    { name: "Executive Room", section: "Rooms", mrp: 2499, quantityLabel: "per night" },
    { name: "Family Suite", section: "Suites", mrp: 3499, quantityLabel: "per night" },
    { name: "Twin Bed Room", section: "Rooms", mrp: 1599, quantityLabel: "per night" },
    { name: "Day Use Room (6 hrs)", section: "Short stay", mrp: 799, quantityLabel: "6 hours" },
    { name: "Breakfast Buffet", section: "Add-ons", mrp: 299, quantityLabel: "per person" },
    { name: "Airport / Station Pickup", section: "Add-ons", mrp: 499, quantityLabel: "one way" },
    { name: "Extra Mattress", section: "Add-ons", mrp: 300, quantityLabel: "per night" },
    { name: "Banquet Hall (4 hrs)", section: "Events", mrp: 9999, quantityLabel: "4 hours" },
  ],
  "pg-rooms": [
    { name: "Single Occupancy Room", section: "Rooms", mrp: 9000, quantityLabel: "per month" },
    { name: "Double Sharing Room", section: "Rooms", mrp: 6500, quantityLabel: "per bed / month" },
    { name: "Triple Sharing Room", section: "Rooms", mrp: 5000, quantityLabel: "per bed / month" },
    { name: "AC Single Room", section: "Rooms", mrp: 11500, quantityLabel: "per month" },
    { name: "Meals Plan (2 meals/day)", section: "Add-ons", mrp: 3000, quantityLabel: "per month" },
    { name: "Laundry Plan", section: "Add-ons", mrp: 800, quantityLabel: "per month" },
    { name: "Wi-Fi Plan 100 Mbps", section: "Add-ons", mrp: 500, quantityLabel: "per month" },
    { name: "Security Deposit", section: "Booking", mrp: 10000, quantityLabel: "refundable" },
    { name: "Short Stay (Weekly)", section: "Short stay", mrp: 2500, quantityLabel: "per week" },
    { name: "Parking Slot (Two-wheeler)", section: "Add-ons", mrp: 400, quantityLabel: "per month" },
  ],
};

const CATEGORY_HOURS: Record<string, [string, string, string, string]> = {
  // opensAt, closesAt (24h) and display labels
  "restaurant-food": ["11:00", "23:00", "11:00 AM", "11:00 PM"],
  "cafe-beverages": ["07:00", "23:00", "7:00 AM", "11:00 PM"],
  "pharmacy-chemist": ["08:00", "23:00", "8:00 AM", "11:00 PM"],
  "hotels-stays": ["00:00", "23:59", "24 Hours", "24 Hours"],
  "pg-rooms": ["08:00", "22:00", "8:00 AM", "10:00 PM"],
  "fruits-vegetables": ["06:30", "21:30", "6:30 AM", "9:30 PM"],
  "grocery-kirana": ["07:30", "22:00", "7:30 AM", "10:00 PM"],
};
const DEFAULT_HOURS: [string, string, string, string] = ["10:00", "21:00", "10:00 AM", "9:00 PM"];

const SERVICE_OFFER_LABELS = [
  "₹100 OFF first booking",
  "Free inspection visit",
  "10% OFF this week",
  undefined,
  undefined,
  undefined,
];

const OFFER_LABELS = [
  "10% OFF on first order",
  "Free delivery above ₹299",
  "Flat ₹50 OFF",
  "Festive offer · 15% OFF",
  undefined,
  undefined,
  undefined,
];

// ---------------------------------------------------------------- jobs & events

const JOB_TEMPLATES: Array<{
  categorySlug: string;
  title: string;
  description: string;
  employmentType: string;
  salaryMin: number;
  salaryMax: number;
}> = [
  { categorySlug: "grocery-kirana", title: "Store Helper", description: "Stock shelves, pack orders and help customers at the counter.", employmentType: "Full-time", salaryMin: 10000, salaryMax: 14000 },
  { categorySlug: "grocery-kirana", title: "Delivery Partner (Two-wheeler)", description: "Deliver grocery orders within 5 km. Own bike and licence required. Fuel allowance given.", employmentType: "Full-time", salaryMin: 14000, salaryMax: 20000 },
  { categorySlug: "restaurant-food", title: "Tandoor Cook", description: "Experienced tandoor cook for rotis, naan and tikkas. Meals provided.", employmentType: "Full-time", salaryMin: 15000, salaryMax: 22000 },
  { categorySlug: "restaurant-food", title: "Waiter / Steward", description: "Serve dine-in guests, take orders and keep tables ready.", employmentType: "Full-time", salaryMin: 9000, salaryMax: 13000 },
  { categorySlug: "pharmacy-chemist", title: "Pharmacist (B.Pharm / D.Pharm)", description: "Dispense medicines, manage stock and billing. Registered pharmacist preferred.", employmentType: "Full-time", salaryMin: 16000, salaryMax: 25000 },
  { categorySlug: "electronics-mobiles", title: "Mobile Repair Technician", description: "Chip-level and screen replacement work on Android and iPhone.", employmentType: "Full-time", salaryMin: 15000, salaryMax: 24000 },
  { categorySlug: "salons-grooming", title: "Hair Stylist", description: "Haircuts, colouring and styling for men and women. 1+ year experience.", employmentType: "Full-time", salaryMin: 14000, salaryMax: 22000 },
  { categorySlug: "fashion-clothing", title: "Sales Executive", description: "Assist walk-in customers, manage displays and billing.", employmentType: "Full-time", salaryMin: 10000, salaryMax: 15000 },
  { categorySlug: "cafe-beverages", title: "Barista (Part-time)", description: "Prepare tea, coffee and shakes during evening shift (5 PM – 11 PM).", employmentType: "Part-time", salaryMin: 6000, salaryMax: 9000 },
  { categorySlug: "stationery-books", title: "Billing & Accounts Assistant", description: "Handle billing software, GST invoices and daily cash register.", employmentType: "Full-time", salaryMin: 12000, salaryMax: 18000 },
];

const EVENT_TEMPLATES: Array<{
  title: string;
  description: string;
  venueSuffix: string;
  ticketRupees: number;
  durationHours: number;
}> = [
  { title: "Weekend Food Festival", description: "Street food stalls from local kitchens, live music and family games.", venueSuffix: "Ground", ticketRupees: 99, durationHours: 6 },
  { title: "Handloom & Crafts Mela", description: "Handloom sarees, block prints and handicrafts direct from artisans.", venueSuffix: "Haat", ticketRupees: 0, durationHours: 8 },
  { title: "Stand-up Comedy Night", description: "An evening of Hindi and English stand-up with local comedians.", venueSuffix: "Auditorium", ticketRupees: 299, durationHours: 2 },
  { title: "Sunday Farmers' Market", description: "Fresh organic produce, cold-pressed oils and homemade pickles.", venueSuffix: "Community Hall", ticketRupees: 0, durationHours: 5 },
  { title: "Live Music: Sufi Evening", description: "Sufi and ghazal performances by local artists.", venueSuffix: "Amphitheatre", ticketRupees: 399, durationHours: 3 },
  { title: "Kids Art & Science Fair", description: "Workshops, painting and science experiments for kids aged 5–14.", venueSuffix: "School Ground", ticketRupees: 149, durationHours: 5 },
  { title: "Yoga in the Park", description: "Morning yoga and pranayama session for all levels. Bring your mat.", venueSuffix: "Park", ticketRupees: 0, durationHours: 2 },
  { title: "Startup & Small Business Meetup", description: "Networking for local shop owners and founders, with talks on going digital.", venueSuffix: "Convention Centre", ticketRupees: 199, durationHours: 3 },
  { title: "Diwali Shopping Carnival", description: "Discounts from local shops, rangoli contest and evening fireworks show.", venueSuffix: "Market", ticketRupees: 0, durationHours: 7 },
  { title: "Cricket Screening & Fan Zone", description: "Big-screen match screening with food stalls and contests.", venueSuffix: "Club", ticketRupees: 149, durationHours: 4 },
];

// ---------------------------------------------------------------- helpers

function rng(seed: number) {
  let s = seed >>> 0;
  return () => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return s / 0x100000000;
  };
}

function slugify(value: string) {
  return value
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");
}

function money(value: number) {
  return value.toFixed(2);
}

/** Small offset (≤ ~700 m) so shops in one locality don't overlap on the map. */
function jitter(rand: () => number) {
  return (rand() - 0.5) * 0.012;
}

function categoryImage(slug: string) {
  return `/static/categories/${slug}.png`;
}

type CatalogueItem = {
  name: string;
  section: string;
  mrp: number;
  quantityLabel?: string;
  brand?: string;
  isVeg?: boolean;
  imageUrl: string;
};

function buildCatalogues() {
  const map = new Map<string, { kind: "product" | "service"; items: CatalogueItem[] }>();
  for (const catalog of loadMasterCatalogues()) {
    map.set(catalog.categorySlug, {
      kind: catalog.kind === "service" ? "service" : "product",
      items: catalog.items.map((item) => ({
        name: item.name,
        section: item.section,
        mrp: item.suggestedMrpRupees,
        quantityLabel: item.quantityLabel ?? undefined,
        brand: item.brand ?? undefined,
        isVeg: item.isVeg ?? undefined,
        imageUrl: masterCatalogImagePath(item.image),
      })),
    });
  }
  for (const [slug, items] of Object.entries(INLINE_CATALOGUES)) {
    map.set(slug, {
      kind: "product",
      items: items.map((item) => ({ ...item, imageUrl: categoryImage(slug) })),
    });
  }
  return map;
}

// ---------------------------------------------------------------- reset

async function resetDemoData() {
  const demoVendors = await db
    .select({ id: vendors.id })
    .from(vendors)
    .where(like(vendors.uniqueNazdikwalaId, `${ID_PREFIX}%`));
  const ids = demoVendors.map((v) => v.id);
  if (ids.length > 0) {
    await db.delete(localEvents).where(inArray(localEvents.vendorId, ids));
    // jobs, products, services, sections, hours, payment profiles cascade.
    await db.delete(vendors).where(inArray(vendors.id, ids));
  }
  console.info(`Reset: removed ${ids.length} demo vendors and their data`);
}

// ---------------------------------------------------------------- main

async function seedVendorsAndCatalogue() {
  const allCategories = await db.select().from(categories);
  const catalogues = buildCatalogues();

  let vendorsCreated = 0;
  let productsCreated = 0;
  let servicesCreated = 0;

  for (const region of REGIONS) {
    for (const [catIndex, category] of allCategories
      .slice()
      .sort((a, b) => a.slug.localeCompare(b.slug))
      .entries()) {
      const catalogue = catalogues.get(category.slug);
      const suffixes = CATEGORY_SUFFIXES[category.slug];
      if (!catalogue || !suffixes || catalogue.items.length === 0) {
        console.warn(`Skipping category without catalogue: ${category.slug}`);
        continue;
      }
      const isService = category.vendorKind === "SERVICE_PROVIDER";
      const catCode = category.slug
        .split("-")
        .map((part) => part.slice(0, 3))
        .join("")
        .toUpperCase();
      const hours = CATEGORY_HOURS[category.slug] ?? DEFAULT_HOURS;

      for (let n = 0; n < 10; n++) {
        const uniqueId = `${ID_PREFIX}${region.code}-${catCode}-${String(n + 1).padStart(2, "0")}`;
        const rand = rng(hashString(uniqueId));
        const loc = region.localities[n % region.localities.length]!;
        const surname = region.surnames[(n + catIndex) % region.surnames.length]!;
        const suffix = suffixes[n % suffixes.length]!;
        const name = `${surname} ${suffix}`;
        const rating = 3.8 + rand() * 1.1;
        const ratingCount = 20 + Math.floor(rand() * 900);
        const deliveryFee = isService ? 0 : [0, 19, 25, 29, 39][Math.floor(rand() * 5)]!;
        const supportsDelivery =
          !isService && category.slug !== "hotels-stays" && category.slug !== "pg-rooms";

        const inserted = await db
          .insert(vendors)
          .values({
            name,
            uniqueNazdikwalaId: uniqueId,
            categoryId: category.id,
            vendorKind: category.vendorKind,
            verificationStatus: "VERIFIED",
            operationalStatus: "OPEN",
            description: `${name} in ${loc.locality}, ${loc.city}.`,
            about: `${name} has been serving ${loc.locality} customers with ${category.name.toLowerCase()} for years. Now on Nazdikwala.`,
            phone: `+9198${String(10000000 + Math.floor(rand() * 89999999))}`,
            latitude: String((loc.lat + jitter(rand)).toFixed(7)),
            longitude: String((loc.lng + jitter(rand)).toFixed(7)),
            address: `Shop ${1 + Math.floor(rand() * 120)}, Main Road, ${loc.locality}`,
            locality: loc.locality,
            city: loc.city,
            state: loc.state,
            postalCode: loc.postalCode,
            imageUrl: categoryImage(category.slug),
            coverImageUrl: categoryImage(category.slug),
            offerLabel: supportsDelivery
              ? OFFER_LABELS[Math.floor(rand() * OFFER_LABELS.length)]
              : SERVICE_OFFER_LABELS[Math.floor(rand() * SERVICE_OFFER_LABELS.length)],
            openTime: hours[2],
            closeTime: hours[3],
            ratingAverage: money(rating),
            ratingCount,
            completedOrdersCount: ratingCount * (2 + Math.floor(rand() * 5)),
            supportsDelivery,
            supportsBooking: isService || category.slug === "restaurant-food" || category.slug === "hotels-stays",
            supportsFastDelivery: supportsDelivery,
            deliveryFee: money(deliveryFee),
            fastDeliverySurcharge: supportsDelivery ? "20.00" : "0.00",
            isSponsored: n === 0,
          })
          .onConflictDoNothing({ target: vendors.uniqueNazdikwalaId })
          .returning({ id: vendors.id });

        const vendorId = inserted[0]?.id;
        if (!vendorId) continue; // already seeded
        vendorsCreated++;

        await db.insert(vendorOperatingHours).values(
          Array.from({ length: 7 }, (_, dayOfWeek) => ({
            vendorId,
            dayOfWeek,
            opensAt: hours[0],
            closesAt: hours[1],
            isClosed: false,
          })),
        ).onConflictDoNothing();

        await db
          .insert(vendorPaymentProfiles)
          .values({
            vendorId,
            paymentFlow: "RAZORPAY",
            upiId: `${uniqueId.toLowerCase()}@upi`,
            isVerified: true,
          })
          .onConflictDoNothing();

        // Rotate through the catalogue so neighbouring shops carry different items.
        const items: CatalogueItem[] = [];
        const count = Math.min(ITEMS_PER_VENDOR, catalogue.items.length);
        const start = (n * 7) % catalogue.items.length;
        for (let i = 0; i < count; i++) {
          items.push(catalogue.items[(start + i) % catalogue.items.length]!);
        }

        const sectionIds = new Map<string, string>();
        const sectionNames = [...new Set(items.map((item) => item.section))];
        const sectionRows = await db
          .insert(catalogSections)
          .values(
            sectionNames.map((sectionName, sortOrder) => ({
              vendorId,
              name: sectionName,
              slug: slugify(sectionName) || `section-${sortOrder + 1}`,
              sortOrder: sortOrder + 1,
            })),
          )
          .returning({ id: catalogSections.id, name: catalogSections.name });
        for (const row of sectionRows) sectionIds.set(row.name, row.id);

        if (isService) {
          await db.insert(services).values(
            items.map((item, sortOrder) => ({
              vendorId,
              categoryId: category.id,
              catalogSectionId: sectionIds.get(item.section),
              name: item.name,
              description: `${item.name} by verified professionals from ${name}. Visiting charges included.`,
              price: money(Math.round(item.mrp * (0.9 + rand() * 0.2))),
              durationMinutes: [30, 45, 60, 90, 120][Math.floor(rand() * 5)],
              imageUrl: item.imageUrl,
              isActive: true,
              isAvailable: true,
              sortOrder,
            })),
          );
          servicesCreated += items.length;
          continue;
        }

        const productRows = await db
          .insert(products)
          .values(
            items.map((item) => {
              const discount = rand() < 0.3 ? 1 : 0.82 + rand() * 0.16;
              const price = Math.max(1, Math.round(item.mrp * discount));
              return {
                vendorId,
                categoryId: category.id,
                catalogSectionId: sectionIds.get(item.section),
                name: item.name,
                subtitle: item.quantityLabel ?? item.section,
                quantityLabel: item.quantityLabel,
                description: `${item.name}${item.brand ? ` by ${item.brand}` : ""}, available at ${name}, ${loc.locality}.`,
                imageUrl: item.imageUrl,
                price: money(price),
                mrp: money(Math.max(price, item.mrp)),
                supportsPickup: true,
                supportsDelivery,
                deliveryFee: money(deliveryFee),
                isVeg: item.isVeg ?? (category.slug === "restaurant-food" ? true : null),
                ratingAverage: money(3.9 + rand() * 1.0),
                reviewCount: Math.floor(rand() * 400),
                isActive: true,
                isAvailable: true,
              };
            }),
          )
          .returning({ id: products.id, name: products.name, quantityLabel: products.quantityLabel });
        productsCreated += productRows.length;

        await db.insert(inventory).values(
          productRows.map((row) => ({
            productId: row.id,
            quantity: 20 + Math.floor(rand() * 180),
            isAvailable: true,
          })),
        );

        await db.insert(productHighlights).values(
          productRows.flatMap((row, i) => [
            { productId: row.id, label: "Brand", value: items[i]?.brand ?? name },
            { productId: row.id, label: "Net quantity", value: row.quantityLabel ?? "1 unit" },
          ]),
        );
      }
      process.stdout.write(`  ${region.code} ${category.slug} ✓\n`);
    }
  }

  return { vendorsCreated, productsCreated, servicesCreated };
}

async function seedJobsAndEvents() {
  const allCategories = await db.select().from(categories);
  const categoryBySlug = new Map(allCategories.map((c) => [c.slug, c]));
  const demoVendors = await db
    .select()
    .from(vendors)
    .where(like(vendors.uniqueNazdikwalaId, `${ID_PREFIX}%`));

  const cityGroups: Array<{ city: string; localities: Locality[] }> = [
    { city: "Jabalpur", localities: MP_LOCALITIES.filter((l) => l.city === "Jabalpur") },
    { city: "Bhopal", localities: MP_LOCALITIES.filter((l) => l.city === "Bhopal") },
    { city: "Indore", localities: MP_LOCALITIES.filter((l) => l.city === "Indore") },
    { city: "New Delhi", localities: DELHI_LOCALITIES },
  ];

  let jobsCreated = 0;
  let eventsCreated = 0;

  for (const group of cityGroups) {
    const rand = rng(hashString(`jobs-${group.city}`));
    for (const [i, template] of JOB_TEMPLATES.entries()) {
      const loc = group.localities[i % group.localities.length]!;
      const category = categoryBySlug.get(template.categorySlug);
      const vendor =
        demoVendors.find(
          (v) => v.city === loc.city && v.locality === loc.locality && v.categoryId === category?.id,
        ) ??
        demoVendors.find((v) => v.city === loc.city && v.categoryId === category?.id) ??
        demoVendors.find((v) => v.city === loc.city);
      if (!vendor) continue;
      const location = `${loc.locality}, ${loc.city}`;
      const existing = await db
        .select({ id: jobs.id })
        .from(jobs)
        .where(and(eq(jobs.title, template.title), eq(jobs.location, location)))
        .limit(1);
      if (existing[0]) continue;
      await db.insert(jobs).values({
        vendorId: vendor.id,
        categoryId: category?.id,
        title: template.title,
        description: `${template.description} Apply with ${vendor.name}.`,
        employmentType: template.employmentType,
        salaryMin: money(template.salaryMin),
        salaryMax: money(template.salaryMax),
        location,
        latitude: vendor.latitude,
        longitude: vendor.longitude,
        isBoosted: i < 2,
        status: "ACTIVE",
        expiresAt: new Date(Date.now() + (30 + Math.floor(rand() * 30)) * 86_400_000),
      });
      jobsCreated++;
    }

    for (const [i, template] of EVENT_TEMPLATES.entries()) {
      const loc = group.localities[i % group.localities.length]!;
      const address = `${loc.locality}, ${loc.city}`;
      const existing = await db
        .select({ id: localEvents.id })
        .from(localEvents)
        .where(and(eq(localEvents.title, template.title), eq(localEvents.address, address)))
        .limit(1);
      if (existing[0]) continue;
      const host = demoVendors.find((v) => v.city === loc.city && v.locality === loc.locality);
      const startsAt = new Date(Date.now() + (2 + i * 3) * 86_400_000);
      startsAt.setHours(i % 3 === 0 ? 7 : 17, 0, 0, 0);
      await db.insert(localEvents).values({
        vendorId: host?.id,
        title: template.title,
        description: template.description,
        venueName: `${loc.locality} ${template.venueSuffix}`,
        address,
        latitude: String((loc.lat + jitter(rand)).toFixed(7)),
        longitude: String((loc.lng + jitter(rand)).toFixed(7)),
        startsAt,
        endsAt: new Date(startsAt.getTime() + template.durationHours * 3_600_000),
        imageUrl: categoryImage(i % 2 === 0 ? "restaurant-food" : "gifts-flowers"),
        ticketPriceMinor: template.ticketRupees * 100,
        status: "PUBLISHED",
      });
      eventsCreated++;
    }
  }

  return { jobsCreated, eventsCreated };
}

function hashString(value: string) {
  let h = 2166136261;
  for (let i = 0; i < value.length; i++) {
    h ^= value.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return h >>> 0;
}

async function main() {
  if (process.argv.includes("--reset")) {
    await resetDemoData();
  }
  console.info("Seeding demo vendors for Madhya Pradesh and Delhi…");
  const catalogueResult = await seedVendorsAndCatalogue();
  const extrasResult = await seedJobsAndEvents();
  console.info("Done:", { ...catalogueResult, ...extrasResult });
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await client.end();
  });
