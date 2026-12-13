import 'package:dio/dio.dart';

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
class AmbiguousWriteTimeoutException extends AppException {
  const AmbiguousWriteTimeoutException([
    super.message = 'The server took too long to respond. Retry or save to the Sync Outbox.',
  ]) : super(code: AppErrorCode.networkError);
}

/// Returns true when a [DioException] failed before reaching the server
/// (connection error, connect timeout, DNS/socket failure).
bool isPreSendConnectionError(DioException e) {
  return e.type == DioExceptionType.connectionError ||
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.unknown;
}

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

  /// Factory constructing [AppException] from a caught [DioException].
  ///
  /// Handles network timeouts, translates server errors (`ApiV1Error`),
  /// and maps standard HTTP status codes (401, 403, 404, 5xx) cleanly.
  factory AppException.fromDio(
    DioException e, {
    String? notFoundMessage,
    String? unauthorizedMessage,
  }) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const AppException(
        'No internet connection. Please check your network and try again.',
        code: AppErrorCode.networkError,
      );
    }

    final statusCode = e.response?.statusCode;
    final data = e.response?.data;

    if (data is Map<String, dynamic>) {
      return AppException.fromApiV1Error(data, statusCode: statusCode);
    }

    if (statusCode == 401) {
      return AppException(
        unauthorizedMessage ?? 'Unauthorized access',
        code: AppErrorCode.unauthorized,
        statusCode: 401,
      );
    }

    if (statusCode == 403) {
      return const AppException(
        'Access denied',
        code: AppErrorCode.forbidden,
        statusCode: 403,
      );
    }

    if (statusCode == 404) {
      return AppException(
        notFoundMessage ?? 'Resource not found',
        code: AppErrorCode.notFound,
        statusCode: 404,
      );
    }

    if (statusCode != null && statusCode >= 500) {
      return AppException(
        'Server error. Please try again later.',
        code: AppErrorCode.internalError,
        statusCode: statusCode,
      );
    }

    return AppException(
      'Something went wrong. Please try again.',
      statusCode: statusCode,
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
    if (details is Map) {
      return (details as Map)['guardianProfileId']?.toString();
    }
    return null;
  }

  /// Resolves conflicting `medicalRecordId` if details contains a duplicate child conflict.
  ///
  /// Explicit contract requirement per spec.md line 79 and Issue #1 criterion 22
  /// for interactive conflict recovery without inspecting raw HTTP status codes.
  String? get conflictingMedicalRecordId {
    if (details is Map) {
      return (details as Map)['medicalRecordId']?.toString();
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
