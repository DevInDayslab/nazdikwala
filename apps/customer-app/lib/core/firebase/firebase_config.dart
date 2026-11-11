import 'dart:convert';

import 'package:flutter/services.dart';

/// Loads Firebase client config from `assets/config/firebase.json`.
///
/// Copy `firebase.json.example` and fill values from `google-services.json`.
abstract final class FirebaseConfig {
  static const assetPath = 'assets/config/firebase.json';

  static String projectId = '';
  static String appId = '';
  static String androidAppId = '';
  static String iosAppId = '';
  static String apiKey = '';
  static String iosApiKey = '';
  static String messagingSenderId = '';
  static String storageBucket = '';

  static bool get isConfigured =>
      projectId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      apiKey.isNotEmpty &&
      (androidAppId.isNotEmpty ||
          iosAppId.isNotEmpty ||
          appId.isNotEmpty);

  static Future<void> load() async {
    try {
      final raw = await rootBundle.loadString(assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return;
      }
      final config = Map<String, dynamic>.from(decoded);
      projectId = _readString(config['FIREBASE_PROJECT_ID']);
      appId = _readString(config['FIREBASE_APP_ID']);
      androidAppId = _readString(config['FIREBASE_ANDROID_APP_ID']);
      if (androidAppId.isEmpty) {
        androidAppId = appId;
      }
      iosAppId = _readString(config['FIREBASE_IOS_APP_ID']);
      apiKey = _readString(config['FIREBASE_API_KEY']);
      iosApiKey = _readString(config['FIREBASE_IOS_API_KEY']);
      messagingSenderId = _readString(config['FIREBASE_MESSAGING_SENDER_ID']);
      storageBucket = _readString(config['FIREBASE_STORAGE_BUCKET']);
    } on Object {
      // Missing local config is expected in fresh clones.
    }
  }

  static String _readString(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return '';
  }
}
