import 'package:customer_app/features/products/data/products_mock_data.dart';
import 'package:customer_app/features/profile/application/profile_provider.dart';
import 'package:customer_app/features/profile/data/profile_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_profile_repository.dart';

void main() {
  test('toggleWishlist adds and removes a product', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(profileProvider.notifier);
    final product = ProductsMockData.detailFor('wireless-earbuds');
    final item = WishlistItem.fromProduct(product);

    expect(notifier.isWishlisted(product.id), isFalse);

    expect(notifier.toggleWishlist(item), isTrue);
    expect(notifier.isWishlisted(product.id), isTrue);
    expect(
      container
          .read(profileProvider)
          .wishlist
          .any((entry) => entry.productId == product.id),
      isTrue,
    );

    expect(notifier.toggleWishlist(item), isFalse);
    expect(notifier.isWishlisted(product.id), isFalse);
  });

  test('fromProduct copies sale price, shop, and discount', () {
    final product = ProductsMockData.detailFor('iphone-15');
    final item = WishlistItem.fromProduct(product);

    expect(item.productId, product.id);
    expect(item.storeName, product.seller.name);
    expect(item.shopId, product.seller.shopId);
    expect(item.salePriceLabel, product.salePrice);
    expect(item.mrpLabel, product.mrp);
    expect(item.hasDiscount, isTrue);
  });

  test('saveProfileDetails saves email, gender, and date of birth', () async {
    final container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      ],
    );
    addTearDown(container.dispose);

    final bornOn = DateTime(1998, 4, 12);
    await container.read(profileProvider.notifier).saveProfileDetails(
          name: 'Rahul Sharma',
          email: 'rahul.sharma@email.com',
          gender: 'Male',
          dateOfBirth: bornOn,
        );

    final profile = container.read(profileProvider);
    expect(profile.name, 'Rahul Sharma');
    expect(profile.email, 'rahul.sharma@email.com');
    expect(profile.gender, 'Male');
    expect(profile.dateOfBirth, bornOn);
  });
}
