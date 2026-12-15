import '../../l10n/app_localizations.dart';
import '../errors/app_exception.dart';

/// Maps [AppException], [AmbiguousWriteTimeoutException], and arbitrary errors
/// to localized UI messages in [l10n] without ever leaking raw backend strings.
String localizeError(Object error, AppLocalizations l10n) {
  if (error is AmbiguousWriteTimeoutException) {
    return l10n.errorAmbiguousWriteTimeout;
  }

  if (error is AppException) {
    final raw = error.rawCode?.trim().toUpperCase();
    switch (raw) {
      case 'AMBIGUOUS_WRITE_TIMEOUT':
        return l10n.errorAmbiguousWriteTimeout;
      case 'VALIDATION_ERROR':
        return l10n.errorValidation;
      case 'NOT_FOUND':
        return l10n.errorNotFound;
      case 'CONFLICT':
        return l10n.errorConflict;
      case 'UNAUTHORIZED':
        return l10n.errorUnauthorized;
      case 'FORBIDDEN':
        return l10n.errorForbidden;
      case 'INTERNAL_ERROR':
        return l10n.errorInternal;
      case 'NETWORK_ERROR':
      case 'TIMEOUT':
        return l10n.errorNetwork;
    }

    return switch (error.code) {
      AppErrorCode.validationError => l10n.errorValidation,
      AppErrorCode.notFound => l10n.errorNotFound,
      AppErrorCode.conflict => l10n.errorConflict,
      AppErrorCode.unauthorized => l10n.errorUnauthorized,
      AppErrorCode.forbidden => l10n.errorForbidden,
      AppErrorCode.internalError => l10n.errorInternal,
      AppErrorCode.networkError => l10n.errorNetwork,
      AppErrorCode.unknown || null => l10n.errorGeneric,
    };
  }

  return l10n.errorGeneric;
}
