import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/shared/models/posyandu_schedule.dart';

void main() {
  group('Posyandu Schedule Models', () {
    test('PosyanduScheduleStatus enum parsing and properties', () {
      expect(
        PosyanduScheduleStatus.fromString('TODAY'),
        PosyanduScheduleStatus.today,
      );
      expect(
        PosyanduScheduleStatus.fromString('UPCOMING'),
        PosyanduScheduleStatus.upcoming,
      );
      expect(
        PosyanduScheduleStatus.fromString('COMPLETED'),
        PosyanduScheduleStatus.completed,
      );
      expect(
        PosyanduScheduleStatus.fromString('today'),
        PosyanduScheduleStatus.today,
      );

      expect(PosyanduScheduleStatus.today.toWire(), 'TODAY');
      expect(PosyanduScheduleStatus.upcoming.toWire(), 'UPCOMING');
      expect(PosyanduScheduleStatus.completed.toWire(), 'COMPLETED');

      expect(PosyanduScheduleStatus.today.label, 'Today');
      expect(PosyanduScheduleStatus.upcoming.label, 'Upcoming');
      expect(PosyanduScheduleStatus.completed.label, 'Completed');
    });

    test('PosyanduScheduleStatus maps unknown strings to unknown instead of upcoming', () {
      expect(
        PosyanduScheduleStatus.fromString('UNKNOWN_FUTURE_STATUS'),
        PosyanduScheduleStatus.unknown,
      );
      expect(
        PosyanduScheduleStatus.fromString(''),
        PosyanduScheduleStatus.unknown,
      );
    });

    test('PosyanduScheduleListItem formatting helpers avoid timezone shifts and handle empty staff', () {
      final item = PosyanduScheduleListItem(
        id: 'sch_test',
        facilityId: 'fac_1',
        facilityName: 'Posyandu Mawar',
        scheduledDate: DateTime.utc(2026, 6, 15, 23, 30),
        startTime: '08:00',
        endTime: '11:00',
        status: PosyanduScheduleStatus.today,
      );
      expect(item.formattedDate, '15 Jun 2026');
      expect(item.formattedTime, '08:00 – 11:00');
      expect(item.assignedStaffNames, 'Unassigned');
    });

    test('ScheduleStaff parses fromJson defensively', () {
      final json = {
        'id': 'usr_1',
        'name': 'Bidan Siti',
        'email': 'siti@posyandu.id',
        'role': 'STAFF',
      };
      final staff = ScheduleStaff.fromJson(json);
      expect(staff.id, 'usr_1');
      expect(staff.name, 'Bidan Siti');
      expect(staff.email, 'siti@posyandu.id');
      expect(staff.role, 'STAFF');
    });

    test('ScheduleVaccineSummary parses fromJson defensively', () {
      final json = {
        'vaccineId': 'vac_bcg',
        'vaccineName': 'BCG',
        'totalSuggestedDoses': 10,
        'pendingDoses': 6,
        'administeredDoses': 4,
      };
      final summary = ScheduleVaccineSummary.fromJson(json);
      expect(summary.vaccineId, 'vac_bcg');
      expect(summary.vaccineName, 'BCG');
      expect(summary.totalSuggestedDoses, 10);
      expect(summary.pendingDoses, 6);
      expect(summary.administeredDoses, 4);
    });

    test('PosyanduScheduleListItem parses required and optional fields defensively', () {
      final json = {
        'id': 'sch_1',
        'facilityId': 'fac_1',
        'facilityName': 'Posyandu Melati',
        'scheduledDate': '2026-11-06T00:00:00.000Z',
        'startTime': '08:00',
        'endTime': '11:00',
        'status': 'TODAY',
        'notes': 'Bring cold boxes',
        'active': true,
        'wilayahId': 'wil_1',
        'wilayahName': 'Desa Kabobona',
        'staff': [
          {
            'id': 'usr_1',
            'name': 'Bidan Siti',
            'email': 'siti@posyandu.id',
            'role': 'STAFF',
          },
        ],
        'eligibleChildrenCount': 12,
        'servedChildrenCount': 5,
        'totalSuggestedDoses': 18,
        'vaccineSummary': [
          {
            'vaccineId': 'vac_1',
            'vaccineName': 'Polio 1',
            'totalSuggestedDoses': 5,
            'pendingDoses': 2,
            'administeredDoses': 3,
          },
        ],
      };

      final item = PosyanduScheduleListItem.fromJson(json);
      expect(item.id, 'sch_1');
      expect(item.facilityId, 'fac_1');
      expect(item.facilityName, 'Posyandu Melati');
      expect(item.scheduledDate, DateTime.utc(2026, 11, 6));
      expect(item.startTime, '08:00');
      expect(item.endTime, '11:00');
      expect(item.status, PosyanduScheduleStatus.today);
      expect(item.notes, 'Bring cold boxes');
      expect(item.active, true);
      expect(item.wilayahName, 'Desa Kabobona');
      expect(item.staff.length, 1);
      expect(item.staff.first.name, 'Bidan Siti');
      expect(item.eligibleChildrenCount, 12);
      expect(item.servedChildrenCount, 5);
      expect(item.totalSuggestedDoses, 18);
      expect(item.vaccineSummary.length, 1);
    });

    test(
      'PosyanduScheduleListItem defaults missing optional fields cleanly',
      () {
        final json = {
          'id': 'sch_2',
          'facilityId': 'fac_2',
          'facilityName': 'Posyandu Mawar',
          'scheduledDate': '2026-11-10T00:00:00.000Z',
          'startTime': '09:00',
          'status': 'UPCOMING',
        };

        final item = PosyanduScheduleListItem.fromJson(json);
        expect(item.id, 'sch_2');
        expect(item.endTime, isNull);
        expect(item.notes, isNull);
        expect(item.active, true);
        expect(item.staff, isEmpty);
      },
    );

    test(
      'PosyanduScheduleListItem parses nested facility and wilayah fallbacks',
      () {
        final json = {
          'id': 'sch_nested',
          'facilityId': 'fac_nested',
          'facility': {'id': 'fac_nested', 'name': 'Posyandu Dahlia'},
          'wilayah': {'id': 'wil_nested', 'name': 'Desa Harapan'},
          'scheduledDate': '2026-11-10T00:00:00.000Z',
          'startTime': '09:00',
          'status': 'UPCOMING',
        };

        final item = PosyanduScheduleListItem.fromJson(json);
        expect(item.facilityName, 'Posyandu Dahlia');
        expect(item.wilayahId, 'wil_nested');
        expect(item.wilayahName, 'Desa Harapan');
        expect(item.eligibleChildrenCount, 0);
        expect(item.servedChildrenCount, 0);
        expect(item.totalSuggestedDoses, 0);
        expect(item.vaccineSummary, isEmpty);
      },
    );

    test('PaginatedPosyanduSchedules parses metadata and list items', () {
      final json = {
        'items': [
          {
            'id': 'sch_1',
            'facilityId': 'fac_1',
            'facilityName': 'Posyandu Melati',
            'scheduledDate': '2026-11-06T00:00:00.000Z',
            'startTime': '08:00',
            'status': 'TODAY',
          },
        ],
        'total': 1,
        'page': 1,
        'pageSize': 15,
        'totalPages': 1,
      };

      final result = PaginatedPosyanduSchedules.fromJson(json);
      expect(result.items.length, 1);
      expect(result.total, 1);
      expect(result.page, 1);
      expect(result.pageSize, 15);
      expect(result.totalPages, 1);
      expect(result.hasNextPage, isFalse);
      expect(result.hasPreviousPage, isFalse);
    });

    test('ScheduleStaffConflict parses fromJson defensively', () {
      final json = {
        'staffId': 'staff_1',
        'staffName': 'Dr. Siti Nurhaliza',
        'conflictingScheduleId': 'sch_conflict_1',
        'conflictingFacilityName': 'Posyandu Mawar',
        'conflictingStartTime': '08:30',
        'conflictingEndTime': '11:00',
      };

      final conflict = ScheduleStaffConflict.fromJson(json);
      expect(conflict.staffId, 'staff_1');
      expect(conflict.staffName, 'Dr. Siti Nurhaliza');
      expect(conflict.conflictingScheduleId, 'sch_conflict_1');
      expect(conflict.conflictingFacilityName, 'Posyandu Mawar');
      expect(conflict.conflictingStartTime, '08:30');
      expect(conflict.conflictingEndTime, '11:00');
    });

    test('SuggestedDose parses urgency, administered flag, and dates', () {
      final json = {
        'vaccineId': 'vac_polio',
        'vaccineName': 'Polio 1',
        'urgency': 'overdue',
        'administeredOnScheduleDate': false,
        'dueDate': '2026-10-01T00:00:00.000Z',
      };

      final dose = SuggestedDose.fromJson(json);
      expect(dose.vaccineId, 'vac_polio');
      expect(dose.vaccineName, 'Polio 1');
      expect(dose.urgency, 'overdue');
      expect(dose.isOverdue, isTrue);
      expect(dose.administeredOnScheduleDate, isFalse);
      expect(dose.dueDate, isNotNull);
      expect(dose.dueDate!.isUtc, isTrue);
      expect(dose.formattedDueDate, '1 Oct 2026');
      expect(dose.formattedAdministeredDate, isNull);

      final administeredDose = SuggestedDose.fromJson({
        'vaccineId': 'vac_bcg',
        'vaccineName': 'BCG',
        'administeredOnScheduleDate': true,
        'administeredDate': '2026-11-05T08:30:00.000Z',
      });
      expect(administeredDose.administeredDate!.isUtc, isTrue);
      expect(administeredDose.formattedAdministeredDate, '5 Nov 2026');
    });

    test('EligibleChild parses nested child.id fallback, guardian relationship, and doses', () {
      final json = {
        'id': 'eligible_entry_1',
        'child': {
          'id': 'child_real_123',
          'name': 'Budi Santoso',
          'dateOfBirth': '2024-05-15T00:00:00.000Z',
          'sex': 'MALE',
          'medicalRecordId': 'MR-2024-001',
        },
        'serviceStatus': 'PENDING',
        'guardianName': 'Dewi Santoso',
        'guardianPhone': '08123456789',
        'relationshipType': 'Mother',
        'suggestedDoses': [
          {
            'vaccineId': 'vac_bcg',
            'vaccineName': 'BCG',
            'urgency': 'due_on_date',
            'administeredOnScheduleDate': false,
          },
        ],
      };

      final eligible = EligibleChild.fromJson(json);
      expect(eligible.canonicalChildId, 'child_real_123');
      expect(eligible.name, 'Budi Santoso');
      expect(eligible.medicalRecordId, 'MR-2024-001');
      expect(eligible.gender, 'MALE');
      expect(eligible.formattedDateOfBirth, '15 May 2024');
      expect(eligible.dateOfBirth?.isUtc, isTrue);
      expect(eligible.guardianName, 'Dewi Santoso');
      expect(eligible.guardianPhone, '08123456789');
      expect(eligible.guardianRelationship, 'Mother');
      expect(eligible.suggestedDoses.length, 1);
      expect(eligible.suggestedDoses.first.vaccineName, 'BCG');
    });

    test('EligibleChild gracefully handles malformed dateOfBirth without fabricating newborn age', () {
      final json = {
        'id': 'child_bad_dob',
        'name': 'Baby Unknown',
        'dateOfBirth': 'not-a-valid-date',
      };

      final child = EligibleChild.fromJson(json);
      expect(child.dateOfBirth, isNull);
      expect(child.formattedAge, '-');
      expect(child.formattedDateOfBirth, '-');
    });

    test('PosyanduScheduleQueryStatus maps wire values and labels', () {
      expect(PosyanduScheduleQueryStatus.all.toWire(), 'ALL');
      expect(PosyanduScheduleQueryStatus.today.toWire(), 'TODAY');
      expect(PosyanduScheduleQueryStatus.upcoming.toWire(), 'UPCOMING');
      expect(PosyanduScheduleQueryStatus.completed.toWire(), 'COMPLETED');

      expect(
        PosyanduScheduleQueryStatus.fromString('ALL'),
        PosyanduScheduleQueryStatus.all,
      );
      expect(
        PosyanduScheduleQueryStatus.fromString('today'),
        PosyanduScheduleQueryStatus.today,
      );
      expect(
        PosyanduScheduleQueryStatus.fromString('UPCOMING'),
        PosyanduScheduleQueryStatus.upcoming,
      );
      expect(
        PosyanduScheduleQueryStatus.fromString('completed'),
        PosyanduScheduleQueryStatus.completed,
      );
      expect(
        PosyanduScheduleQueryStatus.fromString('UNKNOWN'),
        PosyanduScheduleQueryStatus.all,
      );

      expect(PosyanduScheduleQueryStatus.all.label, 'All');
      expect(PosyanduScheduleQueryStatus.today.label, 'Today');
    });

    test('EligibleChild falls back to top-level id and relationship label', () {
      final json = {
        'id': 'child_fallback_456',
        'name': 'Siti Rahma',
        'dateOfBirth': '2025-01-10T00:00:00.000Z',
        'sex': 'FEMALE',
        'serviceStatus': 'PARTIAL',
        'relationship': 'Father',
      };

      final eligible = EligibleChild.fromJson(json);
      expect(eligible.canonicalChildId, 'child_fallback_456');
      expect(eligible.name, 'Siti Rahma');
      expect(eligible.medicalRecordId, isNull);
      expect(eligible.serviceStatus, EligibleChildServiceStatus.partial);
      expect(eligible.guardianRelationship, 'Father');
      expect(eligible.suggestedDoses, isEmpty);
    });

    test('PosyanduScheduleDetail parses complete session, staffConflicts, vaccineSummary, and roster', () {
      final json = {
        'id': 'sch_detail_1',
        'facilityId': 'fac_1',
        'facilityName': 'Posyandu Mawar 1',
        'facilityCode': 'POS-001',
        'facilityAddress': 'Jl. Kenanga No. 12',
        'wilayahId': 'wil_1',
        'wilayahName': 'RW 01 Melati',
        'scheduledDate': '2026-11-06T00:00:00.000Z',
        'startTime': '08:00',
        'endTime': '11:30',
        'status': 'TODAY',
        'notes': 'Please bring cold box temperature log.',
        'active': true,
        'staff': [
          {'id': 'staff_1', 'name': 'Nurse Anisa'},
        ],
        'staffConflicts': [
          {
            'staffId': 'staff_1',
            'staffName': 'Nurse Anisa',
            'conflictingScheduleId': 'sch_conflict_9',
            'conflictingFacilityName': 'Posyandu Melati 2',
            'conflictingStartTime': '09:00',
            'conflictingEndTime': '11:00',
          },
        ],
        'vaccineSummary': [
          {
            'vaccineId': 'vac_polio',
            'vaccineName': 'Polio',
            'totalSuggestedDoses': 10,
            'pendingDoses': 7,
            'administeredDoses': 3,
          },
        ],
        'eligibleChildrenCount': 10,
        'servedChildrenCount': 3,
        'totalSuggestedDoses': 15,
        'eligibleChildren': [
          {
            'id': 'elig_1',
            'child': {'id': 'c1', 'name': 'Adit'},
            'serviceStatus': 'SERVED',
          },
        ],
      };

      final detail = PosyanduScheduleDetail.fromJson(json);
      expect(detail.id, 'sch_detail_1');
      expect(detail.facilityName, 'Posyandu Mawar 1');
      expect(detail.facilityCode, 'POS-001');
      expect(detail.facilityAddress, 'Jl. Kenanga No. 12');
      expect(detail.wilayahName, 'RW 01 Melati');
      expect(detail.formattedDate, '6 Nov 2026');
      expect(detail.scheduledDate?.isUtc, isTrue);
      expect(detail.formattedTime, '08:00 – 11:30');
      expect(detail.status, PosyanduScheduleStatus.today);
      expect(detail.notes, 'Please bring cold box temperature log.');
      expect(detail.hasStaffConflicts, isTrue);
      expect(detail.staffConflicts.length, 1);
      expect(detail.vaccineSummary.length, 1);
      expect(detail.eligibleChildren.length, 1);
      expect(detail.eligibleChildrenCount, 10);
      expect(detail.servedChildrenCount, 3);
      expect(detail.totalSuggestedDoses, 15);
    });

    test('PosyanduScheduleDetail derives counts from eligibleChildren when counts are omitted', () {
      final json = {
        'id': 'sch_detail_2',
        'facilityId': 'fac_2',
        'facilityName': 'Posyandu Melati',
        'scheduledDate': '2026-11-06T00:00:00.000Z',
        'startTime': '08:00',
        'status': 'TODAY',
        'eligibleChildren': [
          {
            'id': 'elig_1',
            'name': 'Child 1',
            'serviceStatus': 'SERVED',
            'suggestedDoses': [
              {'vaccineId': 'v1', 'vaccineName': 'BCG'},
              {'vaccineId': 'v2', 'vaccineName': 'Polio 1'},
            ],
          },
          {
            'id': 'elig_2',
            'name': 'Child 2',
            'serviceStatus': 'PENDING',
            'suggestedDoses': [
              {'vaccineId': 'v1', 'vaccineName': 'BCG'},
            ],
          },
        ],
      };

      final detail = PosyanduScheduleDetail.fromJson(json);
      expect(detail.eligibleChildrenCount, 2);
      expect(detail.servedChildrenCount, 1);
      expect(detail.totalSuggestedDoses, 3);
      expect(detail.hasStaffConflicts, isFalse);
    });
  });
}
