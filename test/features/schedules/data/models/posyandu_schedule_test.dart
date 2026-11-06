import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/schedules/data/models/posyandu_schedule.dart';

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

    test(
      'PosyanduScheduleStatus falls back safely to upcoming on unknown string',
      () {
        expect(
          PosyanduScheduleStatus.fromString('UNKNOWN_FUTURE_STATUS'),
          PosyanduScheduleStatus.upcoming,
        );
        expect(
          PosyanduScheduleStatus.fromString(''),
          PosyanduScheduleStatus.upcoming,
        );
      },
    );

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
      expect(item.formattedTime, '08:00 - 11:00');
      expect(item.assignedStaffNames, 'Unassigned');
    });

    test('ScheduleStaff parses fromJson and serializes toJson', () {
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
      expect(staff.toJson(), json);
    });

    test('ScheduleVaccineSummary parses fromJson and serializes toJson', () {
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
      expect(summary.toJson(), json);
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
  });
}
