import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';

/// Supplies the current FCM token. Tests inject a fake.
typedef PushTokenProvider = Future<String?> Function();

/// Coalesces concurrent POSTs of the same FCM token.
class DeviceRegisterGate {
  Future<void>? _inFlight;
  String? _lastToken;

  String? get lastToken => _lastToken;

  Future<void> run(String token, Future<void> Function() send) async {
    if (token == _lastToken) return;
    final existing = _inFlight;
    if (existing != null) {
      await existing;
      if (token == _lastToken) return;
    }
    final future = send();
    _inFlight = future;
    try {
      await future;
      _lastToken = token;
    } finally {
      if (identical(_inFlight, future)) {
        _inFlight = null;
      }
    }
  }

  @visibleForTesting
  void reset() {
    _inFlight = null;
    _lastToken = null;
  }
}

final deviceRegisterGate = DeviceRegisterGate();

class DeviceRegistration {
  DeviceRegistration(
    this._apiClient, {
    PushTokenProvider? tokenProvider,
    DeviceRegisterGate? gate,
  })  : _tokenProvider = tokenProvider ?? _unavailableToken,
        _gate = gate ?? deviceRegisterGate;

  final ApiClient _apiClient;
  final PushTokenProvider _tokenProvider;
  final DeviceRegisterGate _gate;

  static Future<String?> _unavailableToken() async => null;

  Future<bool> register() async {
    final token = await _tokenProvider();
    if (token == null || token.length < 10 || token.startsWith('local-')) {
      return false;
    }

    await _gate.run(token, () {
      return _apiClient.postJson(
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
    });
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
