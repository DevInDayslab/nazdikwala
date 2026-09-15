import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  /// Copies picker/temp files into app documents so launch can still upload.
  Future<VendorBrandingPaths> persistDurable(VendorBrandingPaths incoming) async {
    final existing = await read();
    final paths = VendorBrandingPaths(
      coverImagePath: await _copyDurable(
        incoming.coverImagePath ?? existing.coverImagePath,
        'cover.jpg',
      ),
      profileImagePath: await _copyDurable(
        incoming.profileImagePath ?? existing.profileImagePath,
        'profile.jpg',
      ),
    );
    await save(paths);
    return paths;
  }
}

Future<String?> _copyDurable(String? sourcePath, String filename) async {
  if (sourcePath == null || sourcePath.isEmpty) return null;
  final source = File(sourcePath);
  if (!await source.exists()) return null;
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/vendor_branding');
  await dir.create(recursive: true);
  final dest = File('${dir.path}/$filename');
  if (source.path == dest.path) return dest.path;
  await source.copy(dest.path);
  return dest.path;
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
