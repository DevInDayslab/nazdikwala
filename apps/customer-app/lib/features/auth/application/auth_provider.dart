import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/device_config.dart';
import '../../../core/network/api_client.dart';
import '../data/auth_repository_impl.dart';
import '../data/device_registration.dart';
import '../domain/auth_session.dart';
import '../repository/auth_repository.dart';
import '../services/otp_service.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
  );
});

final otpServiceProvider = Provider<OtpService>((ref) => OtpService());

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

  await ref.read(authRepositoryProvider).requestOtp(normalizedPhone);
  return normalizedPhone;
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
    final accessToken = await ref.read(otpServiceProvider).verifyOtp(
          reqId: reqId,
          otp: otp,
        );

    session = await ref.read(authRepositoryProvider).loginWithMsg91Token(
          phone: normalizedPhone,
          accessToken: accessToken,
        );
  } else {
    session = await ref.read(authRepositoryProvider).verifyOtp(
          phone: normalizedPhone,
          otp: normalizedOtp,
        );
  }

  if (session.accessToken.isEmpty) {
    throw Exception('Login succeeded but no session token was returned.');
  }

  await registerDeviceIfSignedIn(ref);

  return session;
}
