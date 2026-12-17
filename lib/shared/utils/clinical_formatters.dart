import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_en.dart';

/// Formats a child's age from [dateOfBirth] using localized units.
///
/// When [compact] is true (default), renders short units (e.g. `5 mo` / `5 bln`,
/// `1 yr 3 mo` / `1 thn 3 bln`). When false, renders full words (e.g. `5 months` /
/// `5 bulan`, `1 year 3 months` / `1 tahun 3 bulan`).
String formatChildAge(
  DateTime dateOfBirth, {
  DateTime? now,
  AppLocalizations? l10n,
  bool compact = true,
}) {
  l10n ??= AppLocalizationsEn();
  final ref = now ?? DateTime.now();
  int months =
      (ref.year - dateOfBirth.year) * 12 + ref.month - dateOfBirth.month;
  if (ref.day < dateOfBirth.day) months--;
  if (months < 0) months = 0;

  final years = months ~/ 12;
  final remainingMonths = months % 12;

  if (compact) {
    if (years == 0) {
      return l10n.ageMonthsShort(remainingMonths);
    }
    if (remainingMonths == 0) {
      return l10n.ageYearsShort(years);
    }
    return l10n.ageYearsMonthsShort(years, remainingMonths);
  }

  if (years == 0) {
    return l10n.ageMonthsFull(remainingMonths);
  }
  final yearsLabel = l10n.ageYearsFull(years);
  if (remainingMonths == 0) {
    return yearsLabel;
  }
  final monthsLabel = l10n.ageMonthsFull(remainingMonths);
  return l10n.ageYearsMonthsFull(yearsLabel, monthsLabel);
}

/// Formats an overdue duration in days (e.g. `25d overdue` / `25h terlambat`).
String formatOverdueDuration(int days, {AppLocalizations? l10n}) {
  return (l10n ?? AppLocalizationsEn()).overdueDaysDuration(days);
}

/// Formats a compact overdue days count (e.g. `14d` / `14h`).
String formatOverdueDaysShort(int days, {AppLocalizations? l10n}) {
  return (l10n ?? AppLocalizationsEn()).overdueDaysShort(days);
}

/// Formats weight in kilograms using dot decimal and universal `kg` unit.
String formatWeightKg(double weightKg) => '$weightKg kg';

/// Formats length/height/head circumference in centimeters using dot decimal and universal `cm` unit.
String formatLengthCm(double valueCm) => '$valueCm cm';
