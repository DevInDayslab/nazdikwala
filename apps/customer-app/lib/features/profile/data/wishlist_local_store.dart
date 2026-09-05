import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';
import 'profile_models.dart';

const productWishlistStorageKey = 'product_wishlist_v1';

class WishlistLocalStore {
  WishlistLocalStore(this._prefs);

  final SharedPreferences _prefs;

  List<WishlistItem>? load() {
    if (!_prefs.containsKey(productWishlistStorageKey)) {
      return null;
    }
    final raw = _prefs.getString(productWishlistStorageKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => WishlistItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> save(List<WishlistItem> items) {
    return _prefs.setString(
      productWishlistStorageKey,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }
}

final wishlistLocalStoreProvider = Provider<WishlistLocalStore>((ref) {
  return WishlistLocalStore(ref.watch(sharedPreferencesProvider));
});
