import 'package:sendotp_flutter_sdk/sendotp_flutter_sdk.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/config/device_config.dart';

class OtpException implements Exception {
  const OtpException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// MSG91 answers with bare codes such as `IPBlocked`; say something a vendor
/// can act on.
String friendlyOtpError(Object? raw, String fallback) {
  final message = raw?.toString().trim() ?? '';
  if (message.isEmpty) return fallback;
  if (message.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '') == 'ipblocked') {
    return 'OTP is blocked on this network. Switch between Wi-Fi and mobile '
        'data and try again, or contact support.';
  }
  return message;
}

class OtpService {
  static const missingWidgetMessage =
      'MSG91 widget is not configured. Add MSG91_WIDGET_ID and MSG91_WIDGET_AUTH_TOKEN to apps/vendor-app/.env, then rerun .\\scripts\\run_device.ps1 -SyncConfigOnly and fully restart the app.';

  static bool _initialized = false;

  static void initializeWidget() {
    if (_initialized || !DeviceConfig.isMsg91Configured) return;
    OTPWidget.initializeWidget(
      DeviceConfig.msg91WidgetId,
      DeviceConfig.msg91WidgetAuthToken,
    );
    _initialized = true;
  }

  void _ensureInitialized() {
    if (_initialized) return;
    initializeWidget();
  }

  bool get isMockMode => !_initialized;

  String _normalizeIdentifier(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) return '91$digits';
    if (digits.length == 12 && digits.startsWith('91')) return digits;
    return digits;
  }

  Future<String> sendOtp(String phone) async {
    _ensureInitialized();
    if (isMockMode) {
      throw const OtpException(missingWidgetMessage);
    }

    final result = await OTPWidget.sendOTP({
      'identifier': _normalizeIdentifier(phone),
      'otpLength': '${AppConstants.otpLength}',
    });

    if (result == null || result['type']?.toString().toLowerCase() == 'error') {
      throw OtpException(
        friendlyOtpError(
          result?['message'],
          'Unable to send OTP. Please try again.',
        ),
      );
    }

    final message = result['message']?.toString().trim();
    if (message == null || message.isEmpty) {
      throw const OtpException('OTP session is invalid. Please request again.');
    }
    return message;
  }

  Future<String> resendOtp(String reqId) async {
    _ensureInitialized();
    if (isMockMode) {
      throw const OtpException('MSG91 resend is not available in mock mode.');
    }

    final result = await OTPWidget.retryOTP({'reqId': reqId});
    if (result == null || result['type']?.toString().toLowerCase() == 'error') {
      throw OtpException(
        friendlyOtpError(
          result?['message'],
          'Unable to resend OTP. Please try again.',
        ),
      );
    }
    return result['message']?.toString().trim().isNotEmpty == true
        ? result['message'].toString().trim()
        : reqId;
  }

  Future<String> verifyOtp({required String reqId, required String otp}) async {
    _ensureInitialized();
    if (isMockMode) {
      throw const OtpException(
        'MSG91 verification is not available in mock mode.',
      );
    }

    final normalizedOtp = otp.replaceAll(RegExp(r'\D'), '');
    if (normalizedOtp.length != AppConstants.otpLength) {
      throw OtpException(
        'Please enter the ${AppConstants.otpLength}-digit OTP.',
      );
    }

    final result = await OTPWidget.verifyOTP({
      'otp': normalizedOtp,
      'reqId': reqId,
    });

    if (result == null ||
        result['type']?.toString().toLowerCase() != 'success') {
      throw OtpException(
        friendlyOtpError(result?['message'], 'Invalid or expired OTP.'),
      );
    }

    for (final key in [
      'access-token',
      'access_token',
      'accessToken',
      'token',
    ]) {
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
