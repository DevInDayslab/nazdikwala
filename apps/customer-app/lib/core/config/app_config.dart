import 'package:meta/meta.dart';

abstract final class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static const bool defaultUseApi = bool.fromEnvironment(
    'USE_API',
    defaultValue: true,
  );

  /// Local-only fallback to backend dev OTP (`123456`). Disabled by default.
  static const bool useDevOtp = bool.fromEnvironment(
    'USE_DEV_OTP',
    defaultValue: false,
  );

  @visibleForTesting
  static bool? useApiOverride;

  static bool get useApi => useApiOverride ?? defaultUseApi;

  static const String msg91WidgetId = String.fromEnvironment(
    'MSG91_WIDGET_ID',
    defaultValue: '',
  );

  static const String msg91WidgetAuthToken = String.fromEnvironment(
    'MSG91_WIDGET_AUTH_TOKEN',
    defaultValue: '',
  );

  static bool get isMsg91Configured =>
      msg91WidgetId.isNotEmpty && msg91WidgetAuthToken.isNotEmpty;
}
