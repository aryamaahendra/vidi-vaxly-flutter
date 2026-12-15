// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Vidi-Vaxly Clinical';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navScanner => 'Scanner';

  @override
  String get navChildren => 'Children';

  @override
  String get navOverdue => 'Overdue';

  @override
  String get navProfile => 'Profile';

  @override
  String get shellVisitAlreadyCommitted => 'Visit Already Committed';

  @override
  String shellSyncConflictsBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sync conflicts require review',
      one: '1 sync conflict requires review',
    );
    return '$_temp0';
  }

  @override
  String get shellSyncConflictsReview => 'Review';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonSignOut => 'Sign Out';

  @override
  String get commonLanguage => 'Language';

  @override
  String get splashConnectionFailed => 'Connection Failed';

  @override
  String get splashVerifyingSession => 'Verifying clinical session...';

  @override
  String get outboxUnsyncedTitle => 'Unsynced Records';

  @override
  String outboxSplashDiscardPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You have $count unsynced records in the Sync Outbox. Signing out now will permanently discard them.',
      one: 'You have 1 unsynced record in the Sync Outbox. Signing out now will permanently discard it.',
    );
    return '$_temp0';
  }

  @override
  String outboxDiscardAndSignOut(int count) {
    return 'Discard $count & Sign Out';
  }

  @override
  String outboxProfileDiscardPrompt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You have $count unsynced records in the Sync Outbox. Sync before signing out, or discard them to sign out now.',
      one: 'You have 1 unsynced record in the Sync Outbox. Sync before signing out, or discard it to sign out now.',
    );
    return '$_temp0';
  }

  @override
  String get outboxSyncFirst => 'Sync First';

  @override
  String get loginWelcomeTitle => 'Welcome back,\nClinician.';

  @override
  String get loginMetaNetworkLabel => 'NETWORK';

  @override
  String get loginMetaAccessLabel => 'ACCESS';

  @override
  String get loginMetaAccessValue => 'STAFF ONLY';

  @override
  String get loginEditorialSubtitle =>
      'Access assigned Posyandu caseloads, digital KMS growth records, and immunization schedules.';

  @override
  String get loginFeatureCaseloadsTitle => 'Catchment Caseloads';

  @override
  String get loginFeatureCaseloadsSubtitle =>
      'Track due & overdue child immunizations.';

  @override
  String get loginFeatureKmsTitle => 'Digital KMS Charts';

  @override
  String get loginFeatureKmsSubtitle =>
      'Record visits, weights, and growth milestones.';

  @override
  String get loginFeatureQrTitle => 'Instant QR Triage';

  @override
  String get loginFeatureQrSubtitle =>
      'Scan child cards directly at the clinic desk.';

  @override
  String get loginFormTitle => 'Account Sign In';

  @override
  String get loginFormSubtitle =>
      'Use your district-issued staff email and password.';

  @override
  String get loginEmailLabel => 'Email Address';

  @override
  String get loginPasswordLabel => 'Password';

  @override
  String get loginSignInButton => 'Sign In';

  @override
  String get loginDemoModeTitle => 'Demo Mode Active';

  @override
  String get loginDemoModeMessage =>
      'Mock authentication is enabled.\nDefault: kader.melati@vidi-vaxly.local';

  @override
  String get loginAuthorizedOnly =>
      'Authorized district & Posyandu personnel only.';

  @override
  String get loginCrossUserTitle => 'Unsynced Records From Another Account';

  @override
  String loginCrossUserMessage(int count, String email) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Another Staff account has $count unsynced records in the Sync Outbox. Sign in as the original user to sync them, or discard them to continue as $email.',
      one:
          'Another Staff account has 1 unsynced record in the Sync Outbox. Sign in as the original user to sync them, or discard it to continue as $email.',
    );
    return '$_temp0';
  }

  @override
  String loginCrossUserDiscardContinue(int count) {
    return 'Discard $count & Continue';
  }

  @override
  String get validatorEmailRequired => 'Please enter your email';

  @override
  String get validatorEmailInvalid => 'Please enter a valid email address';

  @override
  String get validatorPasswordRequired => 'Please enter your password';

  @override
  String validatorPasswordMinLength(int minLength) {
    return 'Password must be at least $minLength characters';
  }

  @override
  String get validatorRequired => 'This field is required';

  @override
  String validatorFieldRequired(String fieldName) {
    return '$fieldName is required';
  }

  @override
  String get validatorNikInvalid => 'NIK must be 16 digits';

  @override
  String get validatorPositiveNumber => 'Enter a valid positive number';

  @override
  String get profileFacilitiesCountLabel => 'Facilities';

  @override
  String get profileRoleLabel => 'Role';

  @override
  String get profileThemeLabel => 'Theme';

  @override
  String get profileSwitchToLightTheme =>
      'Switch to Sage Botanical light theme';

  @override
  String get profileSwitchToDarkTheme => 'Switch to Obsidian Violet dark theme';

  @override
  String get profileAssignedFacilitiesTitle => 'Assigned Facilities';

  @override
  String profileFacilityUnitCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count units',
      one: '1 unit',
    );
    return '$_temp0';
  }

  @override
  String get profileNoFacilitiesTitle => 'No Assigned Facilities';

  @override
  String get profileNoFacilitiesMessage =>
      'No facilities assigned yet. Please contact an administrator to assign a Posyandu or Puskesmas.';

  @override
  String get facilityStatusActive => 'Active';

  @override
  String get facilityStatusInactive => 'Inactive';

  @override
  String get errorAmbiguousWriteTimeout =>
      'The server took too long to respond. Retry now or save to the Sync Outbox to avoid creating a duplicate.';

  @override
  String get errorValidation =>
      'Please check the entered information and try again.';

  @override
  String get errorNotFound => 'The requested record could not be found.';

  @override
  String get errorConflict => 'This record conflicts with existing data.';

  @override
  String get errorUnauthorized =>
      'Your session has expired or your credentials are invalid. Please sign in again.';

  @override
  String get errorForbidden =>
      'You do not have permission to perform this action.';

  @override
  String get errorInternal =>
      'A server error occurred. Please try again later.';

  @override
  String get errorNetwork =>
      'No internet connection. Please check your network and try again.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get dateMonthJanShort => 'Jan';

  @override
  String get dateMonthFebShort => 'Feb';

  @override
  String get dateMonthMarShort => 'Mar';

  @override
  String get dateMonthAprShort => 'Apr';

  @override
  String get dateMonthMayShort => 'May';

  @override
  String get dateMonthJunShort => 'Jun';

  @override
  String get dateMonthJulShort => 'Jul';

  @override
  String get dateMonthAugShort => 'Aug';

  @override
  String get dateMonthSepShort => 'Sep';

  @override
  String get dateMonthOctShort => 'Oct';

  @override
  String get dateMonthNovShort => 'Nov';

  @override
  String get dateMonthDecShort => 'Dec';

  @override
  String ageMonthsShort(int months) {
    return '$months mo';
  }

  @override
  String ageYearsShort(int years) {
    return '$years yr';
  }

  @override
  String ageYearsMonthsShort(int years, int months) {
    return '$years yr $months mo';
  }

  @override
  String ageMonthsFull(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String ageYearsFull(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String ageYearsMonthsFull(String yearsLabel, String monthsLabel) {
    return '$yearsLabel $monthsLabel';
  }

  @override
  String overdueDaysDuration(int days) {
    return '${days}d overdue';
  }

  @override
  String overdueDaysShort(int days) {
    return '${days}d';
  }

  @override
  String get roleAdmin => 'ADMIN';

  @override
  String get roleStaff => 'STAFF';

  @override
  String get roleGuardian => 'Guardian';

  @override
  String get userStatusActive => 'Active';

  @override
  String get userStatusInactive => 'Inactive';

  @override
  String get userStatusSuspended => 'Suspended';

  @override
  String get facilityTypePosyandu => 'Posyandu';

  @override
  String get facilityTypePuskesmas => 'Puskesmas';

  @override
  String get visitStatusCommitted => 'COMMITTED';

  @override
  String get visitStatusUncommitted => 'UNCOMMITTED';

  @override
  String get visitStatusDraft => 'DRAFT';

  @override
  String get immunizationStatusUpToDate => 'Up to Date';

  @override
  String get immunizationStatusCompleteForAge => 'Complete for Age';

  @override
  String get immunizationStatusCompleteShort => 'Complete';

  @override
  String get immunizationStatusOverdue => 'Overdue';

  @override
  String get immunizationStatusDueSoon => 'Due Soon';

  @override
  String get immunizationStatusDueOnDate => 'Due On Date';

  @override
  String get immunizationStatusNotYetDue => 'Not Yet Due';

  @override
  String get immunizationStatusAdministered => 'Administered';

  @override
  String get immunizationStatusOffSchedule => 'Off Schedule';

  @override
  String get scheduleStatusAll => 'All';

  @override
  String get scheduleStatusToday => 'Today';

  @override
  String get scheduleStatusUpcoming => 'Upcoming';

  @override
  String get scheduleStatusCompleted => 'Completed';

  @override
  String get eligibleChildStatusPending => 'Pending';

  @override
  String get eligibleChildStatusPartial => 'Partial';

  @override
  String get eligibleChildStatusServed => 'Served';

  @override
  String get relationshipMother => 'Mother';

  @override
  String get relationshipFather => 'Father';

  @override
  String get relationshipGuardian => 'Guardian';

  @override
  String get relationshipGrandmother => 'Grandmother';

  @override
  String get relationshipGrandfather => 'Grandfather';

  @override
  String get sexMale => 'Male';

  @override
  String get sexFemale => 'Female';

  @override
  String get sexMaleShort => 'M';

  @override
  String get sexFemaleShort => 'F';

  @override
  String get wilayahLevelProvinsi => 'Province';

  @override
  String get wilayahLevelKabupatenKota => 'Regency / City';

  @override
  String get wilayahLevelKecamatan => 'District';

  @override
  String get wilayahLevelDesaKelurahan => 'Village / Ward';

  @override
  String get overdueRangeUnder1Month => 'Under 1 month';

  @override
  String get overdueRange1To3Months => '1–3 months';

  @override
  String get overdueRangeOver3Months => 'Over 3 months';

  @override
  String get walkInLabel => 'Walk-in';

  @override
  String statusBadgeSemantics(String label) {
    return 'Status: $label';
  }

  @override
  String get childCardProvisionalSync => 'Provisional · Pending Sync';

  @override
  String get childCardAgeAndSex => 'Age & Sex';

  @override
  String get childCardDoses => 'Doses';

  @override
  String get childCardWeight => 'Weight';

  @override
  String get childCardNoGuardian => 'No guardian';

  @override
  String get childCardNoVisits => 'No visits';

  @override
  String get overdueCardDosesLabel => 'Overdue doses: ';

  @override
  String get overdueCardRecordVisit => 'Record Visit';

  @override
  String get overdueCardChildDetail => 'Child Detail';

  @override
  String overdueCardCopiedPhone(String phone) {
    return 'Copied $phone';
  }

  @override
  String overdueCardCopyPhoneSemantics(String phone) {
    return 'Copy $phone';
  }

  @override
  String get wilayahSelectProvince => 'Select province';

  @override
  String get wilayahSelectKabupatenKota => 'Select regency or city';

  @override
  String get wilayahSelectKecamatan => 'Select district';

  @override
  String get wilayahVillageRequiredLabel => 'Village / Ward (Required)';

  @override
  String get wilayahSelectDesaKelurahan => 'Select a village or ward';

  @override
  String paginationTotalItems(int count) {
    return '$count total';
  }

  @override
  String get paginationPreviousPage => 'Previous page';

  @override
  String get paginationNextPage => 'Next page';

  @override
  String paginationPerPage(int size) {
    return '$size / page';
  }

  @override
  String get timeoutDialogTitle => 'Connection Timed Out';

  @override
  String get timeoutDialogSaveToOutbox => 'Save to Sync Outbox';

  @override
  String get datePickerClearDate => 'Clear date';
}
