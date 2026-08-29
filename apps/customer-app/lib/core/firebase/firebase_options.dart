import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase client config via `--dart-define` (no secrets in source).
///
/// Run `flutterfire configure` for native `google-services.json` / `GoogleService-Info.plist`,
/// then pass matching values at build time, for example:
/// `--dart-define=FIREBASE_PROJECT_ID=your-project`
class DefaultFirebaseOptions {
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const _storageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  static bool get isConfigured =>
      _projectId.isNotEmpty &&
      _appId.isNotEmpty &&
      _apiKey.isNotEmpty &&
      _messagingSenderId.isNotEmpty;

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
        appId: _appId,
        iosBundleId: 'com.nazdikwala.customer',
      );

  static FirebaseOptions get ios => _options(
        appId: _appId,
        iosBundleId: 'com.nazdikwala.customer',
      );

  static FirebaseOptions _options({
    required String appId,
    required String iosBundleId,
  }) {
    if (!isConfigured) {
      throw StateError(
        'Firebase is not configured. Set FIREBASE_* dart-defines or run flutterfire configure.',
      );
    }

    return FirebaseOptions(
      apiKey: _apiKey,
      appId: appId,
      messagingSenderId: _messagingSenderId,
      projectId: _projectId,
      storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
      iosBundleId: iosBundleId,
    );
  }
}
