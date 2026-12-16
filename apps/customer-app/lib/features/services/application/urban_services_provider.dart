import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../discovery/application/discovery_provider.dart';
import '../../discovery/data/discovery_models.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../catalog/application/catalog_provider.dart';
import '../../catalog/data/catalog_models.dart';
import '../data/services_models.dart';

final urbanServiceCategoriesProvider = FutureProvider<List<ServiceCategory>>((
  ref,
) async {
  final categories = await ref.watch(
    discoveryCategoriesProvider('SERVICE_PROVIDER').future,
  );
  return categories.map(ServicesUiMapper.toServiceCategory).toList();
});

final urbanServiceVendorsProvider =
    FutureProvider.family<List<DiscoveryVendor>, String?>((ref, categorySlug) {
      return ref
          .watch(
            discoveryResultProvider(
              DiscoveryQueryParams(
                category: categorySlug,
                vendorKind: 'SERVICE_PROVIDER',
                limit: 50,
              ),
            ).future,
          )
          .then((result) => result.vendors);
    });

/// Providers whose name, trade or offered job matches the typed text.
final urbanServiceSearchProvider = FutureProvider.autoDispose
    .family<List<DiscoveryVendor>, ({String? category, String query})>((
      ref,
      search,
    ) async {
      final result = await ref.watch(
        discoveryResultProvider(
          DiscoveryQueryParams(
            category: search.category,
            query: search.query,
            vendorKind: 'SERVICE_PROVIDER',
            limit: 50,
          ),
        ).future,
      );
      return result.vendors;
    });

final urbanVendorServicesProvider =
    FutureProvider.family<List<CatalogServiceItem>, String>((ref, vendorId) {
      return ref
          .watch(vendorServicesCatalogueProvider(vendorId).future)
          .then((catalogue) => catalogue.allServices);
    });

abstract final class ServicesUiMapper {
  static IconData iconForSlug(String? slug) {
    switch (slug) {
      case 'plumbers':
        return LucideIcons.wrench;
      case 'electricians':
        return LucideIcons.zap;
      case 'carpenters-furniture':
        return LucideIcons.hammer;
      case 'salons-grooming':
        return LucideIcons.sparkles;
      case 'tailoring-alterations':
        return LucideIcons.scissors;
      case 'cooks-catering':
        return LucideIcons.chefHat;
      case 'cleaning-pest-control':
        return LucideIcons.sparkles;
      case 'ac-appliance-repair':
        return LucideIcons.airVent;
      case 'painters':
        return LucideIcons.paintbrush;
      case 'movers-packers':
        return LucideIcons.truck;
      default:
        return LucideIcons.wrench;
    }
  }

  static ServiceCategory toServiceCategory(DiscoveryCategory category) {
    return ServiceCategory(
      id: category.slug,
      label: category.name,
      icon: iconForSlug(category.slug),
    );
  }

  static ServiceProvider toServiceProvider(DiscoveryVendor vendor) {
    final shop = VendorUiMapper.toShopItem(vendor);
    return ServiceProvider(
      id: vendor.id,
      name: vendor.name,
      rating: vendor.rating,
      reviewCount: vendor.reviewCount,
      isAvailableToday: vendor.isOpen,
      imageColor: shop.imageColor,
      imageUrl: vendor.imageUrl,
      phone: vendor.phone,
      categoryLabel: vendor.category,
    );
  }

  static List<ServicePricingItem> toPricingItems(
    List<CatalogServiceItem> services,
  ) {
    return services
        .map(
          (service) => ServicePricingItem(
            serviceId: service.id,
            label: service.name,
            price: (service.priceMinor / 100).round(),
          ),
        )
        .toList();
  }
}
