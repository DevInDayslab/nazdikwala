abstract final class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8080',
  );

  static const bool _useApiFromEnvironment = bool.fromEnvironment(
    'USE_API',
    defaultValue: true,
  );

  /// Runtime override for widget tests (`flutter_test_config.dart` sets this false).
  static bool useApi = _useApiFromEnvironment;

  /// Force backend OTP (`123456`) even if MSG91 widget credentials are present.
  /// When MSG91 is absent, backend OTP is used automatically.
  static const bool useDevOtp = bool.fromEnvironment(
    'USE_DEV_OTP',
    defaultValue: false,
  );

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
