import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

/// Supplies the current FCM token. Tests inject a fake.
typedef PushTokenProvider = Future<String?> Function();

class DeviceRegistration {
  DeviceRegistration(
    this._apiClient, {
    PushTokenProvider? tokenProvider,
  }) : _tokenProvider = tokenProvider ?? _unavailableToken;

  final ApiClient _apiClient;
  final PushTokenProvider _tokenProvider;

  static Future<String?> _unavailableToken() async => null;

  Future<bool> register() async {
    final token = await _tokenProvider();
    if (token == null || token.length < 10 || token.startsWith('local-')) {
      return false;
    }

    await _apiClient.postJson(
      '/v1/me/devices',
      body: {
        'fcmToken': token,
        'platform': kIsWeb
            ? 'web'
            : Platform.isIOS
                ? 'ios'
                : 'android',
      },
    );
    return true;
  }
}

final pushTokenProviderOverride = Provider<PushTokenProvider?>((ref) => null);

final deviceRegistrationProvider = Provider<DeviceRegistration>((ref) {
  return DeviceRegistration(
    ref.watch(apiClientProvider),
    tokenProvider: ref.watch(pushTokenProviderOverride),
  );
});

Future<void> registerDeviceIfSignedIn(WidgetRef ref) async {
  if (!AppConfig.useApi) return;
  final access = await ref.read(tokenStorageProvider).getAccessToken();
  if (access == null || access.isEmpty) return;
  try {
    await ref.read(deviceRegistrationProvider).register();
  } catch (_) {
    // Registration is best-effort; inbox still works via GET /v1/notifications.
  }
}
