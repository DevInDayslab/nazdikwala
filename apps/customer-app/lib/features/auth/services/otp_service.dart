import 'package:sendotp_flutter_sdk/sendotp_flutter_sdk.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/config/device_config.dart';

class OtpException implements Exception {
  const OtpException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OtpService {
  static bool _initialized = false;

  static void initializeWidget() {
    if (!DeviceConfig.isMsg91Configured) return;
    OTPWidget.initializeWidget(
      DeviceConfig.msg91WidgetId,
      DeviceConfig.msg91WidgetAuthToken,
    );
    _initialized = true;
  }

  bool get isMockMode => !_initialized;

  String _normalizeIdentifier(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) return '91$digits';
    if (digits.length == 12 && digits.startsWith('91')) return digits;
    return digits;
  }

  Future<String> sendOtp(String phone) async {
    if (isMockMode) {
      throw const OtpException(
        'MSG91 widget is not configured. Add MSG91_WIDGET_ID and MSG91_WIDGET_AUTH_TOKEN to apps/customer-app/.env, then rerun .\\scripts\\run_device.ps1',
      );
    }

    final result = await OTPWidget.sendOTP({
      'identifier': _normalizeIdentifier(phone),
      'otpLength': '${AppConstants.otpLength}',
    });

    if (result == null || result['type']?.toString().toLowerCase() == 'error') {
      throw OtpException(
        result?['message']?.toString() ?? 'Unable to send OTP. Please try again.',
      );
    }

    final message = result['message']?.toString().trim();
    if (message == null || message.isEmpty) {
      throw const OtpException('OTP session is invalid. Please request again.');
    }
    return message;
  }

  Future<String> resendOtp(String reqId) async {
    if (isMockMode) {
      throw const OtpException('MSG91 resend is not available in mock mode.');
    }

    final result = await OTPWidget.retryOTP({'reqId': reqId});
    if (result == null || result['type']?.toString().toLowerCase() == 'error') {
      throw OtpException(
        result?['message']?.toString() ?? 'Unable to resend OTP. Please try again.',
      );
    }
    return result['message']?.toString().trim().isNotEmpty == true
        ? result['message'].toString().trim()
        : reqId;
  }

  Future<String> verifyOtp({
    required String reqId,
    required String otp,
  }) async {
    if (isMockMode) {
      throw const OtpException('MSG91 verification is not available in mock mode.');
    }

    final normalizedOtp = otp.replaceAll(RegExp(r'\D'), '');
    if (normalizedOtp.length != AppConstants.otpLength) {
      throw OtpException('Please enter the ${AppConstants.otpLength}-digit OTP.');
    }

    final result = await OTPWidget.verifyOTP({
      'otp': normalizedOtp,
      'reqId': reqId,
    });

    if (result == null || result['type']?.toString().toLowerCase() != 'success') {
      throw OtpException(
        result?['message']?.toString() ?? 'Invalid or expired OTP.',
      );
    }

    for (final key in ['access-token', 'access_token', 'accessToken', 'token']) {
      final value = result[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }

    final message = result['message'];
    if (message is String && message.trim().split('.').length >= 3) {
      return message.trim();
    }

    throw const OtpException('OTP verified but access token is missing.');
  }
}
