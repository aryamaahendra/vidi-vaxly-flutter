import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/visits/data/models/create_visit_request.dart';
import 'package:my_app/features/visits/data/models/growth_measurement.dart';
import 'package:my_app/features/visits/data/models/immunization_record.dart';
import 'package:my_app/features/visits/data/models/kipi_report.dart';
import 'package:my_app/features/visits/data/models/update_visit_request.dart';
import 'package:my_app/features/visits/data/models/visit.dart';

void main() {
  group('Visit Models Serialization', () {
    test('VisitStatus toWire and fromString', () {
      expect(
        VisitStatus.fromString('COMMITTED'),
        equals(VisitStatus.committed),
      );
      expect(
        VisitStatus.fromString('UNCOMMITTED'),
        equals(VisitStatus.uncommitted),
      );
      expect(VisitStatus.committed.toWire(), equals('COMMITTED'));
      expect(VisitStatus.uncommitted.toWire(), equals('UNCOMMITTED'));
      expect(() => VisitStatus.fromString('INVALID'), throwsFormatException);
    });

    test('VisitFacility serialization round trip', () {
      final facility = const VisitFacility(
        id: 'fac_1',
        name: 'Posyandu Melati',
      );
      final json = facility.toJson();
      expect(json, equals({'id': 'fac_1', 'name': 'Posyandu Melati'}));

      final fromJson = VisitFacility.fromJson(json);
      expect(fromJson.id, equals('fac_1'));
      expect(fromJson.name, equals('Posyandu Melati'));
    });

    test('VisitUser serialization round trip', () {
      final user = const VisitUser(id: 'usr_1', name: 'Bidan Dewi');
      final json = user.toJson();
      expect(json, equals({'id': 'usr_1', 'name': 'Bidan Dewi'}));

      final fromJson = VisitUser.fromJson(json);
      expect(fromJson.id, equals('usr_1'));
      expect(fromJson.name, equals('Bidan Dewi'));
    });

    test('ImmunizationRecord serialization round trip', () {
      final record = ImmunizationRecord(
        id: 'ir_1',
        visitId: 'vis_1',
        vaccineId: 'vac_bcg',
        vaccineDoseScheduleId: 'vds_1',
        doseNumber: 1,
        lotBatch: 'BCG-2024-01',
        vaccineNameSnapshot: 'BCG',
        createdAt: DateTime.parse('2026-01-10T08:00:00.000Z'),
        updatedAt: DateTime.parse('2026-01-10T08:00:00.000Z'),
        vaccine: const ImmunizationVaccine(id: 'vac_bcg', name: 'BCG'),
      );

      final json = record.toJson();
      expect(json['id'], equals('ir_1'));
      expect(json['lotBatch'], equals('BCG-2024-01'));
      expect(json['vaccine']['name'], equals('BCG'));

      final fromJson = ImmunizationRecord.fromJson(json);
      expect(fromJson.id, equals('ir_1'));
      expect(fromJson.vaccine.name, equals('BCG'));
      expect(fromJson.doseNumber, equals(1));
    });

    test('GrowthMeasurement serialization round trip', () {
      final growth = GrowthMeasurement(
        id: 'gm_1',
        visitId: 'vis_1',
        weightKg: 4.2,
        heightCm: 53.5,
        headCircumferenceCm: 36.0,
        createdAt: DateTime.parse('2026-01-10T08:00:00.000Z'),
        updatedAt: DateTime.parse('2026-01-10T08:00:00.000Z'),
      );

      final json = growth.toJson();
      expect(json['weightKg'], equals(4.2));
      expect(json['heightCm'], equals(53.5));
      expect(json['headCircumferenceCm'], equals(36.0));

      final fromJson = GrowthMeasurement.fromJson(json);
      expect(fromJson.weightKg, equals(4.2));
      expect(fromJson.heightCm, equals(53.5));
      expect(fromJson.headCircumferenceCm, equals(36.0));
    });

    test('KipiReport serialization round trip', () {
      final kipi = KipiReport(
        id: 'kipi_1',
        visitId: 'vis_1',
        immunizationRecordId: 'ir_1',
        reactionTypeId: 'rx_fever',
        reactionTypeNameSnapshot: 'Demam Ringan',
        notes: 'Suhu 37.8 C',
        createdAt: DateTime.parse('2026-01-10T08:00:00.000Z'),
        updatedAt: DateTime.parse('2026-01-10T08:00:00.000Z'),
        reactionType: const KipiReactionType(
          id: 'rx_fever',
          name: 'Demam Ringan',
        ),
        immunizationRecord: const KipiImmunizationRecordSummary(
          id: 'ir_1',
          vaccineNameSnapshot: 'BCG',
          doseNumber: 1,
        ),
      );

      final json = kipi.toJson();
      expect(json['reactionTypeId'], equals('rx_fever'));
      expect(json['immunizationRecord']['vaccineNameSnapshot'], equals('BCG'));

      final fromJson = KipiReport.fromJson(json);
      expect(fromJson.reactionTypeNameSnapshot, equals('Demam Ringan'));
      expect(fromJson.notes, equals('Suhu 37.8 C'));
    });

    test('Visit model serialization round trip with full sub-records', () {
      final visit = Visit(
        id: 'vis_100',
        childId: 'ch_1',
        facilityId: 'fac_1',
        recordedById: 'usr_1',
        status: VisitStatus.committed,
        committedAt: DateTime.parse('2026-01-10T09:00:00.000Z'),
        committedById: 'usr_1',
        committedBy: const VisitUser(id: 'usr_1', name: 'Bidan Dewi'),
        active: true,
        visitDate: DateTime.parse('2026-01-10T08:30:00.000Z'),
        recordedAt: DateTime.parse('2026-01-10T08:30:00.000Z'),
        temperature: 36.7,
        isDateEstimated: false,
        idempotencyKey: 'a0000000-0000-4000-8000-000000000001',
        createdAt: DateTime.parse('2026-01-10T08:30:00.000Z'),
        updatedAt: DateTime.parse('2026-01-10T09:00:00.000Z'),
        facility: const VisitFacility(id: 'fac_1', name: 'Posyandu Mawar'),
        recordedBy: const VisitUser(id: 'usr_1', name: 'Bidan Dewi'),
        immunizations: [
          ImmunizationRecord(
            id: 'ir_1',
            visitId: 'vis_100',
            vaccineId: 'vac_polio1',
            doseNumber: 1,
            vaccineNameSnapshot: 'Polio 1',
            createdAt: DateTime.parse('2026-01-10T08:30:00.000Z'),
            updatedAt: DateTime.parse('2026-01-10T08:30:00.000Z'),
            vaccine: const ImmunizationVaccine(
              id: 'vac_polio1',
              name: 'Polio 1',
            ),
          ),
        ],
        growthMeasurement: GrowthMeasurement(
          id: 'gm_1',
          visitId: 'vis_100',
          weightKg: 6.5,
          heightCm: 62.0,
          createdAt: DateTime.parse('2026-01-10T08:30:00.000Z'),
          updatedAt: DateTime.parse('2026-01-10T08:30:00.000Z'),
        ),
        kipiReports: [],
      );

      expect(visit.isCommitted, isTrue);
      expect(visit.isDraft, isFalse);

      final json = visit.toJson();
      expect(json['id'], equals('vis_100'));
      expect(json['status'], equals('COMMITTED'));
      expect(json['temperature'], equals(36.7));
      expect(
        json['idempotencyKey'],
        equals('a0000000-0000-4000-8000-000000000001'),
      );
      expect((json['immunizations'] as List).length, equals(1));
      expect(json['growthMeasurement']['weightKg'], equals(6.5));

      final fromJson = Visit.fromJson(json);
      expect(fromJson.id, equals('vis_100'));
      expect(fromJson.status, equals(VisitStatus.committed));
      expect(fromJson.growthMeasurement?.heightCm, equals(62.0));
      expect(
        fromJson.immunizations.first.vaccineNameSnapshot,
        equals('Polio 1'),
      );
    });

    test('CreateVisitRequest serialization and defaults', () {
      final req = CreateVisitRequest(
        childId: 'ch_1',
        facilityId: 'fac_1',
        visitDate: DateTime(2026, 1, 15, 14, 30),
        temperature: 36.6,
        commit: true,
        immunizations: [
          const CreateImmunizationRecordInput(
            vaccineId: 'vac_dpt1',
            doseNumber: 1,
            lotBatch: 'DPT-01',
          ),
        ],
        growthMeasurement: const CreateGrowthMeasurementRecordInput(
          weightKg: 7.1,
          heightCm: 65.0,
        ),
      );

      final json = req.toJson();
      expect(json['commit'], isTrue);
      expect(json['childId'], equals('ch_1'));
      expect(json['visitDate'], equals('2026-01-15T00:00:00.000Z'));
      expect(json['growthMeasurement']['weightKg'], equals(7.1));
      expect(json['immunizations'][0]['lotBatch'], equals('DPT-01'));

      final fromJson = CreateVisitRequest.fromJson(json);
      expect(fromJson.commit, isTrue);
      expect(fromJson.growthMeasurement?.weightKg, equals(7.1));
      expect(fromJson.immunizations.first.doseNumber, equals(1));
    });

    test('UpdateVisitRequest serialization with explicit clears', () {
      final reqWithClears = const UpdateVisitRequest(
        clearTemperature: true,
        clearGrowthMeasurement: true,
      );

      final jsonWithClears = reqWithClears.toJson();
      expect(jsonWithClears.containsKey('temperature'), isTrue);
      expect(jsonWithClears['temperature'], isNull);
      expect(jsonWithClears.containsKey('growthMeasurement'), isTrue);
      expect(jsonWithClears['growthMeasurement'], isNull);

      final reqWithValues = UpdateVisitRequest(
        visitDate: DateTime(2026, 2, 20, 16, 45),
        temperature: 37.1,
        growthMeasurement: const CreateGrowthMeasurementRecordInput(
          weightKg: 8.0,
          heightCm: 68.0,
        ),
      );

      final jsonWithValues = reqWithValues.toJson();
      expect(jsonWithValues['visitDate'], equals('2026-02-20T00:00:00.000Z'));
      expect(jsonWithValues['temperature'], equals(37.1));
      expect(jsonWithValues['growthMeasurement']['weightKg'], equals(8.0));
    });
  });
}
