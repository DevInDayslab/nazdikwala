import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/products/data/products_mock_data.dart';
import 'package:customer_app/features/profile/application/profile_provider.dart';
import 'package:customer_app/features/profile/data/profile_models.dart';
import 'package:customer_app/features/profile/data/wishlist_local_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('product wishlist survives a new ProfileNotifier', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final first = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(first.dispose);

    final item = WishlistItem.fromProduct(
      ProductsMockData.detailFor('wireless-earbuds'),
    );
    expect(first.read(profileProvider.notifier).toggleWishlist(item), isTrue);
    expect(prefs.containsKey(productWishlistStorageKey), isTrue);

    final second = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(second.dispose);

    expect(
      second.read(profileProvider.notifier).isWishlisted(item.productId),
      isTrue,
    );
    expect(second.read(profileProvider).wishlist, isNotEmpty);
  });
}
