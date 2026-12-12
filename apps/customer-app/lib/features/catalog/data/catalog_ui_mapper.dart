import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../products/data/product_models.dart';
import '../../shops/data/shop_catalogue_models.dart';
import '../../shops/data/shops_models.dart';
import 'catalog_models.dart';

abstract final class CatalogUiMapper {
  static String _formatMinor(int minor) => '₹${(minor / 100).round()}';

  static Color _colorFor(String seed) {
    final hash = seed.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    final palette = [
      const Color(0xFF7C2D12),
      const Color(0xFF065F46),
      const Color(0xFF334155),
      const Color(0xFF7C3AED),
      const Color(0xFF1D4ED8),
    ];
    return palette[hash % palette.length];
  }

  static ShopCatalogue toShopCatalogue({
    required ShopItem shop,
    required VendorCatalogue catalogue,
    required VendorStorefront storefront,
  }) {
    final products = catalogue.allProducts;
    final sectionCategories = storefront.sections
        .map(
          (section) => ShopCatalogueCategory(
            id: section.id,
            label: section.name,
            imageColor: _colorFor(section.id),
            placeholderIcon: LucideIcons.layoutGrid,
            imageUrl: section.imageUrl,
          ),
        )
        .toList();

    final categories = [
      ShopCatalogueCategory(
        id: ShopCatalogueCategory.allId,
        label: 'All',
        imageColor: _colorFor(shop.id),
        placeholderIcon: LucideIcons.layoutGrid,
      ),
      ...sectionCategories,
    ];

    return ShopCatalogue(
      shop: shop,
      categories: categories,
      products: products.map((product) => toCatalogueProduct(product)).toList(),
      freeDeliveryMin: (storefront.freeDeliveryMinMinor / 100).round(),
      showVegFilter: storefront.showVegFilter,
    );
  }

  static ShopProductPreview toShopServicePreview(
    CatalogServiceItem service, {
    String? category,
  }) {
    return ShopProductPreview(
      category: category,
      id: service.id,
      name: service.name,
      price: _formatMinor(service.priceMinor),
      imageColor: _colorFor(service.id),
      placeholderIcon: LucideIcons.sparkles,
      imageUrl: service.imageUrl,
    );
  }

  /// Service previews tagged with the name of the section they sit in.
  static List<ShopProductPreview> toShopServicePreviews(
    VendorServiceCatalogue catalogue,
  ) {
    if (catalogue.services.isNotEmpty) {
      return catalogue.services.map(toShopServicePreview).toList();
    }
    return [
      for (final group in catalogue.sections)
        for (final service in group.services)
          toShopServicePreview(service, category: group.section.name),
      ...catalogue.unsectionedServices.map(toShopServicePreview),
    ];
  }

  static ShopCatalogueProduct toCatalogueProduct(CatalogProduct product) {
    return ShopCatalogueProduct(
      id: product.id,
      name: product.name,
      categoryId: product.catalogSectionId ?? ShopCatalogueCategory.allId,
      categoryLabel: product.catalogSectionName ?? 'All',
      salePrice: _formatMinor(product.priceMinor),
      mrp: _formatMinor(product.mrpMinor),
      discountPercent: product.discountPercent,
      imageColor: _colorFor(product.id),
      placeholderIcon: LucideIcons.package,
      quantityLabel: product.quantityLabel,
      imageUrl: product.imageUrl,
      rating: product.rating,
      reviewCountLabel: product.reviewCount > 0
          ? '${product.reviewCount}'
          : null,
      promoLabel: product.discountPercent > 0
          ? '${product.discountPercent}% OFF'
          : null,
      stockLeft: product.isAvailable ? product.stockLeft : 0,
      isVeg: product.isVeg,
    );
  }

  static ProductDetail toProductDetailFromCatalogProduct({
    required CatalogProduct product,
    required ShopItem shop,
  }) {
    return ProductDetail(
      id: product.id,
      name: product.name,
      subtitle: product.subtitle ?? product.catalogSectionName ?? '',
      breadcrumbs: [
        'Home',
        shop.category ?? 'Shop',
        product.catalogSectionName ?? 'Catalogue',
        product.name,
      ],
      imageColor: _colorFor(product.id),
      placeholderIcon: LucideIcons.package,
      imageUrl: product.imageUrl,
      galleryImageUrls: product.galleryImageUrls.isNotEmpty
          ? product.galleryImageUrls
          : [?product.imageUrl],
      mrp: _formatMinor(product.mrpMinor),
      salePrice: _formatMinor(product.priceMinor),
      discountPercent: product.discountPercent,
      savingsLabel: product.discountPercent > 0
          ? '${product.discountPercent}% OFF on MRP'
          : '',
      rating: product.rating,
      reviewCount: product.reviewCount,
      seller: _sellerInfo(shop, rating: product.rating),
      fulfillmentOptions: [
        const ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        if (shop.supportsDelivery)
          const ProductFulfillmentOption(
            type: ProductFulfillmentType.delivery,
            title: 'Delivery by Seller',
            subtitle: 'Local delivery where available',
          ),
      ],
      quantityLabel: product.quantityLabel,
      highlights: [
        ProductSpec(label: 'Shop', value: shop.name),
        if (product.catalogSectionName != null)
          ProductSpec(label: 'Section', value: product.catalogSectionName!),
        if (product.quantityLabel != null)
          ProductSpec(label: 'Quantity', value: product.quantityLabel!),
      ],
      information: '${product.name} from ${shop.name}.',
      returnPolicyLabel: _returnPolicyFor(shop.category),
      isAvailable: product.isAvailable,
    );
  }

  static ProductDetail toProductDetail({
    required ProductDetailResponse product,
    required ShopItem shop,
  }) {
    final highlights = product.highlights
        .map((entry) => ProductSpec(label: entry.key, value: entry.value))
        .toList();

    final fulfillmentOptions = product.fulfillmentOptions.map((option) {
      final type = option['type'] == 'delivery'
          ? ProductFulfillmentType.delivery
          : ProductFulfillmentType.pickup;
      return ProductFulfillmentOption(
        type: type,
        title: option['title'] as String? ?? '',
        subtitle: option['subtitle'] as String? ?? '',
      );
    }).toList();

    return ProductDetail(
      id: product.id,
      name: product.name,
      subtitle: product.subtitle ?? product.catalogSectionName ?? '',
      breadcrumbs: [
        'Home',
        shop.category ?? 'Shop',
        product.catalogSectionName ?? 'Catalogue',
        product.name,
      ],
      imageColor: _colorFor(product.id),
      placeholderIcon: LucideIcons.package,
      imageUrl: product.imageUrl,
      galleryImageUrls: product.galleryImageUrls.isNotEmpty
          ? product.galleryImageUrls
          : [?product.imageUrl],
      mrp: _formatMinor(product.mrpMinor),
      salePrice: _formatMinor(product.priceMinor),
      discountPercent: product.discountPercent,
      savingsLabel: product.discountPercent > 0
          ? '${product.discountPercent}% OFF on MRP'
          : '',
      rating: product.rating,
      reviewCount: product.reviewCount,
      seller: _sellerInfo(shop, rating: product.rating),
      fulfillmentOptions: fulfillmentOptions.isNotEmpty
          ? fulfillmentOptions
          : [
              const ProductFulfillmentOption(
                type: ProductFulfillmentType.pickup,
                title: 'Pickup by Self',
                subtitle: 'No delivery charges',
              ),
              if (shop.supportsDelivery)
                const ProductFulfillmentOption(
                  type: ProductFulfillmentType.delivery,
                  title: 'Delivery by Seller',
                  subtitle: 'Local delivery where available',
                ),
            ],
      quantityLabel: product.quantityLabel,
      highlights: highlights,
      information:
          product.information ??
          product.description ??
          '${product.name} from ${shop.name}.',
      returnPolicyLabel:
          product.returnPolicyLabel ?? _returnPolicyFor(shop.category),
      isAvailable: product.isAvailable,
      priceHistory: product.priceHistory
          .map(
            (entry) => ProductPriceHistoryPoint(
              priceMinor: entry.priceMinor,
              mrpMinor: entry.mrpMinor,
              effectiveFrom:
                  DateTime.tryParse(entry.effectiveFrom) ?? DateTime.now(),
              effectiveTo: entry.effectiveTo == null
                  ? null
                  : DateTime.tryParse(entry.effectiveTo!),
            ),
          )
          .toList(),
      nearbySellers: product.nearbySellers
          .map(
            (seller) => NearbySkuSeller(
              productId: seller.productId,
              vendorId: seller.vendorId,
              vendorName: seller.vendorName,
              priceMinor: seller.priceMinor,
              mrpMinor: seller.mrpMinor,
              distanceMeters: seller.distanceMeters,
            ),
          )
          .toList(),
    );
  }

  static ProductSellerInfo _sellerInfo(ShopItem shop, {double? rating}) {
    return ProductSellerInfo(
      shopId: shop.id,
      name: shop.name,
      rating: shop.rating ?? rating ?? 4.4,
      distance: shop.distance ?? '',
      imageUrl: shop.imageUrl,
      imageColor: shop.imageColor,
      placeholderIcon: shop.placeholderIcon,
      latitude: shop.latitude,
      longitude: shop.longitude,
      address: shop.address,
      locality: shop.locality,
    );
  }

  static String _returnPolicyFor(String? category) {
    final value = category?.toLowerCase() ?? '';
    if (value.contains('grocery') ||
        value.contains('food') ||
        value.contains('restaurant')) {
      return 'No return or replacement';
    }
    return '7-day replacement';
  }
}
