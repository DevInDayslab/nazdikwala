import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';

const vendorBrandingStorageKey = 'vendor_branding_local_v1';

enum VendorBrandingSlot { cover, profile }

class VendorBrandingPaths {
  const VendorBrandingPaths({this.coverImagePath, this.profileImagePath});

  final String? coverImagePath;
  final String? profileImagePath;

  bool get isEmpty =>
      (coverImagePath == null || coverImagePath!.isEmpty) &&
      (profileImagePath == null || profileImagePath!.isEmpty);
}

class VendorBrandingLocalState {
  const VendorBrandingLocalState({
    this.coverImagePath,
    this.profileImagePath,
    this.coverPendingUpload = false,
    this.profilePendingUpload = false,
  });

  final String? coverImagePath;
  final String? profileImagePath;
  final bool coverPendingUpload;
  final bool profilePendingUpload;

  VendorBrandingPaths get paths => VendorBrandingPaths(
        coverImagePath: coverImagePath,
        profileImagePath: profileImagePath,
      );

  bool get isEmpty => paths.isEmpty;

  bool get hasPendingUpload => coverPendingUpload || profilePendingUpload;
}

class VendorBrandingLocalStore {
  VendorBrandingLocalStore(this._prefs);

  final SharedPreferences _prefs;

  Future<VendorBrandingPaths> read() async {
    final state = await readState();
    return state.paths;
  }

  Future<VendorBrandingLocalState> readState() async {
    final stored = _readStored();
    final cover =
        await _existingPath(stored.coverImagePath) ??
        await _latestDurableFile('cover');
    final profile =
        await _existingPath(stored.profileImagePath) ??
        await _latestDurableFile('profile');
    return VendorBrandingLocalState(
      coverImagePath: cover,
      profileImagePath: profile,
      coverPendingUpload:
          stored.coverPendingUpload && cover != null && cover.isNotEmpty,
      profilePendingUpload:
          stored.profilePendingUpload && profile != null && profile.isNotEmpty,
    );
  }

  VendorBrandingLocalState _readStored() {
    final raw = _prefs.getString(vendorBrandingStorageKey);
    if (raw == null || raw.isEmpty) return const VendorBrandingLocalState();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const VendorBrandingLocalState();
      return VendorBrandingLocalState(
        coverImagePath: decoded['coverImagePath'] as String?,
        profileImagePath: decoded['profileImagePath'] as String?,
        coverPendingUpload: decoded['coverPendingUpload'] == true,
        profilePendingUpload: decoded['profilePendingUpload'] == true,
      );
    } catch (_) {
      return const VendorBrandingLocalState();
    }
  }

  Future<void> saveState(VendorBrandingLocalState state) async {
    if (state.isEmpty && !state.hasPendingUpload) {
      await _prefs.remove(vendorBrandingStorageKey);
      return;
    }
    await _prefs.setString(
      vendorBrandingStorageKey,
      jsonEncode({
        if (state.coverImagePath != null) 'coverImagePath': state.coverImagePath,
        if (state.profileImagePath != null)
          'profileImagePath': state.profileImagePath,
        if (state.coverPendingUpload) 'coverPendingUpload': true,
        if (state.profilePendingUpload) 'profilePendingUpload': true,
      }),
    );
  }

  Future<void> save(VendorBrandingPaths paths) async {
    final existing = _readStored();
    await saveState(
      VendorBrandingLocalState(
        coverImagePath: paths.coverImagePath ?? existing.coverImagePath,
        profileImagePath: paths.profileImagePath ?? existing.profileImagePath,
        coverPendingUpload: existing.coverPendingUpload,
        profilePendingUpload: existing.profilePendingUpload,
      ),
    );
  }

  Future<void> clear() => _prefs.remove(vendorBrandingStorageKey);

  Future<void> markSlotPending(VendorBrandingSlot slot) async {
    final state = await readState();
    final next = switch (slot) {
      VendorBrandingSlot.cover => VendorBrandingLocalState(
          coverImagePath: state.coverImagePath,
          profileImagePath: state.profileImagePath,
          coverPendingUpload: true,
          profilePendingUpload: state.profilePendingUpload,
        ),
      VendorBrandingSlot.profile => VendorBrandingLocalState(
          coverImagePath: state.coverImagePath,
          profileImagePath: state.profileImagePath,
          coverPendingUpload: state.coverPendingUpload,
          profilePendingUpload: true,
        ),
    };
    await saveState(next);
  }

  Future<void> markSlotSynced(VendorBrandingSlot slot) async {
    final state = await readState();
    final next = switch (slot) {
      VendorBrandingSlot.cover => VendorBrandingLocalState(
          coverImagePath: state.coverImagePath,
          profileImagePath: state.profileImagePath,
          coverPendingUpload: false,
          profilePendingUpload: state.profilePendingUpload,
        ),
      VendorBrandingSlot.profile => VendorBrandingLocalState(
          coverImagePath: state.coverImagePath,
          profileImagePath: state.profileImagePath,
          coverPendingUpload: state.coverPendingUpload,
          profilePendingUpload: false,
        ),
    };
    await saveState(next);
  }

  /// Copies picker/temp files into app documents so launch can still upload.
  Future<VendorBrandingPaths> persistDurable(
    VendorBrandingPaths incoming,
  ) async {
    final existing = await readState();
    final coverPath = await _resolveDurable(
      incoming: incoming.coverImagePath,
      existing: existing.coverImagePath,
      prefix: 'cover',
    );
    final profilePath = await _resolveDurable(
      incoming: incoming.profileImagePath,
      existing: existing.profileImagePath,
      prefix: 'profile',
    );
    final coverChanged =
        incoming.coverImagePath != null &&
        coverPath != null &&
        coverPath != existing.coverImagePath;
    final profileChanged =
        incoming.profileImagePath != null &&
        profilePath != null &&
        profilePath != existing.profileImagePath;

    final state = VendorBrandingLocalState(
      coverImagePath: coverPath ?? existing.coverImagePath,
      profileImagePath: profilePath ?? existing.profileImagePath,
      coverPendingUpload: coverChanged || existing.coverPendingUpload,
      profilePendingUpload: profileChanged || existing.profilePendingUpload,
    );
    await saveState(state);
    return state.paths;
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
