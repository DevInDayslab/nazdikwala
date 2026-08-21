import 'package:shared_preferences/shared_preferences.dart';

class TokenStorage {
  TokenStorage(this._prefs);

  static const _accessTokenKey = 'auth_access_token';
  static const _refreshTokenKey = 'auth_refresh_token';

  final SharedPreferences _prefs;

  String? get accessTokenOrNull => _prefs.getString(_accessTokenKey);

  String? get refreshTokenOrNull => _prefs.getString(_refreshTokenKey);

  Future<String?> getAccessToken() => Future.value(accessTokenOrNull);

  Future<String?> getRefreshToken() => Future.value(refreshTokenOrNull);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _prefs.setString(_accessTokenKey, accessToken);
    await _prefs.setString(_refreshTokenKey, refreshToken);
  }

  Future<void> clear() async {
    await _prefs.remove(_accessTokenKey);
    await _prefs.remove(_refreshTokenKey);
  }
}
