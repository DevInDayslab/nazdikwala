import 'package:flutter/material.dart';

import '../../products/data/product_models.dart';
import '../../products/data/products_mock_data.dart';
import 'shops_models.dart';

enum CatalogueSortType { relevance, priceLowToHigh, priceHighToLow, rating }

class ShopCatalogueCategory {
  const ShopCatalogueCategory({
    required this.id,
    required this.label,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
  });

  static const allId = 'all';

  final String id;
  final String label;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;

  bool get isAll => id == allId;
}

class ShopCatalogueProduct {
  const ShopCatalogueProduct({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryLabel,
    required this.salePrice,
    required this.mrp,
    required this.discountPercent,
    required this.imageColor,
    required this.placeholderIcon,
    this.quantityLabel,
    this.imageUrl,
    this.rating,
    this.reviewCountLabel,
    this.etaLabel,
    this.promoLabel,
    this.stockLeft,
    this.optionCount,
    this.galleryCount = 1,
    this.isVeg,
    this.isAd = false,
  });

  final String id;
  final String name;
  final String categoryId;
  final String categoryLabel;
  final String salePrice;
  final String mrp;
  final int discountPercent;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? quantityLabel;
  final String? imageUrl;
  final double? rating;
  final String? reviewCountLabel;
  final String? etaLabel;
  final String? promoLabel;
  final int? stockLeft;
  final int? optionCount;
  final int galleryCount;
  final bool? isVeg;
  final bool isAd;

  bool get hasDiscount => discountPercent > 0 && salePrice != mrp;

  int get saleAmount {
    final digits = salePrice.replaceAll(RegExp(r'[^\d]'), '');
    return int.tryParse(digits) ?? 0;
  }

  ProductDetail toProductDetail(ShopItem shop) {
    final existing = ProductsMockData.tryDetailFor(id);
    if (existing != null) return existing;

    return ProductDetail(
      id: id,
      name: name,
      subtitle: quantityLabel ?? categoryLabel,
      breadcrumbs: ['Home', shop.category ?? 'Shop', categoryLabel, name],
      imageColor: imageColor,
      placeholderIcon: placeholderIcon,
      imageUrl: imageUrl,
      galleryImageUrls: [?imageUrl],
      mrp: mrp,
      salePrice: salePrice,
      discountPercent: discountPercent,
      savingsLabel: hasDiscount ? '$discountPercent% OFF on MRP' : '',
      rating: rating ?? shop.rating ?? 4.4,
      reviewCount: _parseReviewCount(reviewCountLabel),
      seller: ProductSellerInfo(
        shopId: shop.id,
        name: shop.name,
        rating: shop.rating ?? 4.4,
        distance: shop.distance ?? '',
        imageUrl: shop.imageUrl,
        imageColor: shop.imageColor,
        placeholderIcon: shop.placeholderIcon,
        latitude: shop.latitude,
        longitude: shop.longitude,
        address: shop.address,
        locality: shop.locality,
      ),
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
      quantityLabel: quantityLabel,
      highlights: [
        ProductSpec(label: 'Shop', value: shop.name),
        ProductSpec(label: 'Category', value: categoryLabel),
        if (quantityLabel != null)
          ProductSpec(label: 'Quantity', value: quantityLabel!),
      ],
      information:
          '$name from ${shop.name}. Pickup and local delivery where available.',
      returnPolicyLabel: _returnPolicyFor(shop.category),
    );
  }

  static String _returnPolicyFor(String? category) {
    final value = category?.toLowerCase() ?? '';
    if (value.contains('grocery') ||
        value.contains('food') ||
        value.contains('vegetable')) {
      return 'No return or replacement';
    }
    return '7-day replacement';
  }

  static int _parseReviewCount(String? label) {
    if (label == null) return 0;
    final normalized = label.toLowerCase().trim();
    final value =
        double.tryParse(normalized.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
    if (normalized.contains('lac')) return (value * 100000).round();
    if (normalized.contains('k')) return (value * 1000).round();
    return value.round();
  }
}

class ShopCatalogue {
  const ShopCatalogue({
    required this.shop,
    required this.categories,
    required this.products,
    this.freeDeliveryMin = 149,
    this.showVegFilter = false,
  });

  final ShopItem shop;
  final List<ShopCatalogueCategory> categories;
  final List<ShopCatalogueProduct> products;
  final int freeDeliveryMin;
  final bool showVegFilter;
}

abstract final class ShopCatalogueQuery {
  static List<ShopCatalogueProduct> apply({
    required List<ShopCatalogueProduct> products,
    String categoryId = ShopCatalogueCategory.allId,
    String query = '',
    bool vegOnly = false,
    bool offersOnly = false,
    CatalogueSortType sort = CatalogueSortType.relevance,
  }) {
    final needle = query.trim().toLowerCase();
    var result = products.where((product) {
      if (categoryId != ShopCatalogueCategory.allId &&
          product.categoryId != categoryId) {
        return false;
      }
      if (vegOnly && product.isVeg != true) return false;
      if (offersOnly && !product.hasDiscount) return false;
      if (needle.isNotEmpty &&
          !product.name.toLowerCase().contains(needle) &&
          !(product.quantityLabel?.toLowerCase().contains(needle) ?? false)) {
        return false;
      }
      return true;
    }).toList();

    switch (sort) {
      case CatalogueSortType.relevance:
        break;
      case CatalogueSortType.priceLowToHigh:
        result.sort((a, b) => a.saleAmount.compareTo(b.saleAmount));
      case CatalogueSortType.priceHighToLow:
        result.sort((a, b) => b.saleAmount.compareTo(a.saleAmount));
      case CatalogueSortType.rating:
        result.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    }
    return result;
  }
}
