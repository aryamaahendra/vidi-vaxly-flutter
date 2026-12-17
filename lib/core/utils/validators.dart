import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_en.dart';

/// Simple form validation helpers for beginner-friendly input validation.
class Validators {
  Validators._();

  /// Validates that an email is not empty and contains a standard email format.
  static String? validateEmail(String? value, {AppLocalizations? l10n}) {
    if (value == null || value.trim().isEmpty) {
      return (l10n ?? AppLocalizationsEn()).validatorEmailRequired;
    }

    final trimmed = value.trim();
    // Simple email pattern check
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(trimmed)) {
      return (l10n ?? AppLocalizationsEn()).validatorEmailInvalid;
    }

    return null;
  }

  /// Validates that a password is not empty and meets minimum length.
  static String? validatePassword(
    String? value, {
    int minLength = 6,
    AppLocalizations? l10n,
  }) {
    if (value == null || value.isEmpty) {
      return (l10n ?? AppLocalizationsEn()).validatorPasswordRequired;
    }

    if (value.length < minLength) {
      return (l10n ?? AppLocalizationsEn()).validatorPasswordMinLength(
        minLength,
      );
    }

    return null;
  }

  /// Validates that a required text field is non-empty.
  static String? validateRequired(
    String? value, {
    String? fieldName,
    AppLocalizations? l10n,
  }) {
    if (value == null || value.trim().isEmpty) {
      if (fieldName != null && fieldName.trim().isNotEmpty) {
        return (l10n ?? AppLocalizationsEn()).validatorFieldRequired(fieldName);
      }
      return (l10n ?? AppLocalizationsEn()).validatorRequired;
    }
    return null;
  }

  /// Validates a positive decimal number (dot separator).
  static String? validatePositiveNumber(
    String? value, {
    AppLocalizations? l10n,
    bool required = true,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? validateRequired(value, l10n: l10n) : null;
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed <= 0) {
      return (l10n ?? AppLocalizationsEn()).validatorPositiveNumber;
    }
    return null;
  }
}
