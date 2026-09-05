import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/local_preferences.dart';

const vendorBrandingStorageKey = 'vendor_branding_local_v1';

class VendorBrandingPaths {
  const VendorBrandingPaths({
    this.coverImagePath,
    this.profileImagePath,
  });

  final String? coverImagePath;
  final String? profileImagePath;

  bool get isEmpty =>
      (coverImagePath == null || coverImagePath!.isEmpty) &&
      (profileImagePath == null || profileImagePath!.isEmpty);
}

class VendorBrandingLocalStore {
  VendorBrandingLocalStore(this._prefs);

  final SharedPreferences _prefs;

  Future<VendorBrandingPaths> read() async {
    final raw = _prefs.getString(vendorBrandingStorageKey);
    if (raw == null || raw.isEmpty) return const VendorBrandingPaths();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const VendorBrandingPaths();
      return VendorBrandingPaths(
        coverImagePath: decoded['coverImagePath'] as String?,
        profileImagePath: decoded['profileImagePath'] as String?,
      );
    } catch (_) {
      return const VendorBrandingPaths();
    }
  }

  Future<void> save(VendorBrandingPaths paths) async {
    if (paths.isEmpty) {
      await _prefs.remove(vendorBrandingStorageKey);
      return;
    }
    await _prefs.setString(
      vendorBrandingStorageKey,
      jsonEncode({
        if (paths.coverImagePath != null)
          'coverImagePath': paths.coverImagePath,
        if (paths.profileImagePath != null)
          'profileImagePath': paths.profileImagePath,
      }),
    );
  }

  Future<void> clear() => _prefs.remove(vendorBrandingStorageKey);
}

final vendorBrandingLocalStoreProvider = Provider<VendorBrandingLocalStore>(
  (ref) => VendorBrandingLocalStore(ref.watch(sharedPreferencesProvider)),
);

final vendorBrandingPathsProvider = FutureProvider<VendorBrandingPaths>(
  (ref) => ref.watch(vendorBrandingLocalStoreProvider).read(),
);

String? pickBrandingImage({
  String? apiUrl,
  String? localPath,
  String? fallbackAsset,
}) {
  if (apiUrl != null && apiUrl.isNotEmpty) return apiUrl;
  if (localPath != null && localPath.isNotEmpty) return localPath;
  return fallbackAsset;
}
