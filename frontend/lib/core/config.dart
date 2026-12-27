/// Build-time configuration.
///
/// Run against the mock data (default, no backend needed):
///   flutter run
/// Run against the real Spring Boot backend:
///   flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://10.0.2.2:8080
/// (10.0.2.2 is the host machine as seen from the Android emulator.)
class AppConfig {
  static const bool useMock = bool.fromEnvironment(
    'USE_MOCK',
    defaultValue: true,
  );
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
}
