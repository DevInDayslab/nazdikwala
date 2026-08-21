import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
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

  static String get apiBaseUrl => _apiBaseUrl;
  static String get msg91WidgetId => _msg91WidgetId;
  static String get msg91WidgetAuthToken => _msg91WidgetAuthToken;

  static bool get isMsg91Configured =>
      _msg91WidgetId.isNotEmpty && _msg91WidgetAuthToken.isNotEmpty;

  /// Exposed for unit tests only.
  static String resolveForPlatformTest(String url) => _resolveForPlatform(url);

  static Future<void> load() async {
    _loadApiBaseUrlFromDartDefine();
    _loadMsg91FromDartDefine();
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

  static Future<void> _loadFromBundledAssets() async {
    final msg91Config = await _readJsonAsset(msg91ConfigAssetPath);
    _applyMsg91Config(msg91Config);

    final deviceConfig = await _readJsonAsset(deviceConfigAssetPath);
    if (_apiBaseUrl == _localhostDefault || _apiBaseUrl == AppConfig.apiBaseUrl) {
      final url = deviceConfig?['API_BASE_URL'];
      if (url is String && url.trim().isNotEmpty) {
        _apiBaseUrl = _resolveForPlatform(url.trim());
      } else if (_apiBaseUrl == _localhostDefault) {
        _apiBaseUrl = _resolveForPlatform(_localhostDefault);
      }
    }

    _applyMsg91Config(deviceConfig);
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
    final isLoopback =
        host == 'localhost' || host == '127.0.0.1' || host == '::1';
    if (!isLoopback) {
      return url;
    }

    return uri.replace(host: _androidEmulatorHost).toString();
  }
}
