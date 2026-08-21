import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/device_config.dart';
import '../../../core/network/api_client.dart';
import '../data/auth_repository_impl.dart';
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

Future<String> requestLoginOtp(WidgetRef ref, String phone) async {
  if (!AppConfig.useApi) {
    return phone;
  }

  if (!DeviceConfig.isMsg91Configured) {
    throw const OtpException(
      'MSG91 widget is not configured. Add MSG91_WIDGET_ID and MSG91_WIDGET_AUTH_TOKEN to apps/customer-app/.env, then rerun .\\scripts\\run_device.ps1',
    );
  }

  return ref.read(otpServiceProvider).sendOtp(phone);
}

Future<String> resendLoginOtp(WidgetRef ref, String reqId) async {
  if (!AppConfig.useApi) {
    return reqId;
  }

  return ref.read(otpServiceProvider).resendOtp(reqId);
}

Future<AuthSession?> verifyLoginOtpAndCreateSession(
  WidgetRef ref, {
  required String phone,
  required String reqId,
  required String otp,
}) async {
  if (!AppConfig.useApi) return null;

  final accessToken = await ref.read(otpServiceProvider).verifyOtp(
        reqId: reqId,
        otp: otp,
      );

  return ref.read(authRepositoryProvider).loginWithMsg91Token(
        phone: _tenDigitPhone(phone),
        accessToken: accessToken,
      );
}
