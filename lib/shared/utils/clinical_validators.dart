import '../../core/utils/validators.dart';
import '../../l10n/app_localizations.dart';

/// Domain-specific input validators shared across clinical features.
class ClinicalValidators {
  ClinicalValidators._();

  /// Validates a 16-digit Indonesian NIK when provided (or required).
  static String? validateNik(
    String? value, {
    AppLocalizations? l10n,
    bool required = true,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required
          ? Validators.validateRequired(value, fieldName: 'NIK', l10n: l10n)
          : null;
    }
    if (!RegExp(r'^\d{16}$').hasMatch(trimmed)) {
      return l10n?.validatorNikInvalid ?? 'NIK must be 16 digits';
    }
    return null;
  }
}
