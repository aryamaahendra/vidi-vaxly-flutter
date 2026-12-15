import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/shared/l10n/enum_localizer.dart';
import 'package:my_app/l10n/app_localizations_en.dart';
import 'package:my_app/l10n/app_localizations_id.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/shared/models/eligible_child.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/models/overdue.dart';
import 'package:my_app/shared/models/posyandu_schedule_query_status.dart';
import 'package:my_app/shared/models/posyandu_schedule_status.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/models/visit.dart';
import 'package:my_app/shared/models/wilayah.dart';

void main() {
  final l10nEn = AppLocalizationsEn();
  final l10nId = AppLocalizationsId();

  group('Enum localizer', () {
    test('localizes UserRole, UserStatus, and FacilityType in en and id', () {
      expect(UserRole.admin.localizedLabel(l10nEn), 'ADMIN');
      expect(UserRole.admin.localizedLabel(l10nId), 'ADMIN');
      expect(UserRole.staff.localizedLabel(l10nEn), 'STAFF');
      expect(UserRole.staff.localizedLabel(l10nId), 'STAF');
      expect(UserRole.guardian.localizedLabel(l10nEn), 'Guardian');
      expect(UserRole.guardian.localizedLabel(l10nId), 'Wali');

      expect(UserStatus.active.localizedLabel(l10nEn), 'Active');
      expect(UserStatus.active.localizedLabel(l10nId), 'Aktif');
      expect(UserStatus.inactive.localizedLabel(l10nEn), 'Inactive');
      expect(UserStatus.inactive.localizedLabel(l10nId), 'Nonaktif');
      expect(UserStatus.suspended.localizedLabel(l10nEn), 'Suspended');
      expect(UserStatus.suspended.localizedLabel(l10nId), 'Ditangguhkan');

      expect(FacilityType.posyandu.localizedLabel(l10nEn), 'Posyandu');
      expect(FacilityType.posyandu.localizedLabel(l10nId), 'Posyandu');
      expect(FacilityType.puskesmas.localizedLabel(l10nEn), 'Puskesmas');
      expect(FacilityType.puskesmas.localizedLabel(l10nId), 'Puskesmas');
    });

    test('localizes VisitStatus and Immunization statuses in en and id', () {
      expect(VisitStatus.committed.localizedLabel(l10nEn), 'COMMITTED');
      expect(VisitStatus.committed.localizedLabel(l10nId), 'TERCATAT');
      expect(VisitStatus.uncommitted.localizedLabel(l10nEn), 'UNCOMMITTED');
      expect(VisitStatus.uncommitted.localizedLabel(l10nId), 'BELUM FINAL');

      expect(ChildOverallStatus.upToDate.localizedLabel(l10nEn), 'Up to Date');
      expect(
        ChildOverallStatus.upToDate.localizedLabel(l10nId),
        'Sesuai Jadwal',
      );
      expect(
        ChildOverallStatus.completeForAge.localizedLabel(l10nEn),
        'Complete for Age',
      );
      expect(
        ChildOverallStatus.completeForAge.localizedLabel(l10nId),
        'Lengkap Sesuai Usia',
      );
      expect(ChildOverallStatus.overdue.localizedLabel(l10nEn), 'Overdue');
      expect(ChildOverallStatus.overdue.localizedLabel(l10nId), 'Terlambat');

      expect(DoseStatus.administered.localizedLabel(l10nEn), 'Administered');
      expect(DoseStatus.administered.localizedLabel(l10nId), 'Sudah Diberikan');
      expect(DoseStatus.notYetDue.localizedLabel(l10nEn), 'Not Yet Due');
      expect(DoseStatus.notYetDue.localizedLabel(l10nId), 'Belum Jatuh Tempo');
      expect(
        DoseStatus.administeredOffSchedule.localizedLabel(l10nEn),
        'Off Schedule',
      );
      expect(
        DoseStatus.administeredOffSchedule.localizedLabel(l10nId),
        'Di Luar Jadwal',
      );
    });

    test('localizes PosyanduScheduleStatus, QueryStatus, and EligibleChildServiceStatus', () {
      expect(PosyanduScheduleStatus.today.localizedLabel(l10nEn), 'Today');
      expect(PosyanduScheduleStatus.today.localizedLabel(l10nId), 'Hari Ini');
      expect(
        PosyanduScheduleStatus.upcoming.localizedLabel(l10nEn),
        'Upcoming',
      );
      expect(
        PosyanduScheduleStatus.upcoming.localizedLabel(l10nId),
        'Akan Datang',
      );
      expect(
        PosyanduScheduleStatus.completed.localizedLabel(l10nEn),
        'Completed',
      );
      expect(
        PosyanduScheduleStatus.completed.localizedLabel(l10nId),
        'Selesai',
      );

      expect(PosyanduScheduleQueryStatus.all.localizedLabel(l10nEn), 'All');
      expect(PosyanduScheduleQueryStatus.all.localizedLabel(l10nId), 'Semua');

      expect(
        EligibleChildServiceStatus.pending.localizedLabel(l10nEn),
        'Pending',
      );
      expect(
        EligibleChildServiceStatus.pending.localizedLabel(l10nId),
        'Menunggu',
      );
      expect(
        EligibleChildServiceStatus.partial.localizedLabel(l10nEn),
        'Partial',
      );
      expect(
        EligibleChildServiceStatus.partial.localizedLabel(l10nId),
        'Sebagian',
      );
      expect(
        EligibleChildServiceStatus.served.localizedLabel(l10nEn),
        'Served',
      );
      expect(
        EligibleChildServiceStatus.served.localizedLabel(l10nId),
        'Terlayani',
      );
    });

    test('localizes Guardian relationship, ChildSex, WilayahLevel, OverdueRange, and Walk-in', () {
      expect(ChildRelationshipType.mother.localizedLabel(l10nEn), 'Mother');
      expect(ChildRelationshipType.mother.localizedLabel(l10nId), 'Ibu');
      expect(ChildRelationshipType.father.localizedLabel(l10nEn), 'Father');
      expect(ChildRelationshipType.father.localizedLabel(l10nId), 'Ayah');
      expect(ChildRelationshipType.guardian.localizedLabel(l10nEn), 'Guardian');
      expect(ChildRelationshipType.guardian.localizedLabel(l10nId), 'Wali');
      expect(
        ChildRelationshipType.grandmother.localizedLabel(l10nEn),
        'Grandmother',
      );
      expect(ChildRelationshipType.grandmother.localizedLabel(l10nId), 'Nenek');
      expect(
        ChildRelationshipType.grandfather.localizedLabel(l10nEn),
        'Grandfather',
      );
      expect(ChildRelationshipType.grandfather.localizedLabel(l10nId), 'Kakek');

      expect(localizeGuardianRelationship('MOTHER', l10nId), 'Ibu');
      expect(localizeGuardianRelationship('CustomNote', l10nId), 'CustomNote');

      expect(ChildSex.male.localizedLabel(l10nEn), 'Male');
      expect(ChildSex.male.localizedLabel(l10nId), 'Laki-laki');
      expect(ChildSex.female.localizedLabel(l10nEn), 'Female');
      expect(ChildSex.female.localizedLabel(l10nId), 'Perempuan');
      expect(ChildSex.male.localizedShortLabel(l10nEn), 'M');
      expect(ChildSex.male.localizedShortLabel(l10nId), 'L');
      expect(ChildSex.female.localizedShortLabel(l10nEn), 'F');
      expect(ChildSex.female.localizedShortLabel(l10nId), 'P');

      expect(WilayahLevel.provinsi.localizedLabel(l10nEn), 'Province');
      expect(WilayahLevel.provinsi.localizedLabel(l10nId), 'Provinsi');
      expect(
        WilayahLevel.kabupatenKota.localizedLabel(l10nEn),
        'Regency / City',
      );
      expect(
        WilayahLevel.kabupatenKota.localizedLabel(l10nId),
        'Kabupaten / Kota',
      );
      expect(WilayahLevel.kecamatan.localizedLabel(l10nEn), 'District');
      expect(WilayahLevel.kecamatan.localizedLabel(l10nId), 'Kecamatan');
      expect(
        WilayahLevel.desaKelurahan.localizedLabel(l10nEn),
        'Village / Ward',
      );
      expect(
        WilayahLevel.desaKelurahan.localizedLabel(l10nId),
        'Desa / Kelurahan',
      );

      expect(OverdueRange.under1Month.localizedLabel(l10nEn), 'Under 1 month');
      expect(
        OverdueRange.under1Month.localizedLabel(l10nId),
        'Kurang dari 1 bulan',
      );
      expect(
        OverdueRange.oneToThreeMonths.localizedLabel(l10nEn),
        '1–3 months',
      );
      expect(OverdueRange.oneToThreeMonths.localizedLabel(l10nId), '1–3 bulan');
      expect(
        OverdueRange.overThreeMonths.localizedLabel(l10nEn),
        'Over 3 months',
      );
      expect(
        OverdueRange.overThreeMonths.localizedLabel(l10nId),
        'Lebih dari 3 bulan',
      );

      expect(localizeWalkInLabel(l10nEn), 'Walk-in');
      expect(localizeWalkInLabel(l10nId), 'Luar Wilayah');
    });
  });
}
