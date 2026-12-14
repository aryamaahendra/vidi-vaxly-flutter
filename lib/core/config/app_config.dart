import 'package:flutter/foundation.dart' show kReleaseMode;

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
  /// Defaults to `false` via `bool.fromEnvironment`.
  static const bool useMockAuth = bool.fromEnvironment(
    'USE_MOCK_AUTH',
    defaultValue: false,
  );

  /// Base URL of your backend API.
  /// Defaults to `http://localhost:3090` via `String.fromEnvironment`.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3090',
  );

  // --- Auth & System Endpoints ---
  static const String signInEmailEndpoint = '/api/auth/sign-in/email';
  static const String signOutEndpoint = '/api/auth/sign-out';
  static const String authMeEndpoint = '/api/v1/auth/me';
  static const String healthEndpoint = '/api/health';

  // --- Reference & Tenancy Endpoints ---
  static const String catalogsEndpoint = '/api/v1/meta/catalogs';
  static const String facilitiesEndpoint = '/api/v1/facilities';
  static const String myFacilitiesEndpoint = '/api/v1/facilities/my';
  static const String wilayahEndpoint = '/api/v1/wilayah';
  static const String vaccinesEndpoint = '/api/v1/vaccines';
  static const String reactionTypesEndpoint = '/api/v1/reaction-types';

  // --- Children, Triage & KMS Card Endpoints ---
  static const String childrenEndpoint = '/api/v1/children';
  static const String childrenLookupPrefix = '/api/v1/children/lookup';

  static String childLookupEndpoint(String medicalRecordId) =>
      '$childrenLookupPrefix/$medicalRecordId';

  static String childDetailEndpoint(String id) => '/api/v1/children/$id';

  static String childBarcodeEndpoint(String id) =>
      '/api/v1/children/$id/card/barcode';

  static String childQrcodeEndpoint(String id) =>
      '/api/v1/children/$id/card/qrcode';

  // --- Visits Endpoints ---
  static const String visitsEndpoint = '/api/v1/visits';

  static String visitDetailEndpoint(String id) => '/api/v1/visits/$id';

  static String visitCommitEndpoint(String id) => '/api/v1/visits/$id/commit';

  // --- Immunizations Endpoints ---
  static const String overdueImmunizationsEndpoint =
      '/api/v1/immunizations/overdue';

  static const String immunizationStatusEndpoint =
      '/api/v1/immunizations/status';

  static String childImmunizationStatusEndpoint(String childId) =>
      '$immunizationStatusEndpoint/$childId';

  // --- Posyandu Schedules Endpoints ---
  static const String posyanduSchedulesEndpoint = '/api/v1/posyandu-schedules';

  static String posyanduScheduleDetailEndpoint(String id) =>
      '$posyanduSchedulesEndpoint/$id';

  // --- Offline Sync Endpoints ---
  static const String syncPullEndpoint = '/api/v1/sync/pull';
  static const String syncPushEndpoint = '/api/v1/sync/push';

  /// Network timeouts
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);

  /// Validates that release builds do not ship with mock auth, cleartext HTTP,
  /// or local/emulator loopback hosts.
  static void validateForStartup({
    bool isRelease = kReleaseMode,
    String? baseUrl,
    bool? mockAuth,
  }) {
    if (!isRelease) return;

    final effectiveMockAuth = mockAuth ?? useMockAuth;
    if (effectiveMockAuth) {
      throw StateError(
        'Release build misconfiguration: USE_MOCK_AUTH must not be enabled in release mode.',
      );
    }

    final effectiveBaseUrl = (baseUrl ?? apiBaseUrl).trim();
    final uri = Uri.tryParse(effectiveBaseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw StateError(
        'Release build misconfiguration: API_BASE_URL ("$effectiveBaseUrl") is not a valid URL.',
      );
    }

    if (uri.scheme.toLowerCase() != 'https') {
      throw StateError(
        'Release build misconfiguration: API_BASE_URL must use https:// in release mode (got "${uri.scheme}://").',
      );
    }

    final host = uri.host.toLowerCase();
    if (host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1' ||
        host == '10.0.2.2') {
      throw StateError(
        'Release build misconfiguration: API_BASE_URL must not point to local host "$host" in release mode.',
      );
    }
  }
}
