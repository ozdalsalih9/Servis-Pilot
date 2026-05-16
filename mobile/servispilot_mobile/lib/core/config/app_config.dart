class AppConfig {
  static const String defaultServerUrl = String.fromEnvironment(
    'SERVISPILOT_API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
}
