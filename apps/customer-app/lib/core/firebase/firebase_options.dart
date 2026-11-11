import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

import 'firebase_config.dart';

class DefaultFirebaseOptions {
  static bool get isConfigured => FirebaseConfig.isConfigured;

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Web FCM is not configured for this app.');
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'Firebase is not configured for $defaultTargetPlatform.',
        );
    }
  }

  static FirebaseOptions get android => _options(
        appId: FirebaseConfig.androidAppId.isNotEmpty
            ? FirebaseConfig.androidAppId
            : FirebaseConfig.appId,
        apiKey: FirebaseConfig.apiKey,
        iosBundleId: 'com.gloxal.customer',
      );

  static FirebaseOptions get ios => _options(
        appId: FirebaseConfig.iosAppId.isNotEmpty
            ? FirebaseConfig.iosAppId
            : FirebaseConfig.appId,
        apiKey: FirebaseConfig.iosApiKey.isNotEmpty
            ? FirebaseConfig.iosApiKey
            : FirebaseConfig.apiKey,
        iosBundleId: 'com.gloxal.customer',
      );

  static FirebaseOptions _options({
    required String appId,
    required String apiKey,
    required String iosBundleId,
  }) {
    if (!isConfigured) {
      throw StateError(
        'Firebase is not configured. Add assets/config/firebase.json.',
      );
    }

    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: FirebaseConfig.messagingSenderId,
      projectId: FirebaseConfig.projectId,
      storageBucket:
          FirebaseConfig.storageBucket.isEmpty ? null : FirebaseConfig.storageBucket,
      iosBundleId: iosBundleId,
    );
  }
}
