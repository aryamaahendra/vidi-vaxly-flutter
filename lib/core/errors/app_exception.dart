/// Standard HTTP error codes surfaced in ApiV1Error envelopes.
enum AppErrorCode {
  validationError,
  notFound,
  conflict,
  unauthorized,
  forbidden,
  internalError,
  networkError,
  unknown,
}

/// Custom application exception representing user-friendly error messages and structured API errors.
///
/// Repositories catch low-level errors (such as `DioException`) and throw
/// [AppException] with clear, user-facing text and optional structured fields
/// parsed from `ApiV1Error` (`{ error: { code, message, details } }`).
class AppException implements Exception {
  const AppException(
    this.message, {
    this.code,
    this.statusCode,
    this.details,
    this.rawCode,
  });

  /// Factory constructing [AppException] from parsed `ApiV1Error` json payload.
  factory AppException.fromApiV1Error(
    Map<String, dynamic> json, {
    int? statusCode,
  }) {
    final errorObj = json['error'];
    if (errorObj is Map<String, dynamic>) {
      final rawCode = errorObj['code'] as String?;
      final message =
          errorObj['message'] as String? ??
          'Something went wrong. Please try again.';
      final details = errorObj['details'];

      return AppException(
        message,
        code: _mapRawCode(rawCode, statusCode),
        statusCode: statusCode,
        details: details,
        rawCode: rawCode,
      );
    }

    final fallbackMessage =
        json['message'] as String? ?? 'Something went wrong. Please try again.';
    return AppException(
      fallbackMessage,
      code: _mapStatusCode(statusCode),
      statusCode: statusCode,
      details: json['details'],
    );
  }

  /// Human-friendly error message safe to display in the UI.
  final String message;

  /// High-level typed application error code.
  final AppErrorCode? code;

  /// HTTP status code if originated from an HTTP response.
  final int? statusCode;

  /// Raw error code string returned by the API (e.g. 'CONFLICT', 'NOT_FOUND').
  final String? rawCode;

  /// Optional structured context or validation errors from the API envelope.
  final dynamic details;

  /// Resolves conflicting `guardianProfileId` if details contains a conflict payload.
  ///
  /// Explicit contract requirement per spec.md line 79 and Issue #1 criterion 22
  /// for interactive conflict recovery without inspecting raw HTTP status codes.
  String? get conflictingGuardianProfileId {
    if (details is Map<String, dynamic>) {
      final map = details as Map<String, dynamic>;
      return map['guardianProfileId'] as String?;
    }
    return null;
  }

  /// Resolves conflicting `medicalRecordId` if details contains a duplicate child conflict.
  ///
  /// Explicit contract requirement per spec.md line 79 and Issue #1 criterion 22
  /// for interactive conflict recovery without inspecting raw HTTP status codes.
  String? get conflictingMedicalRecordId {
    if (details is Map<String, dynamic>) {
      final map = details as Map<String, dynamic>;
      return map['medicalRecordId'] as String?;
    }
    return null;
  }

  static AppErrorCode _mapRawCode(String? rawCode, int? statusCode) {
    if (rawCode != null) {
      switch (rawCode.toUpperCase()) {
        case 'VALIDATION_ERROR':
          return AppErrorCode.validationError;
        case 'NOT_FOUND':
          return AppErrorCode.notFound;
        case 'CONFLICT':
          return AppErrorCode.conflict;
        case 'UNAUTHORIZED':
          return AppErrorCode.unauthorized;
        case 'FORBIDDEN':
          return AppErrorCode.forbidden;
        case 'INTERNAL_ERROR':
          return AppErrorCode.internalError;
      }
    }
    return _mapStatusCode(statusCode);
  }

  static AppErrorCode _mapStatusCode(int? statusCode) {
    if (statusCode == null) return AppErrorCode.unknown;
    return switch (statusCode) {
      400 => AppErrorCode.validationError,
      401 => AppErrorCode.unauthorized,
      403 => AppErrorCode.forbidden,
      404 => AppErrorCode.notFound,
      409 => AppErrorCode.conflict,
      >= 500 && < 600 => AppErrorCode.internalError,
      _ => AppErrorCode.unknown,
    };
  }

  @override
  String toString() => message;
}
