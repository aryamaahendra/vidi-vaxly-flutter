import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/shared/models/catalogs.dart';
import 'package:my_app/shared/models/facility.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/models/wilayah.dart';

void main() {
  group('Catalogs & Vaccines Models', () {
    test('VaccineDoseSchedule parses valid JSON and round-trips to JSON', () {
      final json = {
        'id': 'vds_polio_1',
        'vaccineId': 'vac_polio',
        'doseNumber': 1,
        'recommendedAgeMonths': 1,
        'minIntervalDays': 28,
        'active': true,
        'createdAt': '2026-01-01T00:00:00.000Z',
        'updatedAt': '2026-01-02T00:00:00.000Z',
      };

      final schedule = VaccineDoseSchedule.fromJson(json);
      expect(schedule.id, 'vds_polio_1');
      expect(schedule.doseNumber, 1);
      expect(schedule.recommendedAgeMonths, 1);
      expect(schedule.minIntervalDays, 28);
      expect(schedule.active, isTrue);

      final out = schedule.toJson();
      expect(out['id'], 'vds_polio_1');
      expect(out['minIntervalDays'], 28);
    });

    test('Vaccine parses with nested dose schedules', () {
      final json = {
        'id': 'vac_polio',
        'name': 'Polio (bOPV)',
        'description': 'Oral Poliovirus Vaccine',
        'active': true,
        'doses': [
          {
            'id': 'vds_1',
            'vaccineId': 'vac_polio',
            'doseNumber': 1,
            'recommendedAgeMonths': 1,
          },
        ],
      };

      final vaccine = Vaccine.fromJson(json);
      expect(vaccine.id, 'vac_polio');
      expect(vaccine.name, 'Polio (bOPV)');
      expect(vaccine.doses.length, 1);
      expect(vaccine.doses.first.id, 'vds_1');
    });

    test('ReactionType parses valid JSON', () {
      final json = {
        'id': 'rx_fever',
        'name': 'Demam Ringan',
        'description': 'Suhu tubuh naik',
        'active': true,
      };

      final reaction = ReactionType.fromJson(json);
      expect(reaction.id, 'rx_fever');
      expect(reaction.name, 'Demam Ringan');
      expect(reaction.active, isTrue);
    });

    test('Catalogs parses combined payload', () {
      final json = {
        'vaccines': [
          {'id': 'vac_bcg', 'name': 'BCG', 'doses': []},
        ],
        'reactionTypes': [
          {'id': 'rx_1', 'name': 'Demam'},
        ],
      };

      final catalogs = Catalogs.fromJson(json);
      expect(catalogs.vaccines.length, 1);
      expect(catalogs.reactionTypes.length, 1);
    });

    test(
      'Catalogs.activeOnly filters inactive vaccines, schedules, and reactions',
      () {
        const activeSchedule = VaccineDoseSchedule(
          id: 's_1',
          vaccineId: 'v_1',
          doseNumber: 1,
          recommendedAgeMonths: 0,
          active: true,
        );
        const inactiveSchedule = VaccineDoseSchedule(
          id: 's_2',
          vaccineId: 'v_1',
          doseNumber: 2,
          recommendedAgeMonths: 1,
          active: false,
        );
        const activeVaccine = Vaccine(
          id: 'v_1',
          name: 'HepB',
          active: true,
          doses: [activeSchedule, inactiveSchedule],
        );
        const inactiveVaccine = Vaccine(
          id: 'v_2',
          name: 'OldVaccine',
          active: false,
          doses: [activeSchedule],
        );
        const activeReaction = ReactionType(
          id: 'r_1',
          name: 'Demam',
          active: true,
        );
        const inactiveReaction = ReactionType(
          id: 'r_2',
          name: 'DeprecatedReaction',
          active: false,
        );

        const catalogs = Catalogs(
          vaccines: [activeVaccine, inactiveVaccine],
          reactionTypes: [activeReaction, inactiveReaction],
        );

        final filtered = catalogs.activeOnly();
        expect(filtered.vaccines.length, 1);
        expect(filtered.vaccines.first.id, 'v_1');
        expect(filtered.vaccines.first.doses.length, 1);
        expect(filtered.vaccines.first.doses.first.id, 's_1');
        expect(filtered.reactionTypes.length, 1);
        expect(filtered.reactionTypes.first.id, 'r_1');
      },
    );
  });

  group('Facility Models', () {
    test('Facility parses POSYANDU and PUSKESMAS with nested wilayah', () {
      final json = {
        'id': 'fac_1',
        'name': 'Posyandu Melati',
        'type': 'POSYANDU',
        'address': 'Jl. Mawar',
        'code': 'POS-01',
        'wilayahId': 'wil_1',
        'wilayah': {
          'id': 'wil_1',
          'code': '72.01',
          'name': 'Desa Melati',
          'level': 'DESA_KELURAHAN',
        },
        'active': true,
      };

      final facility = Facility.fromJson(json);
      expect(facility.id, 'fac_1');
      expect(facility.type, FacilityType.posyandu);
      expect(facility.wilayah?.name, 'Desa Melati');
      expect(facility.toJson()['type'], 'POSYANDU');
    });

    test('FacilityType accepts strictly POSYANDU and PUSKESMAS, rejects non-v1 types', () {
      expect(FacilityType.fromString('POSYANDU'), FacilityType.posyandu);
      expect(FacilityType.fromString('PUSKESMAS'), FacilityType.puskesmas);
      expect(FacilityType.fromString('posyandu'), FacilityType.posyandu);
      expect(FacilityType.fromString('puskesmas'), FacilityType.puskesmas);

      expect(FacilityType.posyandu.toWire(), 'POSYANDU');
      expect(FacilityType.puskesmas.toWire(), 'PUSKESMAS');

      expect(
        () => FacilityType.fromString('PUSTU'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => FacilityType.fromString('KLINIK'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => FacilityType.fromString('RSUD'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => FacilityType.fromString('HOSPITAL'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('Wilayah Models', () {
    test('WilayahLevel enum converts to and from wire values', () {
      expect(WilayahLevel.fromString('PROVINSI'), WilayahLevel.provinsi);
      expect(
        WilayahLevel.fromString('KABUPATEN_KOTA'),
        WilayahLevel.kabupatenKota,
      );
      expect(WilayahLevel.fromString('KECAMATAN'), WilayahLevel.kecamatan);
      expect(
        WilayahLevel.fromString('DESA_KELURAHAN'),
        WilayahLevel.desaKelurahan,
      );

      expect(WilayahLevel.provinsi.toWire(), 'PROVINSI');
      expect(WilayahLevel.kabupatenKota.toWire(), 'KABUPATEN_KOTA');
      expect(WilayahLevel.kecamatan.toWire(), 'KECAMATAN');
      expect(WilayahLevel.desaKelurahan.toWire(), 'DESA_KELURAHAN');
    });

    test('Wilayah parses nested recursive parent chain', () {
      final json = {
        'id': 'wil_desa',
        'level': 'DESA_KELURAHAN',
        'code': '72.10.12.2011',
        'name': 'KABOBONA',
        'parentId': 'wil_kec',
        'parent': {
          'id': 'wil_kec',
          'name': 'KECAMATAN DOLO',
          'level': 'KECAMATAN',
          'parentId': 'wil_kab',
          'parent': {
            'id': 'wil_kab',
            'name': 'KABUPATEN SIGI',
            'level': 'KABUPATEN_KOTA',
            'parentId': 'wil_prov',
            'parent': {
              'id': 'wil_prov',
              'name': 'SULAWESI TENGAH',
              'level': 'PROVINSI',
            },
          },
        },
        'active': true,
      };

      final wilayah = Wilayah.fromJson(json);
      expect(wilayah.id, 'wil_desa');
      expect(wilayah.level, WilayahLevel.desaKelurahan);
      expect(wilayah.parent?.name, 'KECAMATAN DOLO');
      expect(wilayah.parent?.parent?.name, 'KABUPATEN SIGI');
      expect(wilayah.parent?.parent?.parent?.name, 'SULAWESI TENGAH');
    });
  });

  group('ImmunizationStatus Models', () {
    test(
      'ChildOverallStatus and DoseStatus convert to and from wire values',
      () {
        expect(
          ChildOverallStatus.fromString('up_to_date'),
          ChildOverallStatus.upToDate,
        );
        expect(
          ChildOverallStatus.fromString('overdue'),
          ChildOverallStatus.overdue,
        );
        expect(
          ChildOverallStatus.fromString('complete_for_age'),
          ChildOverallStatus.completeForAge,
        );

        expect(DoseStatus.fromString('administered'), DoseStatus.administered);
        expect(DoseStatus.fromString('not_yet_due'), DoseStatus.notYetDue);
        expect(DoseStatus.fromString('overdue'), DoseStatus.overdue);
        expect(
          DoseStatus.fromString('administered_off_schedule'),
          DoseStatus.administeredOffSchedule,
        );
      },
    );

    test('ImmunizationStatus parses comprehensive response', () {
      final json = {
        'childId': 'ch_01',
        'childOverallStatus': 'up_to_date',
        'seriesCompletion': {
          'isComplete': false,
          'totalSeries': 5,
          'completedSeries': 2,
        },
        'vaccines': [
          {
            'vaccineId': 'vac_polio',
            'vaccineName': 'Polio (bOPV)',
            'totalDoses': 4,
            'administeredDoses': 1,
            'isComplete': false,
            'doses': [
              {
                'vaccineId': 'vac_polio',
                'vaccineName': 'Polio (bOPV)',
                'doseNumber': 1,
                'status': 'administered',
                'recommendedAgeMonths': 1,
                'dueDate': '2026-01-15T00:00:00.000Z',
                'administeredDate': '2026-01-16T00:00:00.000Z',
              },
            ],
          },
        ],
        'overdueDoses': [],
        'nextDueDoses': [
          {
            'vaccineId': 'vac_polio',
            'vaccineName': 'Polio (bOPV)',
            'doseNumber': 2,
            'status': 'not_yet_due',
            'recommendedAgeMonths': 2,
            'dueDate': '2026-02-15T00:00:00.000Z',
          },
        ],
      };

      final status = ImmunizationStatus.fromJson(json);
      expect(status.childId, 'ch_01');
      expect(status.childOverallStatus, ChildOverallStatus.upToDate);
      expect(status.seriesCompletion?.completedSeries, 2);
      expect(status.vaccines.length, 1);
      expect(status.vaccines.first.doses.first.status, DoseStatus.administered);
      expect(status.nextDueDoses.length, 1);
      expect(status.nextDueDoses.first.doseNumber, 2);
    });
  });
}
