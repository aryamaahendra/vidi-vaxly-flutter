import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ARB catalog parity (en & id)', () {
    Map<String, dynamic> loadArb(String path) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: 'Missing ARB file at $path');
      return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    }

    Set<String> messageKeys(Map<String, dynamic> arb) {
      return arb.keys.where((k) => !k.startsWith('@')).toSet();
    }

    test('en and id catalogs have identical non-empty message keys', () {
      final enArb = loadArb('lib/l10n/app_en.arb');
      final idArb = loadArb('lib/l10n/app_id.arb');

      expect(enArb['@@locale'], 'en');
      expect(idArb['@@locale'], 'id');

      final enKeys = messageKeys(enArb);
      final idKeys = messageKeys(idArb);

      final missingInId = enKeys.difference(idKeys);
      final extraInId = idKeys.difference(enKeys);

      expect(
        missingInId,
        isEmpty,
        reason:
            'Keys present in app_en.arb but missing in app_id.arb: $missingInId',
      );
      expect(
        extraInId,
        isEmpty,
        reason:
            'Extra keys in app_id.arb not present in app_en.arb: $extraInId',
      );

      for (final key in enKeys) {
        final enValue = enArb[key];
        final idValue = idArb[key];

        expect(
          enValue,
          isA<String>(),
          reason: 'Key "$key" in app_en.arb must be a String',
        );
        expect(
          (enValue as String).trim(),
          isNotEmpty,
          reason: 'Key "$key" in app_en.arb must not be empty',
        );

        expect(
          idValue,
          isA<String>(),
          reason: 'Key "$key" in app_id.arb must be a String',
        );
        expect(
          (idValue as String).trim(),
          isNotEmpty,
          reason: 'Key "$key" in app_id.arb must not be empty',
        );
      }
    });
  });
}
