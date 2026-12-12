import 'package:customer_app/features/search/data/search_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SearchResultItem _item({
  required String name,
  String? shopId,
  String? productId,
  String? adId,
}) {
  return SearchResultItem(
    name: name,
    specification: 'Shop',
    price: 'Visit',
    sellerName: name,
    sellerRating: 4,
    distance: '100 m',
    imageColor: const Color(0xFF000000),
    placeholderIcon: Icons.store,
    shopId: shopId,
    productId: productId,
    adId: adId,
  );
}

void main() {
  test('product hits come first and skip vendor cards already shown', () {
    final merged = mergeSearchShopResults(
      products: [
        _item(name: 'Atta', shopId: 'shop-1', productId: 'p1'),
        _item(name: 'Maida', shopId: 'shop-1', productId: 'p2'),
      ],
      vendors: [
        _item(name: 'Kirana One', shopId: 'shop-1'),
        _item(name: 'Kirana Two', shopId: 'shop-2'),
      ],
    );

    expect(merged.map((item) => item.name), ['Atta', 'Maida', 'Kirana Two']);
    expect(merged.map((item) => item.shopId).toSet(), {'shop-1', 'shop-2'});
  });

  test('free merge keeps at most 10 unique shops', () {
    final products = [
      for (var i = 0; i < 12; i++)
        _item(name: 'Item $i', shopId: 'shop-$i', productId: 'p-$i'),
    ];
    final vendors = [
      for (var i = 0; i < 12; i++) _item(name: 'Shop $i', shopId: 'shop-$i'),
    ];

    final merged = mergeSearchShopResults(products: products, vendors: vendors);

    expect(
      merged.map((item) => item.shopId).toSet(),
      hasLength(kSearchFreeShopLimit),
    );
    expect(merged.every((item) => item.productId != null), isTrue);
    expect(merged.any((item) => item.shopId == 'shop-10'), isFalse);
  });

  test('premium merge does not cap unique shops', () {
    final vendors = [
      for (var i = 0; i < 12; i++) _item(name: 'Shop $i', shopId: 'shop-$i'),
    ];

    final merged = mergeSearchShopResults(
      products: const [],
      vendors: vendors,
      capUniqueShops: false,
    );

    expect(merged, hasLength(12));
  });

  test(
    'sponsored insert still stays within 10 unique shops for free users',
    () {
      final vendors = [
        for (var i = 0; i < 10; i++) _item(name: 'Shop $i', shopId: 'shop-$i'),
      ];
      final sponsored = [
        _item(
          name: 'Ad Shop',
          shopId: 'shop-ad',
          productId: 'ad-p',
          adId: 'ad-1',
        ),
        _item(
          name: 'Shop 0 Ad',
          shopId: 'shop-0',
          productId: 'ad-p-0',
          adId: 'ad-2',
        ),
      ];

      final merged = mergeSearchShopResults(
        products: const [],
        vendors: vendors,
        sponsored: sponsored,
      );

      expect(
        merged.map((item) => item.shopId).toSet(),
        hasLength(kSearchFreeShopLimit),
      );
      expect(merged.any((item) => item.shopId == 'shop-ad'), isFalse);
      expect(merged.any((item) => item.adId == 'ad-2'), isTrue);
    },
  );
}
