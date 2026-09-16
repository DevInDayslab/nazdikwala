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

  /// Force backend OTP (`123456`) even if MSG91 widget credentials are present.
  /// When MSG91 is absent, backend OTP is used only against a local/dev API.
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

  /// Web OAuth client ID — required on Android so Google Sign-In returns an ID token.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  static bool get isMsg91Configured =>
      msg91WidgetId.isNotEmpty && msg91WidgetAuthToken.isNotEmpty;
}
