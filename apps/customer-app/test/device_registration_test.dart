import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:customer_app/features/auth/data/device_registration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late _RecordingApiClient client;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    client = _RecordingApiClient(TokenStorage(prefs));
  });

  test('DeviceRegistration posts the current FCM token', () async {
    var token = 'fcm-token-initial-aa';
    final registration = DeviceRegistration(
      client,
      tokenProvider: () async => token,
    );

    expect(await registration.register(), isTrue);
    expect(client.path, '/v1/me/devices');
    expect(client.body?['fcmToken'], 'fcm-token-initial-aa');
    expect(client.body?['platform'], isNotEmpty);

    token = 'fcm-token-rotated-bb';
    expect(await registration.register(), isTrue);
    expect(client.body?['fcmToken'], 'fcm-token-rotated-bb');
  });

  test('DeviceRegistration skips local install tokens', () async {
    final registration = DeviceRegistration(
      client,
      tokenProvider: () async => 'local-install-token',
    );

    expect(await registration.register(), isFalse);
    expect(client.path, isNull);
  });

  test('DeviceRegistration skips missing tokens', () async {
    final registration = DeviceRegistration(
      client,
      tokenProvider: () async => null,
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
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    this.path = path;
    this.body = body;
    return {'id': 'd1', 'platform': 'android', 'isActive': true};
  }
}
