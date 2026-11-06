import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/children/data/models/child_detail.dart';
import 'package:my_app/features/children/data/models/child_guardian.dart';
import 'package:my_app/features/children/data/models/child_guardian_input.dart';
import 'package:my_app/features/children/data/models/child_list_item.dart';
import 'package:my_app/features/children/data/models/child_registration_result.dart';
import 'package:my_app/features/children/data/models/clinical_triage.dart';
import 'package:my_app/features/children/data/models/create_child_request.dart';
import 'package:my_app/features/children/data/models/paginated_children.dart';
import 'package:my_app/features/children/data/models/update_child_request.dart';
import 'package:my_app/shared/models/immunization_status.dart';

void main() {
  group('Child Models Serialization', () {
    test('ChildGuardian fromJson and toJson', () {
      final json = {
        'id': 'cg_123',
        'name': 'Siti Rahma',
        'relationshipType': 'MOTHER',
        'nik': '3201015505900001',
        'phone': '+6281234567890',
        'address': 'Jl. Melati No. 12',
      };

      final guardian = ChildGuardian.fromJson(json);
      expect(guardian.id, 'cg_123');
      expect(guardian.name, 'Siti Rahma');
      expect(guardian.relationshipType, ChildRelationshipType.mother);
      expect(guardian.nik, '3201015505900001');
      expect(guardian.phone, '+6281234567890');
      expect(guardian.address, 'Jl. Melati No. 12');

      final serialized = guardian.toJson();
      expect(serialized['relationshipType'], 'MOTHER');
      expect(serialized['name'], 'Siti Rahma');
    });

    test('ChildGuardianInput with guardianProfileId and relationshipType', () {
      final input = const ChildGuardianInput(
        relationshipType: ChildRelationshipType.father,
        guardianProfileId: 'gp_existing_456',
      );

      final json = input.toJson();
      expect(json['relationshipType'], 'FATHER');
      expect(json['guardianProfileId'], 'gp_existing_456');

      final parsed = ChildGuardianInput.fromJson(json);
      expect(parsed.relationshipType, ChildRelationshipType.father);
      expect(parsed.guardianProfileId, 'gp_existing_456');
    });

    test('CreateChildRequest serialization with inline guardian', () {
      final request = CreateChildRequest(
        name: 'Muhammad Rizky',
        nik: '3201010101230001',
        placeOfBirth: 'Bogor',
        dateOfBirth: DateTime(2024, 1, 15),
        sex: ChildSex.male,
        bloodType: ChildBloodType.o,
        wilayahId: 'wil_kabobona',
        guardian: const ChildGuardianInput(
          relationshipType: ChildRelationshipType.mother,
          name: 'Siti Rahma',
          nik: '3201015505900001',
          phone: '+6281234567890',
          wilayahId: 'wil_kabobona',
        ),
      );

      final json = request.toJson();
      expect(json['name'], 'Muhammad Rizky');
      expect(json['dateOfBirth'], '2024-01-15T00:00:00.000Z');
      expect(json['sex'], 'MALE');
      expect(json['bloodType'], 'O');
      expect(json['wilayahId'], 'wil_kabobona');
      expect((json['guardian'] as Map)['name'], 'Siti Rahma');
      expect((json['guardian'] as Map)['relationshipType'], 'MOTHER');

      final parsed = CreateChildRequest.fromJson(json);
      expect(parsed.name, 'Muhammad Rizky');
      expect(parsed.sex, ChildSex.male);
      expect(parsed.bloodType, ChildBloodType.o);
      expect(parsed.guardian.relationshipType, ChildRelationshipType.mother);
    });

    test('UpdateChildRequest partial serialization', () {
      final request = UpdateChildRequest(
        name: 'Updated Name',
        bloodType: ChildBloodType.ab,
        dateOfBirth: DateTime(2024, 6, 20, 16, 45),
        wilayahId: 'wil_new',
      );

      final json = request.toJson();
      expect(json['name'], 'Updated Name');
      expect(json['dateOfBirth'], '2024-06-20T00:00:00.000Z');
      expect(json['bloodType'], 'AB');
      expect(json['wilayahId'], 'wil_new');
      expect(json.containsKey('sex'), isFalse);

      final parsed = UpdateChildRequest.fromJson(json);
      expect(parsed.name, 'Updated Name');
      expect(parsed.bloodType, ChildBloodType.ab);
      expect(parsed.sex, isNull);
    });

    test('ChildDetail fromJson and toJson', () {
      final json = {
        'id': 'ch_1',
        'name': 'Muhammad Rizky',
        'dateOfBirth': '2024-01-15T00:00:00.000Z',
        'sex': 'MALE',
        'bloodType': 'O',
        'medicalRecordId': 'IMN-2024-00042',
        'active': true,
        'wilayah': {
          'id': 'wil_kabobona',
          'name': 'Kabobona',
          'code': '72.01.01.2001',
          'level': 'DESA_KELURAHAN',
        },
        'guardians': [
          {
            'id': 'cg_1',
            'name': 'Siti Rahma',
            'relationshipType': 'MOTHER',
            'phone': '+6281234567890',
            'address': 'Jl. Melati',
            'nik': '3201015505900001',
          },
        ],
      };

      final detail = ChildDetail.fromJson(json);
      expect(detail.id, 'ch_1');
      expect(detail.name, 'Muhammad Rizky');
      expect(detail.sex, ChildSex.male);
      expect(detail.bloodType, ChildBloodType.o);
      expect(detail.guardians.length, 1);
      expect(
        detail.guardians.first.relationshipType,
        ChildRelationshipType.mother,
      );

      final serialized = detail.toJson();
      expect(serialized['name'], 'Muhammad Rizky');
      expect(serialized['sex'], 'MALE');
    });

    test('PaginatedChildren fromJson', () {
      final json = {
        'items': [
          {
            'id': 'ch_1',
            'name': 'Muhammad Rizky',
            'medicalRecordId': 'IMN-2024-00042',
            'dateOfBirth': '2024-01-15T00:00:00.000Z',
            'sex': 'MALE',
            'wilayah': {'id': 'wil_1', 'name': 'Kabobona'},
            'guardians': [],
            'immunizationStatus': {
              'childId': 'ch_1',
              'childOverallStatus': 'up_to_date',
              'seriesCompletion': {
                'isComplete': false,
                'totalSeries': 5,
                'completedSeries': 3,
              },
            },
            'latestGrowthMeasurement': {
              'weightKg': 7.5,
              'heightCm': 68.0,
              'measuredAt': '2024-02-01T00:00:00.000Z',
            },
          },
        ],
        'total': 1,
        'page': 1,
        'pageSize': 15,
        'totalPages': 1,
      };

      final paginated = PaginatedChildren.fromJson(json);
      expect(paginated.total, 1);
      expect(paginated.items.length, 1);
      expect(paginated.items.first.name, 'Muhammad Rizky');
      expect(paginated.items.first.latestGrowthMeasurement?.weightKg, 7.5);
      expect(
        paginated.items.first.immunizationStatus?.seriesCompletion?.isComplete,
        isFalse,
      );
      expect(
        paginated.items.first.immunizationStatus?.seriesCompletion?.totalSeries,
        5,
      );
      expect(
        paginated
            .items
            .first
            .immunizationStatus
            ?.seriesCompletion
            ?.completedSeries,
        3,
      );
      expect(paginated.hasNextPage, isFalse);
      expect(paginated.hasPreviousPage, isFalse);
    });

    test('ChildRosterImmunizationStatus parses seriesCompletion fromJson', () {
      final json = {
        'childId': 'ch_1',
        'childOverallStatus': 'up_to_date',
        'seriesCompletion': {
          'isComplete': true,
          'totalSeries': 6,
          'completedSeries': 6,
        },
      };

      final status = ChildRosterImmunizationStatus.fromJson(json);
      expect(status.childId, 'ch_1');
      expect(status.childOverallStatus, 'up_to_date');
      expect(status.seriesCompletion, isNotNull);
      expect(status.seriesCompletion!.isComplete, isTrue);
      expect(status.seriesCompletion!.totalSeries, 6);
      expect(status.seriesCompletion!.completedSeries, 6);
    });

    test('ChildRosterImmunizationStatus handles null seriesCompletion', () {
      final json = {'childId': 'ch_2', 'childOverallStatus': 'overdue'};

      final status = ChildRosterImmunizationStatus.fromJson(json);
      expect(status.childId, 'ch_2');
      expect(status.childOverallStatus, 'overdue');
      expect(status.seriesCompletion, isNull);
    });

    test('ChildRosterImmunizationStatus toJson round-trips correctly', () {
      const statusWithSeries = ChildRosterImmunizationStatus(
        childId: 'ch_1',
        childOverallStatus: 'up_to_date',
        seriesCompletion: SeriesCompletion(
          isComplete: false,
          totalSeries: 5,
          completedSeries: 4,
        ),
      );

      final jsonWithSeries = statusWithSeries.toJson();
      expect(jsonWithSeries['childId'], 'ch_1');
      expect(jsonWithSeries['childOverallStatus'], 'up_to_date');
      expect(jsonWithSeries['seriesCompletion'], {
        'isComplete': false,
        'totalSeries': 5,
        'completedSeries': 4,
      });
      expect(jsonWithSeries.containsKey('totalVaccines'), isFalse);
      expect(jsonWithSeries.containsKey('completedVaccines'), isFalse);

      const statusWithoutSeries = ChildRosterImmunizationStatus(
        childId: 'ch_2',
        childOverallStatus: 'complete_for_age',
      );

      final jsonWithoutSeries = statusWithoutSeries.toJson();
      expect(jsonWithoutSeries['childId'], 'ch_2');
      expect(jsonWithoutSeries['childOverallStatus'], 'complete_for_age');
      expect(jsonWithoutSeries.containsKey('seriesCompletion'), isFalse);
      expect(jsonWithoutSeries.containsKey('totalVaccines'), isFalse);
      expect(jsonWithoutSeries.containsKey('completedVaccines'), isFalse);
    });

    test('ClinicalTriage fromJson and pattern matching', () {
      final json = {
        'id': 'ch_1',
        'name': 'Muhammad Rizky',
        'sex': 'MALE',
        'dateOfBirth': '2024-01-15T00:00:00.000Z',
        'medicalRecordId': 'IMN-2024-00042',
        'active': true,
        'wilayah': {'id': 'wil_1', 'name': 'Kabobona'},
        'guardians': [
          {
            'id': 'cg_1',
            'name': 'Siti Rahma',
            'relationship': 'MOTHER',
            'phone': '+6281234567890',
          },
        ],
        'immunizationStatus': {
          'childId': 'ch_1',
          'childOverallStatus': 'up_to_date',
          'dosesCompleted': 3,
          'vaccines': [],
          'overdueDoses': [],
          'nextDueDoses': [],
          'dosesDueToday': [],
          'seriesCompletion': {
            'isComplete': false,
            'totalSeries': 5,
            'completedSeries': 3,
          },
        },
        'latestGrowthMeasurement': {
          'weightKg': 7.5,
          'heightCm': 68.0,
          'headCircumferenceCm': 43.0,
          'visitDate': '2024-02-01T00:00:00.000Z',
        },
        'recentVisits': [
          {
            'id': 'vis_1',
            'visitDate': '2024-02-01T00:00:00.000Z',
            'facilityName': 'Posyandu Melati',
            'administeredVaccines': ['Polio 1'],
          },
        ],
      };

      final triage = ClinicalTriage.fromJson(json);
      expect(triage.medicalRecordId, 'IMN-2024-00042');
      expect(triage.guardians.first.relationship, 'MOTHER');
      expect(triage.latestGrowthMeasurement?.headCircumferenceCm, 43.0);
      expect(triage.recentVisits.first.administeredVaccines, ['Polio 1']);
    });

    test('ChildRegistrationResult sealed hierarchy pattern matching', () {
      const ChildRegistrationResult result = ChildRegistrationGuardianConflict(
        guardianProfileId: 'gp_123',
        message: 'Guardian exists',
      );

      final label = switch (result) {
        ChildRegistrationSuccess() => 'success',
        ChildRegistrationGuardianConflict(:final guardianProfileId) =>
          'conflict_guardian_$guardianProfileId',
        ChildRegistrationDuplicateNikConflict(:final medicalRecordId) =>
          'conflict_child_$medicalRecordId',
      };

      expect(label, 'conflict_guardian_gp_123');
    });
  });
}
