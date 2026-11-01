/// Custom application exception representing user-friendly error messages.
///
/// Repositories catch low-level errors (such as DioException) and throw
/// [AppException] with clear, user-facing text so UI components never
/// have to deal with raw HTTP status codes or low-level network details.
class AppException implements Exception {
  const AppException(this.message);

  /// Human-friendly error message safe to display in the UI.
  final String message;

  @override
  String toString() => message;
}
