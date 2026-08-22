import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Onboarding parent cards on Step 3.
enum BusinessCategory { retail, food, services }

/// Official Nazdikwala vendor taxonomy: shop vs service provider.
enum VendorCategoryKind { shop, serviceProvider }

/// One of the 25 seeded vendor categories (+ Other for custom entry).
class VendorBusinessCategory {
  const VendorBusinessCategory({
    required this.id,
    required this.label,
    required this.kind,
    required this.vertical,
    required this.placeholderIcon,
  });

  final String id;
  final String label;
  final VendorCategoryKind kind;
  final BusinessCategory vertical;
  final IconData placeholderIcon;

  /// Wired path for Phase 0 seed assets (placeholders used until files exist).
  String get imageAsset => 'assets/images/categories/$id.png';

  bool get requiresFssai =>
      kind == VendorCategoryKind.shop && vertical == BusinessCategory.food;
}

abstract final class VendorBusinessCategories {
  static const otherId = 'other';

  static const other = VendorBusinessCategory(
    id: otherId,
    label: 'Other',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.store,
  );

  // —— SHOP (14) ——
  static const groceryKirana = VendorBusinessCategory(
    id: 'grocery-kirana',
    label: 'Grocery & Kirana',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.shoppingBasket,
  );
  static const fruitsVegetables = VendorBusinessCategory(
    id: 'fruits-vegetables',
    label: 'Fruits & Vegetables',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.apple,
  );
  static const pharmacyChemist = VendorBusinessCategory(
    id: 'pharmacy-chemist',
    label: 'Pharmacy & Chemist',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.pill,
  );
  static const electronicsMobiles = VendorBusinessCategory(
    id: 'electronics-mobiles',
    label: 'Electronics & Mobiles',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.smartphone,
  );
  static const fashionClothing = VendorBusinessCategory(
    id: 'fashion-clothing',
    label: 'Fashion & Clothing',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.shirt,
  );
  static const footwear = VendorBusinessCategory(
    id: 'footwear',
    label: 'Footwear',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.footprints,
  );
  static const hardwarePaints = VendorBusinessCategory(
    id: 'hardware-paints',
    label: 'Hardware & Paints',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.hammer,
  );
  static const homeDecor = VendorBusinessCategory(
    id: 'home-decor',
    label: 'Home & Decor',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.sofa,
  );
  static const stationeryBooks = VendorBusinessCategory(
    id: 'stationery-books',
    label: 'Stationery & Books',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.bookOpen,
  );
  static const bakerySweets = VendorBusinessCategory(
    id: 'bakery-sweets',
    label: 'Bakery & Sweets',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.food,
    placeholderIcon: LucideIcons.cake,
  );
  static const restaurantFood = VendorBusinessCategory(
    id: 'restaurant-food',
    label: 'Restaurant & Food',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.food,
    placeholderIcon: LucideIcons.utensils,
  );
  static const cafeBeverages = VendorBusinessCategory(
    id: 'cafe-beverages',
    label: 'Cafe & Beverages',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.food,
    placeholderIcon: LucideIcons.coffee,
  );
  static const jewellery = VendorBusinessCategory(
    id: 'jewellery',
    label: 'Jewellery',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.gem,
  );
  static const giftsFlowers = VendorBusinessCategory(
    id: 'gifts-flowers',
    label: 'Gifts & Flowers',
    kind: VendorCategoryKind.shop,
    vertical: BusinessCategory.retail,
    placeholderIcon: LucideIcons.gift,
  );

  // —— SERVICE_PROVIDER (11) ——
  static const plumbers = VendorBusinessCategory(
    id: 'plumbers',
    label: 'Plumbers',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.wrench,
  );
  static const electricians = VendorBusinessCategory(
    id: 'electricians',
    label: 'Electricians',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.zap,
  );
  static const carpentersFurniture = VendorBusinessCategory(
    id: 'carpenters-furniture',
    label: 'Carpenters & Furniture',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.hammer,
  );
  static const salonsGrooming = VendorBusinessCategory(
    id: 'salons-grooming',
    label: 'Salons & Grooming',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.sparkles,
  );
  static const tailoringAlterations = VendorBusinessCategory(
    id: 'tailoring-alterations',
    label: 'Tailoring & Alterations',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.scissors,
  );
  static const cooksCatering = VendorBusinessCategory(
    id: 'cooks-catering',
    label: 'Cooks & Catering',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.chefHat,
  );
  static const cleaningPestControl = VendorBusinessCategory(
    id: 'cleaning-pest-control',
    label: 'Cleaning & Pest Control',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.sprayCan,
  );
  static const acApplianceRepair = VendorBusinessCategory(
    id: 'ac-appliance-repair',
    label: 'AC & Appliance Repair',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.airVent,
  );
  static const painters = VendorBusinessCategory(
    id: 'painters',
    label: 'Painters',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.paintbrush,
  );
  static const moversPackers = VendorBusinessCategory(
    id: 'movers-packers',
    label: 'Movers & Packers',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.truck,
  );
  static const maidLabour = VendorBusinessCategory(
    id: 'maid-labour',
    label: 'Maid & Labour',
    kind: VendorCategoryKind.serviceProvider,
    vertical: BusinessCategory.services,
    placeholderIcon: LucideIcons.users,
  );

  static const shop = [
    groceryKirana,
    fruitsVegetables,
    pharmacyChemist,
    electronicsMobiles,
    fashionClothing,
    footwear,
    hardwarePaints,
    homeDecor,
    stationeryBooks,
    bakerySweets,
    restaurantFood,
    cafeBeverages,
    jewellery,
    giftsFlowers,
  ];

  static const serviceProviders = [
    plumbers,
    electricians,
    carpentersFurniture,
    salonsGrooming,
    tailoringAlterations,
    cooksCatering,
    cleaningPestControl,
    acApplianceRepair,
    painters,
    moversPackers,
    maidLabour,
  ];

  static const all = [...shop, ...serviceProviders];

  static List<VendorBusinessCategory> forVertical(BusinessCategory vertical) {
    final typed = all.where((c) => c.vertical == vertical).toList();
    return [...typed, other];
  }

  static VendorBusinessCategory? byId(String id) {
    if (id == otherId) return other;
    for (final category in all) {
      if (category.id == id) return category;
    }
    return null;
  }

  static String verticalEyebrow(BusinessCategory vertical) {
    return switch (vertical) {
      BusinessCategory.retail => 'RETAIL & KIRANA',
      BusinessCategory.food => 'FOOD & DINING',
      BusinessCategory.services => 'URBAN SERVICES',
    };
  }
}
