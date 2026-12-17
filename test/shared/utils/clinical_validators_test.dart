import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/l10n/app_localizations.dart';
import 'package:my_app/shared/utils/clinical_validators.dart';

void main() {
  final l10nEn = lookupAppLocalizations(const Locale('en'));
  final l10nId = lookupAppLocalizations(const Locale('id'));

  group('ClinicalValidators', () {
    test('validateNik checks 16 digits in en and id', () {
      expect(
        ClinicalValidators.validateNik('12345', l10n: l10nEn),
        l10nEn.validatorNikInvalid,
      );
      expect(
        ClinicalValidators.validateNik('12345', l10n: l10nId),
        l10nId.validatorNikInvalid,
      );
      expect(
        ClinicalValidators.validateNik('7210010101240001', l10n: l10nId),
        isNull,
      );
    });
  });
}
