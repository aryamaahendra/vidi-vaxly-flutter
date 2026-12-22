import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/overdue.dart';

void main() {
  group('Overdue Models Serialization & Pattern Matching', () {
    test('OverdueRange enum parsing, toWire, label, and pattern matching', () {
      expect(
        OverdueRange.fromString('under_1_month'),
        OverdueRange.under1Month,
      );
      expect(
        OverdueRange.fromString('1_to_3_months'),
        OverdueRange.oneToThreeMonths,
      );
      expect(
        OverdueRange.fromString('over_3_months'),
        OverdueRange.overThreeMonths,
      );
      expect(
        OverdueRange.fromString('UNDER_1_MONTH'),
        OverdueRange.under1Month,
      );

      expect(
        () => OverdueRange.fromString('invalid_range'),
        throwsFormatException,
      );

      expect(OverdueRange.under1Month.toWire(), 'under_1_month');
      expect(OverdueRange.oneToThreeMonths.toWire(), '1_to_3_months');
      expect(OverdueRange.overThreeMonths.toWire(), 'over_3_months');

      expect(OverdueRange.under1Month.label, 'Under 1 month');
      expect(OverdueRange.oneToThreeMonths.label, '1–3 months');
      expect(OverdueRange.overThreeMonths.label, 'Over 3 months');

      // Dart 3 pattern matching
      String matchRange(OverdueRange range) => switch (range) {
        OverdueRange.under1Month => '< 30d',
        OverdueRange.oneToThreeMonths => '30d-90d',
        OverdueRange.overThreeMonths => '> 90d',
      };

      expect(matchRange(OverdueRange.under1Month), '< 30d');
      expect(matchRange(OverdueRange.oneToThreeMonths), '30d-90d');
      expect(matchRange(OverdueRange.overThreeMonths), '> 90d');
    });

    test('OverdueChildDose parses fromJson and serializes toJson', () {
      final json = {
        'vaccineName': 'Polio 2',
        'doseNumber': 2,
        'dueDate': '2023-08-15T00:00:00.000Z',
        'recommendedAgeMonths': 2,
        'daysOverdue': 14,
      };

      final dose = OverdueChildDose.fromJson(json);
      expect(dose.vaccineName, 'Polio 2');
      expect(dose.doseNumber, 2);
      expect(dose.dueDate, DateTime.parse('2023-08-15T00:00:00.000Z'));
      expect(dose.recommendedAgeMonths, 2);
      expect(dose.daysOverdue, 14);

      final out = dose.toJson();
      expect(out['vaccineName'], 'Polio 2');
      expect(out['doseNumber'], 2);
      expect(out['recommendedAgeMonths'], 2);
      expect(out['daysOverdue'], 14);

      expect(() => OverdueChildDose.fromJson(const {}), throwsFormatException);
    });

    test('OverdueGuardian parses fromJson and serializes toJson', () {
      final json = {
        'id': 'g_1',
        'name': 'Siti Rahma',
        'phone': '+6281234567890',
        'relationship': 'MOTHER',
      };

      final guardian = OverdueGuardian.fromJson(json);
      expect(guardian.id, 'g_1');
      expect(guardian.name, 'Siti Rahma');
      expect(guardian.phone, '+6281234567890');
      expect(guardian.relationship, 'MOTHER');

      final out = guardian.toJson();
      expect(out['id'], 'g_1');
      expect(out['name'], 'Siti Rahma');
      expect(out['phone'], '+6281234567890');
      expect(out['relationship'], 'MOTHER');

      expect(() => OverdueGuardian.fromJson(const {}), throwsFormatException);
    });
    test('OverdueGuardian parses when optional id is omitted', () {
      final json = {'name': 'Ibu Fatimah', 'phone': '081234567890'};
      final guardian = OverdueGuardian.fromJson(json);
      expect(guardian.id, isEmpty);
      expect(guardian.name, 'Ibu Fatimah');
      expect(guardian.phone, '081234567890');
    });

    test('OverdueChild parses complete JSON and round-trips correctly', () {
      final json = {
        'id': 'child_1',
        'name': 'Muhammad Rizky',
        'medicalRecordId': 'IMN-2024-00042',
        'facilityId': 'fac_1',
        'facilityName': 'Posyandu Mawar',
        'wilayahId': 'wil_1',
        'wilayahName': 'Desa Kabobona',
        'lastVisitDate': '2023-07-01T00:00:00.000Z',
        'dateOfBirth': '2023-06-15T00:00:00.000Z',
        'sex': 'MALE',
        'daysOverdue': 25,
        'guardians': [
          {
            'id': 'g_1',
            'name': 'Siti Rahma',
            'phone': '+6281234567890',
            'relationship': 'MOTHER',
          },
        ],
        'overdueDoses': [
          {
            'vaccineName': 'Polio 2',
            'doseNumber': 2,
            'dueDate': '2023-08-15T00:00:00.000Z',
            'recommendedAgeMonths': 2,
            'daysOverdue': 25,
          },
        ],
      };

      final child = OverdueChild.fromJson(json);
      expect(child.lastVisitDate, DateTime.utc(2023, 7, 1));
      expect(child.toJson()['lastVisitDate'], json['lastVisitDate']);
      expect(child.id, 'child_1');
      expect(child.name, 'Muhammad Rizky');
      expect(child.medicalRecordId, 'IMN-2024-00042');
      expect(child.facilityId, 'fac_1');
      expect(child.facilityName, 'Posyandu Mawar');
      expect(child.wilayahId, 'wil_1');
      expect(child.wilayahName, 'Desa Kabobona');
      expect(child.dateOfBirth, DateTime.parse('2023-06-15T00:00:00.000Z'));
      expect(child.sex, ChildSex.male);
      expect(child.daysOverdue, 25);
      expect(child.guardians.length, 1);
      expect(child.guardians.first.name, 'Siti Rahma');
      expect(child.overdueDoses.length, 1);
      expect(child.overdueDoses.first.vaccineName, 'Polio 2');

      final out = child.toJson();
      expect(out['id'], 'child_1');
      expect(out['sex'], 'MALE');
      expect(out['daysOverdue'], 25);
      expect(out['guardians'], isNotEmpty);
      expect(out['overdueDoses'], isNotEmpty);

      expect(() => OverdueChild.fromJson(const {}), throwsFormatException);
    });
    test('OverdueChild parses when facilityId and facilityName are null', () {
      final json = {
        'id': 'child_2',
        'name': 'Citra Kirana',
        'medicalRecordId': 'IMN-2024-00045',
        'facilityId': null,
        'facilityName': null,
        'wilayahId': 'wil_2',
        'wilayahName': 'Desa Catchment',
        'dateOfBirth': '2024-01-15T00:00:00.000Z',
        'sex': 'FEMALE',
        'daysOverdue': 12,
        'guardians': [
          {'name': 'Ibu Fatimah'},
        ],
        'overdueDoses': [
          {
            'vaccineName': 'DPT 1',
            'doseNumber': 1,
            'dueDate': '2024-03-15T00:00:00.000Z',
          },
        ],
      };

      final child = OverdueChild.fromJson(json);
      expect(child.id, 'child_2');
      expect(child.facilityId, isNull);
      expect(child.facilityName, isNull);
      expect(child.wilayahName, 'Desa Catchment');
      expect(child.sex, ChildSex.female);
      expect(child.daysOverdue, 12);
      expect(child.guardians.length, 1);
      expect(child.guardians.first.name, 'Ibu Fatimah');
    });

    test('OverdueListResponse parses paginated envelope', () {
      final json = {
        'items': [
          {
            'id': 'child_1',
            'name': 'Muhammad Rizky',
            'medicalRecordId': 'IMN-2024-00042',
            'facilityId': 'fac_1',
            'facilityName': 'Posyandu Mawar',
            'wilayahId': 'wil_1',
            'wilayahName': 'Desa Kabobona',
            'dateOfBirth': '2023-06-15T00:00:00.000Z',
            'sex': 'MALE',
            'daysOverdue': 25,
            'guardians': [],
            'overdueDoses': [],
          },
        ],
        'total': 1,
        'page': 1,
        'pageSize': 15,
        'totalPages': 1,
        'hasNextPage': false,
        'hasPreviousPage': false,
      };

      final response = OverdueListResponse.fromJson(json);
      expect(response.items.length, 1);
      expect(response.total, 1);
      expect(response.page, 1);
      expect(response.pageSize, 15);
      expect(response.totalPages, 1);
      expect(response.hasNextPage, isFalse);
      expect(response.hasPreviousPage, isFalse);

      final out = response.toJson();
      expect(out['total'], 1);
      expect(out['page'], 1);
      expect(out['hasNextPage'], isFalse);

      expect(
        () => OverdueListResponse.fromJson(const {}),
        throwsFormatException,
      );
    });
  });
}
