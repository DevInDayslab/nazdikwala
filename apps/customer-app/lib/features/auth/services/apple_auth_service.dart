import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AppleAuthFailure implements Exception {
  const AppleAuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class AppleSignInResult {
  const AppleSignInResult({
    required this.idToken,
    this.displayName,
    this.email,
  });

  final String idToken;
  final String? displayName;
  final String? email;
}

class AppleAuthService {
  Future<AppleSignInResult?> signIn() async {
    final available = await SignInWithApple.isAvailable();
    if (!available) {
      throw const AppleAuthFailure(
        'Sign in with Apple is not available on this device.',
      );
    }

    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final idToken = credential.identityToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AppleAuthFailure(
          'Apple Sign-In did not return an identity token.',
        );
      }

      final given = credential.givenName?.trim();
      final family = credential.familyName?.trim();
      final displayName = [
        if (given != null && given.isNotEmpty) given,
        if (family != null && family.isNotEmpty) family,
      ].join(' ').trim();

      return AppleSignInResult(
        idToken: idToken,
        displayName: displayName.isEmpty ? null : displayName,
        email: credential.email?.trim().isNotEmpty == true
            ? credential.email!.trim()
            : null,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) {
        return null;
      }
      throw AppleAuthFailure(
        error.message.trim().isNotEmpty
            ? error.message.trim()
            : 'Apple Sign-In failed.',
      );
    }
  }
}
