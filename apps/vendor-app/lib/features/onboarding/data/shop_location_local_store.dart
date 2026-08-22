import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/shop_location.dart';

const shopLocationStorageKey = 'vendor_shop_location';

class ShopLocationLocalStore {
  ShopLocationLocalStore(this._prefs);

  final SharedPreferences _prefs;

  ShopLocation? load() {
    final raw = _prefs.getString(shopLocationStorageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return ShopLocation.fromJson(json);
    } on FormatException {
      return null;
    }
  }

  Future<void> save(ShopLocation location) {
    return _prefs.setString(
      shopLocationStorageKey,
      jsonEncode(location.toJson()),
    );
  }

  Future<void> clear() => _prefs.remove(shopLocationStorageKey);
}

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main()',
  );
});

final shopLocationLocalStoreProvider = Provider<ShopLocationLocalStore>((ref) {
  return ShopLocationLocalStore(ref.watch(sharedPreferencesProvider));
});
