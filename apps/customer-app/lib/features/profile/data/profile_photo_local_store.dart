import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';
import 'wallet_local_store.dart';

const customerProfilePhotoCacheKey = 'customer_profile_photo_cache_v1';

class CachedProfilePhoto {
  const CachedProfilePhoto({
    required this.userId,
    this.profileImageUrl,
    this.localFilePath,
    this.syncedAt,
  });

  final String userId;
  final String? profileImageUrl;
  final String? localFilePath;
  final DateTime? syncedAt;

  bool get hasLocalFile {
    final path = localFilePath;
    if (path == null || path.isEmpty) return false;
    return File(path).existsSync();
  }

  String? get displayUrl {
    if (hasLocalFile) {
      return Uri.file(localFilePath!).toString();
    }
    final remote = profileImageUrl;
    if (remote == null || remote.isEmpty) {
      return null;
    }
    return remote;
  }
}

class ProfilePhotoLocalStore {
  ProfilePhotoLocalStore(this._prefs);

  final SharedPreferences _prefs;

  String? get sessionUserId => _prefs.getString(customerSessionUserIdKey);

  CachedProfilePhoto? loadForActiveSession() {
    final userId = sessionUserId;
    if (userId == null || userId.isEmpty) {
      return null;
    }
    return _loadIfMatchesUser(userId);
  }

  CachedProfilePhoto? _loadIfMatchesUser(String userId) {
    if (!_prefs.containsKey(customerProfilePhotoCacheKey)) {
      return null;
    }
    final raw = _prefs.getString(customerProfilePhotoCacheKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final cachedUserId = decoded['userId'] as String? ?? '';
      if (cachedUserId != userId) {
        return null;
      }
      return CachedProfilePhoto(
        userId: cachedUserId,
        profileImageUrl: decoded['profileImageUrl'] as String?,
        localFilePath: decoded['localFilePath'] as String?,
        syncedAt: DateTime.tryParse(decoded['syncedAt'] as String? ?? ''),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save({
    required String userId,
    String? profileImageUrl,
    List<int>? imageBytes,
    String? localFilePath,
  }) async {
    if (userId.isEmpty) return;

    String? savedPath = localFilePath;
    if (imageBytes != null && imageBytes.isNotEmpty) {
      final file = await _avatarFile(userId);
      if (file != null) {
        await file.writeAsBytes(imageBytes, flush: true);
        savedPath = file.path;
      }
    }

    final trimmedUrl = profileImageUrl?.trim();
    final payload = <String, dynamic>{
      'userId': userId,
      'profileImageUrl': trimmedUrl != null && trimmedUrl.isNotEmpty
          ? trimmedUrl
          : null,
      'localFilePath': savedPath,
      'syncedAt': DateTime.now().toUtc().toIso8601String(),
    };
    await _prefs.setString(customerProfilePhotoCacheKey, jsonEncode(payload));
    await _prefs.setString(customerSessionUserIdKey, userId);
  }

  Future<void> prepareSessionUser(String userId) async {
    if (userId.isEmpty) return;
    final current = sessionUserId;
    if (current != null && current.isNotEmpty && current != userId) {
      await clear();
    }
  }

  Future<void> clear() async {
    final userId = sessionUserId;
    final cached = userId != null && userId.isNotEmpty
        ? _loadIfMatchesUser(userId)
        : null;
    await _prefs.remove(customerProfilePhotoCacheKey);
    final path = cached?.localFilePath;
    if (path != null && path.isNotEmpty) {
      try {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }
  }

  Future<File?> _avatarFile(String userId) async {
    try {
      final dir = await getApplicationSupportDirectory();
      final avatars = Directory('${dir.path}/profile_avatars');
      if (!await avatars.exists()) {
        await avatars.create(recursive: true);
      }
      final safeId = userId.replaceAll(RegExp(r'[^\w-]'), '_');
      return File('${avatars.path}/$safeId.jpg');
    } catch (_) {
      return null;
    }
  }
}

final profilePhotoLocalStoreProvider = Provider<ProfilePhotoLocalStore>((ref) {
  return ProfilePhotoLocalStore(ref.watch(sharedPreferencesProvider));
});
