import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/device_config.dart';
import '../../../core/network/api_client.dart';
import '../../orders/data/orders_local_store.dart';
import '../../profile/data/profile_photo_local_store.dart';
import '../../profile/data/wallet_local_store.dart';
import '../data/auth_repository_impl.dart';
import '../data/device_registration.dart';
import '../domain/auth_session.dart';
import '../repository/auth_repository.dart';
import '../services/apple_auth_service.dart';
import '../services/google_auth_service.dart';
import '../services/otp_service.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
    walletLocalStore: ref.watch(walletLocalStoreProvider),
    ordersLocalStore: ref.watch(ordersLocalStoreProvider),
    profilePhotoLocalStore: ref.watch(profilePhotoLocalStoreProvider),
  );
});

final otpServiceProvider = Provider<OtpService>((ref) => OtpService());

final googleAuthServiceProvider = Provider<GoogleAuthService>(
  (ref) => GoogleAuthService(),
);

final appleAuthServiceProvider = Provider<AppleAuthService>(
  (ref) => AppleAuthService(),
);

String _tenDigitPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 12 && digits.startsWith('91')) {
    return digits.substring(2);
  }
  if (digits.length == 10) {
    return digits;
  }
  return digits;
}

Future<void> checkCustomerPhoneAvailability(WidgetRef ref, String phone) async {
  if (!AppConfig.useApi) return;

  final normalizedPhone = _tenDigitPhone(phone);
  await ref
      .read(authRepositoryProvider)
      .checkPhoneAvailability(normalizedPhone);
}

Future<String> requestLoginOtp(WidgetRef ref, String phone) async {
  if (!AppConfig.useApi) {
    return phone;
  }

  final normalizedPhone = _tenDigitPhone(phone);

  await checkCustomerPhoneAvailability(ref, normalizedPhone);

  if (DeviceConfig.useMsg91Widget) {
    return ref.read(otpServiceProvider).sendOtp(normalizedPhone);
  }

  if (DeviceConfig.useBackendOtp) {
    await ref.read(authRepositoryProvider).requestOtp(normalizedPhone);
    return normalizedPhone;
  }

  throw const OtpException(OtpService.missingWidgetMessage);
}

Future<String> resendLoginOtp(WidgetRef ref, String reqId) async {
  if (!AppConfig.useApi) {
    return reqId;
  }

  if (DeviceConfig.useMsg91Widget) {
    return ref.read(otpServiceProvider).resendOtp(reqId);
  }

  return reqId;
}

Future<AuthSession?> verifyLoginOtpAndCreateSession(
  WidgetRef ref, {
  required String phone,
  required String reqId,
  required String otp,
}) async {
  if (!AppConfig.useApi) return null;

  final normalizedPhone = _tenDigitPhone(phone);
  final normalizedOtp = otp.replaceAll(RegExp(r'\D'), '');

  final AuthSession session;
  if (DeviceConfig.useMsg91Widget) {
    final accessToken = await ref
        .read(otpServiceProvider)
        .verifyOtp(reqId: reqId, otp: otp);

    session = await ref
        .read(authRepositoryProvider)
        .loginWithMsg91Token(phone: normalizedPhone, accessToken: accessToken);
  } else if (DeviceConfig.useBackendOtp) {
    session = await ref
        .read(authRepositoryProvider)
        .verifyOtp(phone: normalizedPhone, otp: normalizedOtp);
  } else {
    throw const OtpException(OtpService.missingWidgetMessage);
  }

  if (session.accessToken.isEmpty) {
    throw Exception('Login succeeded but no session token was returned.');
  }

  await registerDeviceIfSignedIn(ref);

  return session;
}

Future<GoogleSignInResult?> signInWithGoogleAccount(WidgetRef ref) {
  return ref.read(googleAuthServiceProvider).signIn();
}

Future<AuthSession> completeGoogleLoginSession(
  WidgetRef ref, {
  required String idToken,
  String? phone,
  String? displayName,
  String? email,
}) async {
  if (!AppConfig.useApi) {
    return AuthSession(
      accessToken: 'local-google',
      refreshToken: '',
      userId: email ?? 'google-user',
      phone: phone ?? '',
      name: displayName,
    );
  }

  final normalizedPhone = phone == null || phone.trim().isEmpty
      ? null
      : _tenDigitPhone(phone);

  final session = await ref
      .read(authRepositoryProvider)
      .loginWithGoogle(idToken: idToken, phone: normalizedPhone);

  if (session.accessToken.isEmpty) {
    throw Exception(
      'Google login succeeded but no session token was returned.',
    );
  }

  await registerDeviceIfSignedIn(ref);
  return session;
}

Future<AppleSignInResult?> signInWithAppleAccount(WidgetRef ref) {
  return ref.read(appleAuthServiceProvider).signIn();
}

Future<AuthSession> completeAppleLoginSession(
  WidgetRef ref, {
  required String idToken,
  String? phone,
  String? displayName,
  String? email,
}) async {
  if (!AppConfig.useApi) {
    return AuthSession(
      accessToken: 'local-apple',
      refreshToken: '',
      userId: email ?? 'apple-user',
      phone: phone ?? '',
      name: displayName,
    );
  }

  final normalizedPhone = phone == null || phone.trim().isEmpty
      ? null
      : _tenDigitPhone(phone);

  final session = await ref
      .read(authRepositoryProvider)
      .loginWithApple(
        idToken: idToken,
        phone: normalizedPhone,
        name: displayName,
        email: email,
      );

  if (session.accessToken.isEmpty) {
    throw Exception('Apple login succeeded but no session token was returned.');
  }

  await registerDeviceIfSignedIn(ref);
  return session;
}
