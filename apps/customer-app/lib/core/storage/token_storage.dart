import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TokenStorage {
  TokenStorage(
    this._prefs, {
    FlutterSecureStorage? secureStorage,
  }) : _secure = secureStorage ?? const FlutterSecureStorage();

  static const _accessTokenKey = 'auth_access_token';
  static const _refreshTokenKey = 'auth_refresh_token';

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  String? _accessToken;
  String? _refreshToken;
  bool _hydrated = false;

  /// Sync snapshot for routing. Prefers in-memory values, then unmigrated prefs.
  String? get accessTokenOrNull =>
      _accessToken ?? _prefs.getString(_accessTokenKey);

  String? get refreshTokenOrNull =>
      _refreshToken ?? _prefs.getString(_refreshTokenKey);

  Future<String?> getAccessToken() async {
    await hydrate();
    return _accessToken;
  }

  Future<String?> getRefreshToken() async {
    await hydrate();
    return _refreshToken;
  }

  /// Loads secure storage and moves any legacy SharedPreferences tokens once.
  Future<void> hydrate() async {
    if (_hydrated) return;
    await migrateFromLegacyIfNeeded();
    _accessToken = await _secure.read(key: _accessTokenKey);
    _refreshToken = await _secure.read(key: _refreshTokenKey);
    _hydrated = true;
  }

  Future<void> migrateFromLegacyIfNeeded() async {
    final legacyAccess = _prefs.getString(_accessTokenKey);
    final legacyRefresh = _prefs.getString(_refreshTokenKey);
    final hasLegacy = (legacyAccess != null && legacyAccess.isNotEmpty) ||
        (legacyRefresh != null && legacyRefresh.isNotEmpty);
    if (!hasLegacy) return;

    if (legacyAccess != null && legacyAccess.isNotEmpty) {
      await _secure.write(key: _accessTokenKey, value: legacyAccess);
    }
    if (legacyRefresh != null && legacyRefresh.isNotEmpty) {
      await _secure.write(key: _refreshTokenKey, value: legacyRefresh);
    }
    await _prefs.remove(_accessTokenKey);
    await _prefs.remove(_refreshTokenKey);
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _secure.write(key: _accessTokenKey, value: accessToken);
    await _secure.write(key: _refreshTokenKey, value: refreshToken);
    await _prefs.remove(_accessTokenKey);
    await _prefs.remove(_refreshTokenKey);
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _hydrated = true;
  }

  Future<void> clear() async {
    await _secure.delete(key: _accessTokenKey);
    await _secure.delete(key: _refreshTokenKey);
    await _prefs.remove(_accessTokenKey);
    await _prefs.remove(_refreshTokenKey);
    _accessToken = null;
    _refreshToken = null;
    _hydrated = true;
  }
}
