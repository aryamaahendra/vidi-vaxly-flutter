import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/utils/uuid_utils.dart';

void main() {
  group('UuidUtils.v4', () {
    test('Generates valid RFC 4122 v4 UUID format', () {
      final uuidRegex = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );

      for (var i = 0; i < 50; i++) {
        final id = UuidUtils.v4();
        expect(
          uuidRegex.hasMatch(id),
          isTrue,
          reason: 'UUID $id is not valid v4',
        );
      }
    });

    test('Generates distinct UUIDs across consecutive invocations', () {
      final ids = List.generate(100, (_) => UuidUtils.v4());
      final uniqueIds = ids.toSet();
      expect(uniqueIds.length, 100);
    });

    test('Works with deterministic Random instance for tests', () {
      final rng1 = Random(42);
      final rng2 = Random(42);

      final id1 = UuidUtils.v4(rng1);
      final id2 = UuidUtils.v4(rng2);

      expect(id1, equals(id2));
    });
  });
}
