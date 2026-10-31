/// Central configuration for the application.
///
/// Edit the values here to point to your backend.
///
/// Notes for local development:
/// - Desktop / Web: can use `http://localhost:<port>`
/// - Android emulator: MUST use `http://10.0.2.2:<port>` instead of localhost
///   because `localhost` inside the Android emulator refers to the emulator itself.
/// - Physical devices (Android/iOS): MUST use your computer's local LAN IP
///   (e.g., `http://192.168.1.100:<port>`) and both device and computer must be
///   on the same Wi-Fi network.
class AppConfig {
  AppConfig._();

  /// Set to true to run the app with simulated mock authentication
  /// without needing a running backend. Set to false to use real API endpoints.
  static const bool useMockAuth = true;

  /// Base URL of your backend API.
  static const String apiBaseUrl = 'https://api.example.com';

  /// Endpoints
  static const String loginEndpoint = '/auth/login';
  static const String refreshEndpoint = '/auth/refresh';

  /// Network timeouts
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);
}
