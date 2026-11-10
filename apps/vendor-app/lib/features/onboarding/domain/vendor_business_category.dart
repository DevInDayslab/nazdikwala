import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Onboarding parent cards on Step 3.
enum BusinessCategory { retail, food, services }

/// Official Nazdikwala vendor taxonomy: shop vs service provider.
enum VendorCategoryKind { shop, serviceProvider }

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

  String get imageAsset => 'assets/images/categories/$id.png';

  bool get requiresFssai =>
      kind == VendorCategoryKind.shop && vertical == BusinessCategory.food;

  factory VendorBusinessCategory.fromApi(Map<String, dynamic> json) {
    final slug = json['slug'] as String? ?? '';
    final kind = json['vendorKind'] == 'SERVICE_PROVIDER'
        ? VendorCategoryKind.serviceProvider
        : VendorCategoryKind.shop;
    final vertical = VendorBusinessCategories.verticalFor(
      slug: slug,
      kind: kind,
    );
    return VendorBusinessCategory(
      id: slug,
      label: json['name'] as String? ?? slug,
      kind: kind,
      vertical: vertical,
      placeholderIcon: VendorBusinessCategories.iconFor(slug, kind),
    );
  }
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

  // ponytail: food vs retail grouping is a slug heuristic until categories.group exists.
  static const foodSlugs = {
    'restaurant-food',
    'cafe-beverages',
    'bakery-sweets',
  };

  static bool requiresPreparationDefault(String? categorySlug) {
    if (categorySlug == null || categorySlug.isEmpty) return true;
    return foodSlugs.contains(categorySlug);
  }

  static BusinessCategory verticalFor({
    required String slug,
    required VendorCategoryKind kind,
  }) {
    if (kind == VendorCategoryKind.serviceProvider) {
      return BusinessCategory.services;
    }
    if (foodSlugs.contains(slug)) return BusinessCategory.food;
    return BusinessCategory.retail;
  }

  static IconData iconFor(String slug, VendorCategoryKind kind) {
    return _icons[slug] ??
        (kind == VendorCategoryKind.serviceProvider
            ? LucideIcons.users
            : LucideIcons.store);
  }

  static List<VendorBusinessCategory> forVertical(
    BusinessCategory vertical,
    List<VendorBusinessCategory> fromApi,
  ) {
    return [
      ...fromApi.where((category) => category.vertical == vertical),
      other,
    ];
  }

  static VendorBusinessCategory? byId(String id) {
    if (id == otherId) return other;
    return null;
  }

  static String verticalEyebrow(BusinessCategory vertical) {
    return switch (vertical) {
      BusinessCategory.retail => 'RETAIL & KIRANA',
      BusinessCategory.food => 'FOOD & DINING',
      BusinessCategory.services => 'URBAN SERVICES',
    };
  }

  static const _icons = <String, IconData>{
    'grocery-kirana': LucideIcons.shoppingBasket,
    'fruits-vegetables': LucideIcons.apple,
    'pharmacy-chemist': LucideIcons.pill,
    'electronics-mobiles': LucideIcons.smartphone,
    'fashion-clothing': LucideIcons.shirt,
    'footwear': LucideIcons.footprints,
    'hardware-paints': LucideIcons.hammer,
    'home-decor': LucideIcons.sofa,
    'stationery-books': LucideIcons.bookOpen,
    'bakery-sweets': LucideIcons.cake,
    'restaurant-food': LucideIcons.utensils,
    'cafe-beverages': LucideIcons.coffee,
    'jewellery': LucideIcons.gem,
    'gifts-flowers': LucideIcons.gift,
    'hotels-stays': LucideIcons.building,
    'pg-rooms': LucideIcons.bed,
    'plumbers': LucideIcons.wrench,
    'electricians': LucideIcons.zap,
    'carpenters-furniture': LucideIcons.hammer,
    'salons-grooming': LucideIcons.sparkles,
    'tailoring-alterations': LucideIcons.scissors,
    'cooks-catering': LucideIcons.chefHat,
    'cleaning-pest-control': LucideIcons.sprayCan,
    'ac-appliance-repair': LucideIcons.airVent,
    'painters': LucideIcons.paintbrush,
    'movers-packers': LucideIcons.truck,
    'maid-labour': LucideIcons.users,
  };
}
