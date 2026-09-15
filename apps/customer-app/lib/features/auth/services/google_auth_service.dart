import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/device_config.dart';

class GoogleAuthFailure implements Exception {
  const GoogleAuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class GoogleSignInResult {
  const GoogleSignInResult({
    required this.idToken,
    this.displayName,
    this.email,
  });

  final String idToken;
  final String? displayName;
  final String? email;
}

class GoogleAuthService {
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    final serverClientId = DeviceConfig.googleServerClientId;
    await GoogleSignIn.instance.initialize(
      serverClientId: serverClientId.isEmpty ? null : serverClientId,
    );
    _initialized = true;
  }

  Future<GoogleSignInResult?> signIn() async {
    await _ensureInitialized();

    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      throw const GoogleAuthFailure(
        'Google Sign-In is not supported on this platform.',
      );
    }

    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const GoogleAuthFailure(
          'Google Sign-In did not return an ID token. '
          'Add a Web OAuth client ID (GOOGLE_SERVER_CLIENT_ID) and regenerate google-services.json.',
        );
      }

      return GoogleSignInResult(
        idToken: idToken,
        displayName: account.displayName,
        email: account.email,
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      throw GoogleAuthFailure(
        error.description?.trim().isNotEmpty == true
            ? error.description!.trim()
            : 'Google Sign-In failed. Check OAuth client setup.',
      );
    }
  }

  Future<void> signOut() async {
    await _ensureInitialized();
    await GoogleSignIn.instance.signOut();
  }
}
