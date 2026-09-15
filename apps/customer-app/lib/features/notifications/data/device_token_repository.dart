import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/data/device_registration.dart';

class DeviceTokenRepository {
  DeviceTokenRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<void> registerToken(String fcmToken) async {
    await deviceRegisterGate.run(fcmToken, () {
      return _apiClient.postJson(
        '/v1/me/devices',
        body: {
          'fcmToken': fcmToken,
          'platform': Platform.isIOS ? 'ios' : 'android',
        },
      );
    });
  }

  Future<void> unregisterToken(String fcmToken) async {
    await _apiClient.deleteJson(
      '/v1/me/devices',
      body: {'fcmToken': fcmToken},
    );
  }
}

final deviceTokenRepositoryProvider = Provider<DeviceTokenRepository>((ref) {
  return DeviceTokenRepository(ref.watch(apiClientProvider));
});
