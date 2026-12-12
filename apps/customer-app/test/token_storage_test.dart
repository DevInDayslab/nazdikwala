import 'package:customer_app/core/storage/token_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  late FlutterSecureStorage secure;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    secure = const FlutterSecureStorage();
  });

  test(
    'saveTokens persists to secure storage, not SharedPreferences',
    () async {
      final storage = TokenStorage(prefs, secureStorage: secure);

      await storage.saveTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
      );

      expect(prefs.getString('auth_access_token'), isNull);
      expect(prefs.getString('auth_refresh_token'), isNull);
      expect(await secure.read(key: 'auth_access_token'), 'access-1');
      expect(await secure.read(key: 'auth_refresh_token'), 'refresh-1');
      expect(storage.accessTokenOrNull, 'access-1');
      expect(await storage.getAccessToken(), 'access-1');
      expect(await storage.getRefreshToken(), 'refresh-1');
    },
  );

  test(
    'hydrate migrates legacy SharedPreferences tokens and clears them',
    () async {
      await prefs.setString('auth_access_token', 'legacy-access');
      await prefs.setString('auth_refresh_token', 'legacy-refresh');
      final storage = TokenStorage(prefs, secureStorage: secure);

      await storage.hydrate();

      expect(prefs.getString('auth_access_token'), isNull);
      expect(prefs.getString('auth_refresh_token'), isNull);
      expect(await secure.read(key: 'auth_access_token'), 'legacy-access');
      expect(await secure.read(key: 'auth_refresh_token'), 'legacy-refresh');
      expect(await storage.getAccessToken(), 'legacy-access');
      expect(await storage.getRefreshToken(), 'legacy-refresh');
    },
  );

  test('clear removes tokens from secure storage', () async {
    final storage = TokenStorage(prefs, secureStorage: secure);
    await storage.saveTokens(
      accessToken: 'access-1',
      refreshToken: 'refresh-1',
    );

    await storage.clear();

    expect(await storage.getAccessToken(), isNull);
    expect(await storage.getRefreshToken(), isNull);
    expect(await secure.read(key: 'auth_access_token'), isNull);
    expect(await secure.read(key: 'auth_refresh_token'), isNull);
  });
}
