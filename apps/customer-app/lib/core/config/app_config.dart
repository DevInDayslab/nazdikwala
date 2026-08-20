abstract final class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static const bool useApi = bool.fromEnvironment(
    'USE_API',
    defaultValue: true,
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
