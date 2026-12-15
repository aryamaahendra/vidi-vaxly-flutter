import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/l10n/error_localizer.dart';
import 'package:my_app/l10n/app_localizations_en.dart';
import 'package:my_app/l10n/app_localizations_id.dart';

void main() {
  final l10nEn = AppLocalizationsEn();
  final l10nId = AppLocalizationsId();

  group('localizeError', () {
    test('maps AmbiguousWriteTimeoutException in en and id without leaking raw message', () {
      const error = AmbiguousWriteTimeoutException('RAW_TIMEOUT_SECRET');

      final enText = localizeError(error, l10nEn);
      final idText = localizeError(error, l10nId);

      expect(enText, l10nEn.errorAmbiguousWriteTimeout);
      expect(idText, l10nId.errorAmbiguousWriteTimeout);
      expect(enText, isNot(contains('RAW_TIMEOUT_SECRET')));
      expect(idText, isNot(contains('RAW_TIMEOUT_SECRET')));
    });

    test('maps every AppErrorCode in en and id and never leaks raw backend message', () {
      final cases = <(AppErrorCode, String Function(dynamic l))>[
        (AppErrorCode.validationError, (l) => l.errorValidation as String),
        (AppErrorCode.notFound, (l) => l.errorNotFound as String),
        (AppErrorCode.conflict, (l) => l.errorConflict as String),
        (AppErrorCode.unauthorized, (l) => l.errorUnauthorized as String),
        (AppErrorCode.forbidden, (l) => l.errorForbidden as String),
        (AppErrorCode.internalError, (l) => l.errorInternal as String),
        (AppErrorCode.networkError, (l) => l.errorNetwork as String),
        (AppErrorCode.unknown, (l) => l.errorGeneric as String),
      ];

      for (final (code, expected) in cases) {
        final err = AppException('RAW_BACKEND_LEAK_$code', code: code);
        final enText = localizeError(err, l10nEn);
        final idText = localizeError(err, l10nId);

        expect(enText, expected(l10nEn));
        expect(idText, expected(l10nId));
        expect(enText, isNot(contains('RAW_BACKEND_LEAK')));
        expect(idText, isNot(contains('RAW_BACKEND_LEAK')));
      }
    });

    test(
      'maps known rawCode even when code is null and never leaks raw message',
      () {
        const err = AppException(
          'SQLSTATE[23505]: duplicate key',
          rawCode: 'CONFLICT',
        );

        expect(localizeError(err, l10nEn), l10nEn.errorConflict);
        expect(localizeError(err, l10nId), l10nId.errorConflict);
        expect(localizeError(err, l10nId), isNot(contains('SQLSTATE')));
      },
    );

    test('maps unknown AppException and arbitrary Object to generic localized message', () {
      const unknownAppErr = AppException('Internal stack trace leak');
      final arbitraryErr = StateError('Secret state error');

      expect(localizeError(unknownAppErr, l10nEn), l10nEn.errorGeneric);
      expect(localizeError(unknownAppErr, l10nId), l10nId.errorGeneric);
      expect(localizeError(arbitraryErr, l10nEn), l10nEn.errorGeneric);
      expect(localizeError(arbitraryErr, l10nId), l10nId.errorGeneric);
    });
  });
}
