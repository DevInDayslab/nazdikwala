export type PlatformCategorySeed = {
  name: string;
  slug: string;
  vendorKind: "SHOP" | "SERVICE_PROVIDER";
  icon: string;
  imageUrl?: string;
};

export const SHOP_CATEGORIES: PlatformCategorySeed[] = [
  {
    name: "Grocery & Kirana",
    slug: "grocery-kirana",
    vendorKind: "SHOP",
    icon: "shopping-basket",
    imageUrl:
      "https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&q=80",
  },
  {
    name: "Fruits & Vegetables",
    slug: "fruits-vegetables",
    vendorKind: "SHOP",
    icon: "apple",
  },
  {
    name: "Pharmacy & Chemist",
    slug: "pharmacy-chemist",
    vendorKind: "SHOP",
    icon: "pill",
  },
  {
    name: "Electronics & Mobiles",
    slug: "electronics-mobiles",
    vendorKind: "SHOP",
    icon: "tv",
  },
  {
    name: "Fashion & Clothing",
    slug: "fashion-clothing",
    vendorKind: "SHOP",
    icon: "shirt",
  },
  {
    name: "Footwear",
    slug: "footwear",
    vendorKind: "SHOP",
    icon: "footprints",
  },
  {
    name: "Hardware & Paints",
    slug: "hardware-paints",
    vendorKind: "SHOP",
    icon: "hammer",
  },
  {
    name: "Home & Decor",
    slug: "home-decor",
    vendorKind: "SHOP",
    icon: "sofa",
  },
  {
    name: "Stationery & Books",
    slug: "stationery-books",
    vendorKind: "SHOP",
    icon: "book-open",
  },
  {
    name: "Bakery & Sweets",
    slug: "bakery-sweets",
    vendorKind: "SHOP",
    icon: "cake",
  },
  {
    name: "Restaurant & Food",
    slug: "restaurant-food",
    vendorKind: "SHOP",
    icon: "utensils",
    imageUrl:
      "https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=400&q=80",
  },
  {
    name: "Cafe & Beverages",
    slug: "cafe-beverages",
    vendorKind: "SHOP",
    icon: "coffee",
  },
  {
    name: "Jewellery",
    slug: "jewellery",
    vendorKind: "SHOP",
    icon: "gem",
  },
  {
    name: "Gifts & Flowers",
    slug: "gifts-flowers",
    vendorKind: "SHOP",
    icon: "gift",
  },
  {
    name: "Hotels & Stays",
    slug: "hotels-stays",
    vendorKind: "SHOP",
    icon: "building",
    imageUrl:
      "https://images.unsplash.com/photo-1566073771259-6a8506099945?w=400&q=80",
  },
  {
    name: "PG & Rooms",
    slug: "pg-rooms",
    vendorKind: "SHOP",
    icon: "bed",
  },
];

export const SERVICE_PROVIDER_CATEGORIES: PlatformCategorySeed[] = [
  {
    name: "Plumbers",
    slug: "plumbers",
    vendorKind: "SERVICE_PROVIDER",
    icon: "wrench",
  },
  {
    name: "Electricians",
    slug: "electricians",
    vendorKind: "SERVICE_PROVIDER",
    icon: "zap",
  },
  {
    name: "Carpenters & Furniture",
    slug: "carpenters-furniture",
    vendorKind: "SERVICE_PROVIDER",
    icon: "hammer",
  },
  {
    name: "Salons & Grooming",
    slug: "salons-grooming",
    vendorKind: "SERVICE_PROVIDER",
    icon: "scissors",
  },
  {
    name: "Tailoring & Alterations",
    slug: "tailoring-alterations",
    vendorKind: "SERVICE_PROVIDER",
    icon: "scissors",
  },
  {
    name: "Cooks & Catering",
    slug: "cooks-catering",
    vendorKind: "SERVICE_PROVIDER",
    icon: "chef-hat",
  },
  {
    name: "Cleaning & Pest Control",
    slug: "cleaning-pest-control",
    vendorKind: "SERVICE_PROVIDER",
    icon: "sparkles",
  },
  {
    name: "AC & Appliance Repair",
    slug: "ac-appliance-repair",
    vendorKind: "SERVICE_PROVIDER",
    icon: "air-vent",
  },
  {
    name: "Painters",
    slug: "painters",
    vendorKind: "SERVICE_PROVIDER",
    icon: "paintbrush",
  },
  {
    name: "Movers & Packers",
    slug: "movers-packers",
    vendorKind: "SERVICE_PROVIDER",
    icon: "truck",
  },
];

export const PLATFORM_CATEGORIES = [
  ...SHOP_CATEGORIES,
  ...SERVICE_PROVIDER_CATEGORIES,
];
