import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';

const vendorBrandingStorageKey = 'vendor_branding_local_v1';

class VendorBrandingPaths {
  const VendorBrandingPaths({this.coverImagePath, this.profileImagePath});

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
    final stored = _readPrefs();
    final cover =
        await _existingPath(stored.coverImagePath) ??
        await _latestDurableFile('cover');
    final profile =
        await _existingPath(stored.profileImagePath) ??
        await _latestDurableFile('profile');
    return VendorBrandingPaths(
      coverImagePath: cover,
      profileImagePath: profile,
    );
  }

  VendorBrandingPaths _readPrefs() {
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
  Future<VendorBrandingPaths> persistDurable(
    VendorBrandingPaths incoming,
  ) async {
    final existing = await read();
    final paths = VendorBrandingPaths(
      coverImagePath: await _resolveDurable(
        incoming: incoming.coverImagePath,
        existing: existing.coverImagePath,
        prefix: 'cover',
      ),
      profileImagePath: await _resolveDurable(
        incoming: incoming.profileImagePath,
        existing: existing.profileImagePath,
        prefix: 'profile',
      ),
    );
    await save(paths);
    return paths;
  }
}

Future<String?> _existingPath(String? path) async {
  if (path == null || path.isEmpty) return null;
  return await File(path).exists() ? path : null;
}

Future<Directory> _brandingDir() async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/vendor_branding');
  await dir.create(recursive: true);
  return dir;
}

Future<String?> _latestDurableFile(String prefix) async {
  final dir = await _brandingDir();
  File? latest;
  DateTime? latestTime;
  await for (final entity in dir.list()) {
    if (entity is! File) continue;
    final name = entity.uri.pathSegments.last;
    if (name != '$prefix.jpg' && !name.startsWith('${prefix}_')) continue;
    final modified = (await entity.stat()).modified;
    if (latestTime == null || modified.isAfter(latestTime)) {
      latest = entity;
      latestTime = modified;
    }
  }
  return latest?.path;
}

Future<String?> _resolveDurable({
  required String? incoming,
  required String? existing,
  required String prefix,
}) async {
  final incomingPath = await _existingPath(incoming);
  final existingPath = await _existingPath(existing);

  if (incomingPath == null) return existingPath;
  if (incomingPath == existingPath) return existingPath;

  final dir = await _brandingDir();
  final dest = File(
    '${dir.path}/${prefix}_${DateTime.now().microsecondsSinceEpoch}.jpg',
  );
  await File(incomingPath).copy(dest.path);
  if (existingPath != null && existingPath != dest.path) {
    try {
      await File(existingPath).delete();
    } catch (_) {}
  }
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
  if (localPath != null &&
      localPath.isNotEmpty &&
      File(localPath).existsSync()) {
    return localPath;
  }
  if (apiUrl != null && apiUrl.isNotEmpty) return apiUrl;
  return fallbackAsset;
}
