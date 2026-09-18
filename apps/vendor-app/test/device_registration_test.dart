import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/core/network/api_client.dart';
import 'package:vendor_app/core/storage/token_storage.dart';
import 'package:vendor_app/features/auth/data/device_registration.dart';

void main() {
  late _RecordingApiClient client;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    client = _RecordingApiClient(TokenStorage(prefs));
  });

  test('posts FCM token and re-registers on rotation', () async {
    var token = 'fcm-vendor-token-1';
    final registration = DeviceRegistration(
      client,
      tokenProvider: () async => token,
    );

    expect(await registration.register(), isTrue);
    expect(client.body?['fcmToken'], 'fcm-vendor-token-1');

    token = 'fcm-vendor-token-2';
    expect(await registration.register(), isTrue);
    expect(client.body?['fcmToken'], 'fcm-vendor-token-2');
  });

  test('does not register local tokens', () async {
    final registration = DeviceRegistration(
      client,
      tokenProvider: () async => 'local-xyz',
    );
    expect(await registration.register(), isFalse);
    expect(client.path, isNull);
  });
}

class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(super.tokenStorage);

  String? path;
  Map<String, dynamic>? body;

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    Duration? receiveTimeout,
  }) async {
    this.path = path;
    this.body = body;
    return {'id': 'd1', 'isActive': true};
  }
}
