import 'dart:io';

import '../../../core/network/api_client.dart';

class DeviceTokenRepository {
  DeviceTokenRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<void> registerToken(String fcmToken) async {
    await _apiClient.postJson(
      '/v1/me/devices',
      body: {
        'fcmToken': fcmToken,
        'platform': Platform.isIOS ? 'ios' : 'android',
        'appVersion': '1.0.0',
      },
    );
  }

  Future<void> unregisterToken(String fcmToken) async {
    await _apiClient.deleteJson(
      '/v1/me/devices',
      body: {'fcmToken': fcmToken},
    );
  }
}
