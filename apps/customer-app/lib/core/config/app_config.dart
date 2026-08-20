abstract final class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static const bool useApi = bool.fromEnvironment(
    'USE_API',
    defaultValue: true,
  );
}
