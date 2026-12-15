import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/utils/validators.dart';
import 'package:my_app/l10n/app_localizations_en.dart';
import 'package:my_app/l10n/app_localizations_id.dart';

void main() {
  final l10nEn = AppLocalizationsEn();
  final l10nId = AppLocalizationsId();

  group('Validators', () {
    test('validateEmail returns localized messages in en and id', () {
      expect(
        Validators.validateEmail('', l10n: l10nEn),
        l10nEn.validatorEmailRequired,
      );
      expect(
        Validators.validateEmail('', l10n: l10nId),
        l10nId.validatorEmailRequired,
      );
      expect(
        Validators.validateEmail('not-an-email', l10n: l10nEn),
        l10nEn.validatorEmailInvalid,
      );
      expect(
        Validators.validateEmail('not-an-email', l10n: l10nId),
        l10nId.validatorEmailInvalid,
      );
      expect(
        Validators.validateEmail('kader@vidi-vaxly.local', l10n: l10nId),
        isNull,
      );
    });

    test('validatePassword returns localized messages in en and id', () {
      expect(
        Validators.validatePassword('', l10n: l10nEn),
        l10nEn.validatorPasswordRequired,
      );
      expect(
        Validators.validatePassword('', l10n: l10nId),
        l10nId.validatorPasswordRequired,
      );
      expect(
        Validators.validatePassword('123', minLength: 6, l10n: l10nEn),
        l10nEn.validatorPasswordMinLength(6),
      );
      expect(
        Validators.validatePassword('123', minLength: 6, l10n: l10nId),
        l10nId.validatorPasswordMinLength(6),
      );
      expect(Validators.validatePassword('123456', l10n: l10nId), isNull);
    });

    test('validateRequired returns localized messages in en and id', () {
      expect(
        Validators.validateRequired('  ', l10n: l10nEn),
        l10nEn.validatorRequired,
      );
      expect(
        Validators.validateRequired('  ', l10n: l10nId),
        l10nId.validatorRequired,
      );
      expect(
        Validators.validateRequired('', fieldName: 'NIK', l10n: l10nEn),
        l10nEn.validatorFieldRequired('NIK'),
      );
      expect(
        Validators.validateRequired('', fieldName: 'NIK', l10n: l10nId),
        l10nId.validatorFieldRequired('NIK'),
      );
      expect(Validators.validateRequired('Budi', l10n: l10nId), isNull);
    });

    test('validateNik checks 16 digits in en and id', () {
      expect(
        Validators.validateNik('12345', l10n: l10nEn),
        l10nEn.validatorNikInvalid,
      );
      expect(
        Validators.validateNik('12345', l10n: l10nId),
        l10nId.validatorNikInvalid,
      );
      expect(Validators.validateNik('7210010101240001', l10n: l10nId), isNull);
    });

    test('validatePositiveNumber accepts dot decimals and rejects <= 0', () {
      expect(
        Validators.validatePositiveNumber('0', l10n: l10nEn),
        l10nEn.validatorPositiveNumber,
      );
      expect(
        Validators.validatePositiveNumber('-2.5', l10n: l10nId),
        l10nId.validatorPositiveNumber,
      );
      expect(Validators.validatePositiveNumber('8.5', l10n: l10nId), isNull);
    });
  });
}
