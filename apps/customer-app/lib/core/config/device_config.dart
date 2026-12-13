import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter/services.dart';

import 'app_config.dart';

/// Resolves local device configuration for API and MSG91 widget credentials.
///
/// Priority for each value:
/// 1. `--dart-define=...`
/// 2. Bundled `assets/config/msg91.json` / `assets/config/device.json`
abstract final class DeviceConfig {
  static const deviceConfigAssetPath = 'assets/config/device.json';
  static const msg91ConfigAssetPath = 'assets/config/msg91.json';
  static const _localhostDefault = 'http://localhost:8080';
  static const _androidEmulatorHost = '10.0.2.2';

  static String _apiBaseUrl = AppConfig.apiBaseUrl;
  static String _msg91WidgetId = AppConfig.msg91WidgetId;
  static String _msg91WidgetAuthToken = AppConfig.msg91WidgetAuthToken;
  static String _googleServerClientId = AppConfig.googleServerClientId;
  static bool _syncSeedLocation = false;
  static double? _devFixedLat;
  static double? _devFixedLng;

  static String get apiBaseUrl => _apiBaseUrl;
  static String get msg91WidgetId => _msg91WidgetId;
  static String get msg91WidgetAuthToken => _msg91WidgetAuthToken;
  static String get googleServerClientId => _googleServerClientId;
  static bool get syncSeedLocation => _syncSeedLocation;
  static double? get devFixedLat => _devFixedLat;
  static double? get devFixedLng => _devFixedLng;
  static bool get hasDevFixedLocation =>
      _devFixedLat != null && _devFixedLng != null;

  static bool get isMsg91Configured =>
      _msg91WidgetId.isNotEmpty && _msg91WidgetAuthToken.isNotEmpty;

  /// MSG91 widget when credentials exist, unless USE_DEV_OTP forces backend OTP.
  static bool get useMsg91Widget => isMsg91Configured && !AppConfig.useDevOtp;

  static bool get isLocalDevApi => isLocalDevApiUrl(_apiBaseUrl);

  /// Backend `/otp/request` only on local/dev, or when USE_DEV_OTP is set.
  /// Remote APIs (e.g. Railway production) reject that path.
  static bool get useBackendOtp => allowsBackendOtp(
    apiBaseUrl: _apiBaseUrl,
    msg91Configured: isMsg91Configured,
    useDevOtp: AppConfig.useDevOtp,
  );

  /// Exposed for unit tests only.
  static String resolveForPlatformTest(String url) => _resolveForPlatform(url);

  static bool isLocalDevApiUrl(String url) {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '10.0.2.2' ||
        _isPrivateIpv4(host);
  }

  static bool _isPrivateIpv4(String host) {
    final parts = host.split('.');
    if (parts.length != 4) return false;
    final nums = <int>[];
    for (final part in parts) {
      final n = int.tryParse(part);
      if (n == null || n < 0 || n > 255) return false;
      nums.add(n);
    }
    final a = nums[0];
    final b = nums[1];
    if (a == 10) return true;
    if (a == 192 && b == 168) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
    return false;
  }

  static bool allowsBackendOtp({
    required String apiBaseUrl,
    required bool msg91Configured,
    required bool useDevOtp,
  }) {
    if (useDevOtp) return true;
    if (msg91Configured) return false;
    return isLocalDevApiUrl(apiBaseUrl);
  }

  static Future<void> load() async {
    _loadApiBaseUrlFromDartDefine();
    _loadMsg91FromDartDefine();
    _loadGoogleFromDartDefine();
    await _loadFromBundledAssets();
  }

  static void _loadApiBaseUrlFromDartDefine() {
    if (AppConfig.apiBaseUrl != _localhostDefault) {
      _apiBaseUrl = AppConfig.apiBaseUrl;
    }
  }

  static void _loadMsg91FromDartDefine() {
    if (AppConfig.msg91WidgetId.isNotEmpty) {
      _msg91WidgetId = AppConfig.msg91WidgetId;
    }
    if (AppConfig.msg91WidgetAuthToken.isNotEmpty) {
      _msg91WidgetAuthToken = AppConfig.msg91WidgetAuthToken;
    }
  }

  static void _loadGoogleFromDartDefine() {
    if (AppConfig.googleServerClientId.isNotEmpty) {
      _googleServerClientId = AppConfig.googleServerClientId;
    }
  }

  static Future<void> _loadFromBundledAssets() async {
    final msg91Config = await _readJsonAsset(msg91ConfigAssetPath);
    _applyMsg91Config(msg91Config);

    final deviceConfig = await _readJsonAsset(deviceConfigAssetPath);
    if (_apiBaseUrl == _localhostDefault ||
        _apiBaseUrl == AppConfig.apiBaseUrl) {
      final url = deviceConfig?['API_BASE_URL'];
      if (url is String && url.trim().isNotEmpty) {
        _apiBaseUrl = _resolveForPlatform(url.trim());
      } else if (_apiBaseUrl == _localhostDefault) {
        _apiBaseUrl = _resolveForPlatform(_localhostDefault);
      }
    }

    _applyMsg91Config(deviceConfig);

    if (deviceConfig != null && !kReleaseMode) {
      // Test aids only: a released app must use the shopper's real location.
      _syncSeedLocation = deviceConfig['SYNC_SEED_LOCATION'] == true;
      final fixedLat = deviceConfig['DEV_FIXED_LAT'];
      final fixedLng = deviceConfig['DEV_FIXED_LNG'];
      if (fixedLat is num && fixedLng is num) {
        _devFixedLat = fixedLat.toDouble();
        _devFixedLng = fixedLng.toDouble();
      }
    }

    if (deviceConfig != null) {
      if (_googleServerClientId.isEmpty) {
        final googleServerClientId = deviceConfig['GOOGLE_SERVER_CLIENT_ID'];
        if (googleServerClientId is String &&
            googleServerClientId.trim().isNotEmpty) {
          _googleServerClientId = googleServerClientId.trim();
        }
      }
    }
  }

  static void _applyMsg91Config(Map<String, dynamic>? config) {
    if (config == null) return;

    if (_msg91WidgetId.isEmpty) {
      final widgetId = config['MSG91_WIDGET_ID'];
      if (widgetId is String && widgetId.trim().isNotEmpty) {
        _msg91WidgetId = widgetId.trim();
      }
    }

    if (_msg91WidgetAuthToken.isEmpty) {
      final authToken = config['MSG91_WIDGET_AUTH_TOKEN'];
      if (authToken is String && authToken.trim().isNotEmpty) {
        _msg91WidgetAuthToken = authToken.trim();
      }
    }
  }

  static Future<Map<String, dynamic>?> _readJsonAsset(String path) async {
    try {
      final raw = await rootBundle.loadString(path);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } on Object {
      // Missing or invalid local config is expected in fresh clones.
    }
    return null;
  }

  static String _resolveForPlatform(String url) {
    if (kIsWeb || !Platform.isAndroid) {
      return url;
    }

    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) {
      return url;
    }

    final host = uri.host.toLowerCase();
    // Keep 127.0.0.1 for physical devices using `adb reverse`.
    // Only rewrite hostname "localhost" for the Android emulator.
    if (host == 'localhost') {
      return uri.replace(host: _androidEmulatorHost).toString();
    }

    return url;
  }
}
