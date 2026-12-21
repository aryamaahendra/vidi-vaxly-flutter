import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/update_child_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UpdateChildRequest field clearing', () {
    test('omits untouched null fields from toJson', () {
      const request = UpdateChildRequest(name: 'Budi');
      final json = request.toJson();

      expect(json, {'name': 'Budi'});
      expect(json.containsKey('nik'), isFalse);
      expect(json.containsKey('placeOfBirth'), isFalse);
      expect(json.containsKey('bloodType'), isFalse);
      expect(json.containsKey('disability'), isFalse);
      expect(json.containsKey('contraindicationNotes'), isFalse);
    });

    test('emits explicit null for clearedFields and round-trips JSON', () {
      const request = UpdateChildRequest(
        name: 'Budi',
        sex: ChildSex.male,
        clearedFields: {
          'nik',
          'placeOfBirth',
          'bloodType',
          'disability',
          'contraindicationNotes',
        },
      );

      final json = request.toJson();
      expect(json.containsKey('nik'), isTrue);
      expect(json['nik'], isNull);
      expect(json.containsKey('placeOfBirth'), isTrue);
      expect(json['placeOfBirth'], isNull);
      expect(json.containsKey('bloodType'), isTrue);
      expect(json['bloodType'], isNull);
      expect(json.containsKey('disability'), isTrue);
      expect(json['disability'], isNull);
      expect(json.containsKey('contraindicationNotes'), isTrue);
      expect(json['contraindicationNotes'], isNull);

      final restored = UpdateChildRequest.fromJson(json);
      expect(
        restored.clearedFields,
        equals({
          'nik',
          'placeOfBirth',
          'bloodType',
          'disability',
          'contraindicationNotes',
        }),
      );
      expect(restored.toJson()['nik'], isNull);
      expect(restored.toJson().containsKey('contraindicationNotes'), isTrue);
    });
  });
}
