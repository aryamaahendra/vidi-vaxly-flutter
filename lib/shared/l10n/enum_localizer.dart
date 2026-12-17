import '../../l10n/app_localizations.dart';
import '../models/child_guardian.dart';
import '../models/eligible_child.dart';
import '../models/immunization_status.dart';
import '../models/overdue.dart';
import '../models/posyandu_schedule_query_status.dart';
import '../models/posyandu_schedule_status.dart';
import '../models/user.dart';
import '../models/visit.dart';
import '../models/wilayah.dart';

extension UserRoleL10n on UserRole {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    UserRole.admin => l10n.roleAdmin,
    UserRole.staff => l10n.roleStaff,
    UserRole.guardian => l10n.roleGuardian,
  };
}

extension UserStatusL10n on UserStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    UserStatus.active => l10n.userStatusActive,
    UserStatus.inactive => l10n.userStatusInactive,
    UserStatus.suspended => l10n.userStatusSuspended,
  };
}

extension FacilityTypeL10n on FacilityType {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    FacilityType.posyandu => l10n.facilityTypePosyandu,
    FacilityType.puskesmas => l10n.facilityTypePuskesmas,
  };
}

extension VisitStatusL10n on VisitStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    VisitStatus.committed => l10n.visitStatusCommitted,
    VisitStatus.uncommitted => l10n.visitStatusUncommitted,
  };
}

extension ChildOverallStatusL10n on ChildOverallStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    ChildOverallStatus.upToDate => l10n.immunizationStatusUpToDate,
    ChildOverallStatus.completeForAge => l10n.immunizationStatusCompleteForAge,
    ChildOverallStatus.overdue => l10n.immunizationStatusOverdue,
  };

  String localizedShortLabel(AppLocalizations l10n) => switch (this) {
    ChildOverallStatus.upToDate => l10n.immunizationStatusUpToDate,
    ChildOverallStatus.completeForAge => l10n.immunizationStatusCompleteShort,
    ChildOverallStatus.overdue => l10n.immunizationStatusOverdue,
  };
}

extension DoseStatusL10n on DoseStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    DoseStatus.administered => l10n.immunizationStatusAdministered,
    DoseStatus.notYetDue => l10n.immunizationStatusNotYetDue,
    DoseStatus.overdue => l10n.immunizationStatusOverdue,
    DoseStatus.administeredOffSchedule => l10n.immunizationStatusOffSchedule,
  };
}

extension PosyanduScheduleStatusL10n on PosyanduScheduleStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    PosyanduScheduleStatus.upcoming => l10n.scheduleStatusUpcoming,
    PosyanduScheduleStatus.today => l10n.scheduleStatusToday,
    PosyanduScheduleStatus.completed => l10n.scheduleStatusCompleted,
  };
}

extension PosyanduScheduleQueryStatusL10n on PosyanduScheduleQueryStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    PosyanduScheduleQueryStatus.all => l10n.scheduleStatusAll,
    PosyanduScheduleQueryStatus.today => l10n.scheduleStatusToday,
    PosyanduScheduleQueryStatus.upcoming => l10n.scheduleStatusUpcoming,
    PosyanduScheduleQueryStatus.completed => l10n.scheduleStatusCompleted,
  };
}

extension EligibleChildServiceStatusL10n on EligibleChildServiceStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    EligibleChildServiceStatus.pending => l10n.eligibleChildStatusPending,
    EligibleChildServiceStatus.partial => l10n.eligibleChildStatusPartial,
    EligibleChildServiceStatus.served => l10n.eligibleChildStatusServed,
  };
}

extension ChildRelationshipTypeL10n on ChildRelationshipType {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    ChildRelationshipType.mother => l10n.relationshipMother,
    ChildRelationshipType.father => l10n.relationshipFather,
    ChildRelationshipType.guardian => l10n.relationshipGuardian,
    ChildRelationshipType.grandmother => l10n.relationshipGrandmother,
    ChildRelationshipType.grandfather => l10n.relationshipGrandfather,
  };
}

extension ChildSexL10n on ChildSex {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    ChildSex.male => l10n.sexMale,
    ChildSex.female => l10n.sexFemale,
  };

  String localizedShortLabel(AppLocalizations l10n) => switch (this) {
    ChildSex.male => l10n.sexMaleShort,
    ChildSex.female => l10n.sexFemaleShort,
  };
}

extension WilayahLevelL10n on WilayahLevel {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    WilayahLevel.provinsi => l10n.wilayahLevelProvinsi,
    WilayahLevel.kabupatenKota => l10n.wilayahLevelKabupatenKota,
    WilayahLevel.kecamatan => l10n.wilayahLevelKecamatan,
    WilayahLevel.desaKelurahan => l10n.wilayahLevelDesaKelurahan,
  };
}

extension OverdueRangeL10n on OverdueRange {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    OverdueRange.under1Month => l10n.overdueRangeUnder1Month,
    OverdueRange.oneToThreeMonths => l10n.overdueRange1To3Months,
    OverdueRange.overThreeMonths => l10n.overdueRangeOver3Months,
  };
}

/// Localizes a coded guardian relationship string when it matches [ChildRelationshipType],
/// returning [raw] unchanged otherwise.
String localizeGuardianRelationship(String raw, AppLocalizations l10n) {
  try {
    return ChildRelationshipType.fromString(raw).localizedLabel(l10n);
  } on FormatException {
    return raw;
  }
}

/// Localized label for Walk-in / LUAR outreach visits.
String localizeWalkInLabel(AppLocalizations l10n) => l10n.walkInLabel;

/// Localizes a raw gender string (`MALE`/`M`/`FEMALE`/`F`), returning `'-'` when
/// empty or [raw] unchanged if unrecognized.
String localizeGender(String? raw, AppLocalizations l10n) {
  if (raw == null || raw.trim().isEmpty) return '-';
  return switch (raw.trim().toUpperCase()) {
    'MALE' || 'M' => ChildSex.male.localizedLabel(l10n),
    'FEMALE' || 'F' => ChildSex.female.localizedLabel(l10n),
    _ => raw,
  };
}
