import '../../l10n/app_localizations.dart';

/// Simple form validation helpers for beginner-friendly input validation.
class Validators {
  Validators._();

  /// Validates that an email is not empty and contains a standard email format.
  static String? validateEmail(String? value, {AppLocalizations? l10n}) {
    if (value == null || value.trim().isEmpty) {
      return l10n?.validatorEmailRequired ?? 'Please enter your email';
    }

    final trimmed = value.trim();
    // Simple email pattern check
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(trimmed)) {
      return l10n?.validatorEmailInvalid ??
          'Please enter a valid email address';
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
      return l10n?.validatorPasswordRequired ?? 'Please enter your password';
    }

    if (value.length < minLength) {
      return l10n?.validatorPasswordMinLength(minLength) ??
          'Password must be at least $minLength characters';
    }

    return null;
  }
}
