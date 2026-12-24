// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'AlDol – Aplikasi Imunisasi Dolo';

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
  String get commonViewAll => 'See All';

  @override
  String get commonClearFilters => 'Clear Filters';

  @override
  String get commonClearSearch => 'Clear search';

  @override
  String get cannotRecordVisitNoFacilities =>
      'Cannot record visit: staff account has 0 assigned facilities.';

  @override
  String get splashConnectionFailed => 'Connection Failed';

  @override
  String get splashVerifyingSession => 'Verifying clinical session…';

  @override
  String get outboxCheckFailed =>
      'Could not verify unsynced records. Try again before signing out.';

  @override
  String get outboxCleanupFailed => 'Could not clear local data. Try again.';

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
      'Mock authentication is enabled.\nDefault: kader.dolo@aldol.local';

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
  String get childCardSeries => 'Series';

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
  String get wilayahLoadingOptions => 'Loading options…';

  @override
  String get wilayahEmptyOptions => 'No options available';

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

  @override
  String homeUserGreeting(String name) {
    return 'Hi, $name';
  }

  @override
  String get homeRefreshDashboardTooltip => 'Refresh Dashboard';

  @override
  String get homeDefaultStaffName => 'Field Staff';

  @override
  String get homeRoleAdmin => 'Admin';

  @override
  String get homeRoleStaff => 'Staff';

  @override
  String get homeRoleGuardian => 'Guardian';

  @override
  String get homeNoFacilityAssigned => 'No facility assigned';

  @override
  String homeFacilitiesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Facilities',
      one: '1 Facility',
    );
    return '$_temp0';
  }

  @override
  String get homeNoFacilitiesMessage =>
      'No assigned facilities. Please contact an administrator to assign a facility to your account.';

  @override
  String get homeKpiTotalChildren => 'Total Children';

  @override
  String get homeKpiOverdueChildren => 'Overdue Children';

  @override
  String get homeKpiAssignedFacilities => 'Assigned Facilities';

  @override
  String get homeQuickActionScan => 'Scan KMS Card';

  @override
  String get homeQuickActionScanSubtitle => 'QR / manual lookup';

  @override
  String get homeQuickActionRegisterChild => 'Register Child';

  @override
  String get homeQuickActionRegisterChildSubtitle => 'Add new record';

  @override
  String get homeQuickActionSchedulesSubtitle => 'Upcoming sessions';

  @override
  String get homeQuickActionOverdue => 'Overdue Follow-up';

  @override
  String get homeQuickActionOverdueSubtitle => 'Priority visits';

  @override
  String get homeSyncErrorBadge => 'SYNC ERROR';

  @override
  String get homeErrorTitle => 'Failed to load field dashboard';

  @override
  String get homeErrorHint => 'Check connection and retry.';

  @override
  String get homeRecentChildrenTitle => 'Recent Children';

  @override
  String get homeRecentChildrenEmptyTitle => 'No Children Registered';

  @override
  String get homeRecentChildrenEmptyMessage =>
      'Tap \"Register Child\" to enroll children into the vaccination program.';

  @override
  String get homeChildSeries => 'Vaccine series';

  @override
  String get homeChildMeasuredOn => 'Measured on';

  @override
  String get homeChildLastVisit => 'Last visit';

  @override
  String get homeOverdueDetails => 'Overdue details';

  @override
  String get homeGuardianParent => 'Guardian/Parent';

  @override
  String get homeMissedDoses => 'Missed doses';

  @override
  String homeMoreDoses(int count) {
    return '+$count more doses';
  }

  @override
  String get homeChildInfo => 'Child information';

  @override
  String get homeClose => 'Close';

  @override
  String get homeTopOverdueTitle => 'Overdue Vaccines';

  @override
  String get homeTopOverdueEmptyTitle => 'All Immunizations Up to Date!';

  @override
  String get homeTopOverdueEmptyMessage =>
      'No children in your catchment area are currently overdue for vaccinations.';

  @override
  String get homeUpcomingSchedulesTitle => 'Posyandu Schedules';

  @override
  String get homeUpcomingSchedulesEmptyTitle => 'No Upcoming Schedules';

  @override
  String get homeUpcomingSchedulesEmptyMessage =>
      'No active or planned Posyandu sessions scheduled.';

  @override
  String get homeUpcomingSchedulesErrorTitle => 'Failed to load schedules';

  @override
  String homeSchedulesEmptyDayMessage(String date) {
    return 'No Posyandu schedules on $date';
  }

  @override
  String homeSchedulesJumpToNext(String date) {
    return 'Next schedule ($date)';
  }

  @override
  String homeScheduleEligibleAndDoses(int eligibleCount, int dosesCount) {
    return '$eligibleCount eligible children • $dosesCount doses';
  }

  @override
  String get connectivitySwitchOfflineTitle => 'Switch to Offline Mode?';

  @override
  String get connectivitySwitchOfflineMessage =>
      'Automatic syncing will pause, and new visits or changes will be saved locally on this device until you go back online.';

  @override
  String get connectivityWorkOffline => 'Work Offline';

  @override
  String get connectivityGoOnline => 'Go Online';

  @override
  String get connectivityOnline => 'Online';

  @override
  String get connectivityOfflineAuto => 'Offline (No Signal)';

  @override
  String get connectivityOfflineManual => 'Offline Mode';

  @override
  String get connectivityOfflineSession => 'Offline Session';

  @override
  String get connectivityViewingCachedData => 'Viewing cached data';

  @override
  String connectivityPendingCount(int count) {
    return '$count pending';
  }

  @override
  String get connectivityLastSynced => 'Last synced ';

  @override
  String get connectivityAllChangesSynced => 'All changes synced';

  @override
  String get connectivityChangesSavedLocally => 'Changes saved locally';

  @override
  String get connectivitySyncing => 'Syncing…';

  @override
  String get connectivitySyncPaused =>
      'Sync paused — sign in again to continue.';

  @override
  String get connectivitySyncFailed => 'Sync failed. Please try again.';

  @override
  String connectivitySyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting to sync',
      one: '1 change waiting to sync',
    );
    return '$_temp0';
  }

  @override
  String connectivitySyncConflictsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conflicts require review',
      one: '1 conflict requires review',
    );
    return '$_temp0';
  }

  @override
  String get connectivitySyncUnavailableOffline =>
      'You\'re offline. Go online to sync your changes.';

  @override
  String get connectivitySyncComplete => 'Sync complete.';

  @override
  String get connectivitySyncNow => 'Sync Now';

  @override
  String get connectivitySyncQueue => 'Sync & Conflicts';

  @override
  String connectivitySyncQueueWithConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sync & Conflicts ($count conflicts)',
      one: 'Sync & Conflicts (1 conflict)',
    );
    return '$_temp0';
  }

  @override
  String get connectivityOpenSyncQueue => 'Open Sync & Conflicts queue';

  @override
  String connectivityOpenSyncQueueWithConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Open Sync & Conflicts queue ($count conflicts)',
      one: 'Open Sync & Conflicts queue (1 conflict)',
    );
    return '$_temp0';
  }

  @override
  String get schedulesTitle => 'Posyandu Schedules';

  @override
  String get schedulesSearchHint => 'Search facility, region, or staff...';

  @override
  String get schedulesFilterMySchedules => 'My Schedules';

  @override
  String get schedulesEmptyTitle => 'No Posyandu Schedules found';

  @override
  String get schedulesEmptyMessage => 'Try adjusting your search or filters.';

  @override
  String get schedulesColDateTime => 'Date & Time';

  @override
  String get schedulesColFacilityWilayah => 'Facility / Region';

  @override
  String get schedulesColStatus => 'Status';

  @override
  String get schedulesColAssignedStaff => 'Assigned Staff';

  @override
  String get schedulesColAttendance => 'Attendance';

  @override
  String get schedulesAllFacilities => 'All Facilities';

  @override
  String get schedulesRetryFacilities => 'Retry facilities';

  @override
  String schedulesStaffLabel(String names) {
    return 'Staff: $names';
  }

  @override
  String schedulesAttendanceValue(int served, int eligible) {
    return 'Attendance: $served/$eligible';
  }

  @override
  String schedulesDosesValue(int count) {
    return 'Doses: $count';
  }

  @override
  String schedulesPaginationTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Total: $count schedules',
      one: 'Total: 1 schedule',
    );
    return '$_temp0';
  }

  @override
  String schedulesPaginationPageOf(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String get scheduleDetailTitle => 'Posyandu Schedule Detail';

  @override
  String get scheduleDetailChildrenServed => 'Children Served';

  @override
  String get scheduleDetailTotalDoses => 'Total Doses';

  @override
  String get scheduleStaffConflictTitle => 'Staff Scheduling Conflict Detected';

  @override
  String scheduleStaffConflictItem(
    String staffName,
    String facilityName,
    String time,
  ) {
    return '$staffName is also assigned to $facilityName ($time)';
  }

  @override
  String get scheduleVaccineSummaryTitle => 'Vaccine Preparation';

  @override
  String get scheduleVaccineSummaryEmpty =>
      'No vaccine dose preparation required for this session.';

  @override
  String scheduleVaccineSuggested(int count) {
    return 'Suggested: $count';
  }

  @override
  String scheduleVaccinePending(int count) {
    return 'Pending: $count';
  }

  @override
  String scheduleVaccineDone(int count) {
    return 'Done: $count';
  }

  @override
  String get scheduleVaccinePendingLabel => 'pending';

  @override
  String get scheduleVaccineDoneLabel => 'done';

  @override
  String get scheduleEligibleChildrenTitle => 'Eligible List';

  @override
  String get scheduleEligibleSearchHint =>
      'Search child name or Medical Record ID...';

  @override
  String get scheduleEligibleFilterButton => 'Filter';

  @override
  String get scheduleEligibleFilterTitle => 'Filter Eligible List';

  @override
  String get scheduleEligibleFilterServiceStatus => 'Service Status';

  @override
  String get scheduleEligibleFilterUrgency => 'Dose Urgency';

  @override
  String get scheduleEligibleUrgencyOverdue => 'Overdue';

  @override
  String get scheduleEligibleUrgencyOnSchedule => 'On Schedule';

  @override
  String get scheduleEligibleFilterAllVaccines => 'All Vaccines';

  @override
  String scheduleEligibleFilterApply(int count) {
    return 'Apply ($count)';
  }

  @override
  String get scheduleEligibleEmpty =>
      'No eligible children rostered for this Posyandu Schedule.';

  @override
  String get scheduleEligibleEmptyFiltered =>
      'No children match the active search or status filter.';

  @override
  String get scheduleEligibleColChildNameId => 'Child Name & ID';

  @override
  String get scheduleEligibleColSuggestedDoses => 'Suggested Doses';

  @override
  String scheduleEligibleDob(String dob) {
    return 'DOB: $dob';
  }

  @override
  String scheduleEligibleCompactMeta(String age, String dob, String sex) {
    return 'Age: $age (DOB: $dob) • Sex: $sex';
  }

  @override
  String scheduleEligibleGuardianPrefix(String info) {
    return 'Guardian: $info';
  }

  @override
  String get scheduleDoseDone => 'Done';

  @override
  String get scheduleDoseDueToday => 'Due Today';

  @override
  String scheduleDoseDueTooltip(String date) {
    return 'Due: $date';
  }

  @override
  String scheduleDoseAdministeredTooltip(String date) {
    return 'Administered: $date';
  }

  @override
  String get scheduleSessionDate => 'Session Date';

  @override
  String get scheduleLastMeasurement => 'Last Measurement';

  @override
  String get scheduleDoseEarly => 'Early';

  @override
  String scheduleDoseDaysAhead(int days) {
    return 'in ${days}d';
  }

  @override
  String get overdueTitle => 'Overdue Outreach';

  @override
  String overdueTotalCount(int count) {
    return '$count Overdue';
  }

  @override
  String get overdueNoFacilitiesMessage =>
      'Your staff account has 0 assigned facilities. Visit recording is currently restricted.';

  @override
  String get overdueSearchHint => 'Search child name or MRID...';

  @override
  String get overdueToggleFiltersTooltip => 'Toggle outreach filters';

  @override
  String get overdueRangeShortUnder1Month => '< 1 Mo';

  @override
  String get overdueRangeShort1To3Months => '1–3 Mo';

  @override
  String get overdueRangeShortOver3Months => '> 3 Mo';

  @override
  String get overdueFilterSex => 'Sex';

  @override
  String get overdueFilterVaccine => 'Vaccine';

  @override
  String get overdueFilterAllVaccines => 'All Vaccines';

  @override
  String get overdueFilterFacility => 'Facility';

  @override
  String get overdueFilterAllAssigned => 'All Assigned';

  @override
  String get overdueFilterEvaluationDate => 'Evaluation Date';

  @override
  String get overdueFilterWilayah => 'Region';

  @override
  String get overdueColChildNameMrid => 'Child Name / MRID';

  @override
  String get overdueColAgeSex => 'Age / Sex';

  @override
  String get overdueColWilayahFacility => 'Region / Facility';

  @override
  String get overdueColOverdueDoses => 'Overdue Doses';

  @override
  String get overdueColPrimaryGuardian => 'Primary Guardian';

  @override
  String get overdueColAction => 'Action';

  @override
  String get overdueEmptyFilteredTitle => 'No matches for active filters';

  @override
  String get overdueEmptyFilteredMessage =>
      'Clear or broaden your outreach filters to view overdue children.';

  @override
  String get overdueEmptyInScopeTitle => 'No overdue children in scope';

  @override
  String get overdueEmptyInScopeMessage =>
      'All children in your scope are up to date.';

  @override
  String get overdueErrorTitle => 'Failed to load overdue roster';

  @override
  String get childrenSearchHint => 'Search name, NIK, or MRID...';

  @override
  String get childrenToggleFilters => 'Toggle filters';

  @override
  String childrenShowingCount(int shown, int total) {
    return 'Showing $shown of $total children';
  }

  @override
  String get childrenColNameMrid => 'Child Name / MRID';

  @override
  String get childrenColDobAge => 'DOB / Age';

  @override
  String get childrenColSex => 'Sex';

  @override
  String get childrenColWilayah => 'Region';

  @override
  String get childrenColPrimaryGuardian => 'Primary Guardian';

  @override
  String get childrenColGrowthVisit => 'Growth / Visit';

  @override
  String get childrenColStatus => 'Status';

  @override
  String get childrenErrorTitle => 'Failed to load children roster';

  @override
  String get childrenEmptyTitle => 'No children found';

  @override
  String get childrenEmptyMessage =>
      'Adjust active filters or register a new child.';

  @override
  String childrenRowVisitPrefix(String date) {
    return 'Visit: $date';
  }

  @override
  String get childrenFacilityLoadError => 'Could not load facilities';

  @override
  String get childrenFacilityEmpty => 'No facilities assigned';

  @override
  String childrenFacilitySelectedFallback(String id) {
    return 'Selected facility ($id)';
  }

  @override
  String get childDetailTitle => 'Child Clinical Detail';

  @override
  String get childDetailNotFoundTitle => 'Child Not Found';

  @override
  String get childDetailErrorTitle => 'Failed to load child clinical profile';

  @override
  String get childDetailBackToRoster => 'Back to Roster';

  @override
  String get childDetailBack => 'Back';

  @override
  String get childDetailEdit => 'Edit';

  @override
  String childDetailEditSemantics(String name) {
    return 'Edit $name';
  }

  @override
  String get childDetailVisit => 'Visit';

  @override
  String childDetailRecordVisitSemantics(String name) {
    return 'Record visit for $name';
  }

  @override
  String get childDetailContraindications => 'Clinical Contraindications';

  @override
  String get childDetailSpecialCare => 'Special Care / Disability';

  @override
  String get childDetailFacilitiesLoading => 'Loading assigned facilities…';

  @override
  String get childDetailFacilitiesError =>
      'Could not verify assigned facilities. Please retry.';

  @override
  String get childDemoDateOfBirth => 'Date of Birth';

  @override
  String get childDemoSexBloodType => 'Sex & Blood Type';

  @override
  String get childDemoDomicileWilayah => 'Domicile Region';

  @override
  String get childDemoRecordStatus => 'Record Status';

  @override
  String get childDemoPlaceOfBirth => 'Place of Birth';

  @override
  String get childDemoNik => 'NIK';

  @override
  String get kmsTiger => 'Tiger';

  @override
  String get kmsElephant => 'Elephant';

  @override
  String get kmsPanda => 'Panda';

  @override
  String get kmsLion => 'Lion';

  @override
  String get kmsRegion => 'Region';

  @override
  String get kmsQrUnavailable => 'QR code unavailable';

  @override
  String get kmsCopyMrid => 'Copy medical record ID';

  @override
  String get kmsCardTitle => 'KMS Identification Card';

  @override
  String get kmsDownloadButton => 'Download PNG';

  @override
  String get kmsFullscreenButton => 'Fullscreen';

  @override
  String kmsAdditionalGuardians(int count) {
    return '+$count more';
  }

  @override
  String get kmsSaving => 'Saving…';

  @override
  String get kmsSaved => 'KMS image saved';

  @override
  String get kmsSaveFailed => 'Could not save the KMS image. Please try again.';

  @override
  String get kmsCopiedMrid => 'Copied Medical Record ID to clipboard';

  @override
  String get kmsBarcodeUnavailable => 'Barcode unavailable';

  @override
  String get kmsScannerTitle => 'KMS Card Scanner View';

  @override
  String kmsScannerDobMeta(String dob, String age, String wilayah) {
    return 'DOB: $dob ($age) • $wilayah';
  }

  @override
  String get kmsQrCodeHeader => 'QR CODE';

  @override
  String get kmsBarcodeHeader => 'CODE 128 BARCODE';

  @override
  String get kmsLoadError => 'Failed to load KMS card';

  @override
  String get guardiansSectionTitle => 'Guardians';

  @override
  String get guardiansEmpty => 'No guardians linked.';

  @override
  String guardiansCopiedPhone(String phone) {
    return 'Copied phone: $phone';
  }

  @override
  String get immunizationScheduleTitle => 'Immunization Schedule';

  @override
  String get immunizationOverduePrefix => 'Overdue: ';

  @override
  String get immunizationNextDuePrefix => 'Next due: ';

  @override
  String get immunizationEmptySchedules =>
      'No vaccine schedules registered for child.';

  @override
  String get immunizationOfflineUnavailable =>
      'Immunization eligibility is available when online';

  @override
  String get immunizationLoadError => 'Failed to load immunization status';

  @override
  String immunizationDoseLabel(int number) {
    return 'Dose $number';
  }

  @override
  String get growthCardTitle => 'Growth Trend & History';

  @override
  String growthRecordsCount(int count) {
    return '$count records';
  }

  @override
  String get growthEmptyMessage => 'No growth measurements recorded yet.';

  @override
  String get growthLoadError => 'Failed to load growth measurements';

  @override
  String get growthWeightLabel => 'Weight (kg)';

  @override
  String get growthHeightLabel => 'Height (cm)';

  @override
  String get growthTableColDate => 'Date';

  @override
  String get growthTableColAge => 'Age';

  @override
  String get growthTableColWeight => 'Weight';

  @override
  String get growthTableColHeight => 'Height';

  @override
  String get growthTableColHeadCirc => 'Head Circ.';

  @override
  String get growthTableColWeightDelta => 'Weight Δ';

  @override
  String get growthTableColHeightDelta => 'Height Δ';

  @override
  String get visitTimelineTitle => 'Visit Timeline';

  @override
  String visitTimelineCount(int count) {
    return '$count visits';
  }

  @override
  String get visitTimelineEmpty => 'No visits recorded yet.';

  @override
  String get visitTimelineLoadError => 'Failed to load visits';

  @override
  String get visitCommitDialogTitle => 'Commit Clinical Visit?';

  @override
  String get visitCommitDialogBody =>
      'Once committed, this clinical visit becomes permanent and can no longer be edited.';

  @override
  String get visitCommitButton => 'Commit Visit';

  @override
  String get visitCommittingButton => 'Committing…';

  @override
  String get visitEditDraftButton => 'Edit Draft';

  @override
  String get visitCommitQueuedToast => 'Visit commit queued in Sync Outbox.';

  @override
  String get visitCommittedToast =>
      'Visit committed and immunization status updated.';

  @override
  String get visitEstimatedBadge => '(Est.)';

  @override
  String visitRecordedBy(String name) {
    return 'By $name';
  }

  @override
  String visitVaccinesPrefix(String list) {
    return 'Vaccines: $list';
  }

  @override
  String visitGrowthPrefix(String list) {
    return 'Growth: $list';
  }

  @override
  String visitKipiReportsCount(int count) {
    return 'KIPI Reports ($count)';
  }

  @override
  String get childFormCancelGoBack => 'Cancel and go back';

  @override
  String get childFormDemographicsSection => 'Child Demographics';

  @override
  String get childFormFullNameLabel => 'Full Name *';

  @override
  String get childFormFullNameHint => 'Child full name';

  @override
  String get childFormFullNameRequired => 'Child full name is required.';

  @override
  String get childFormNikLabel => 'NIK (16 digits)';

  @override
  String get childFormOptionalHint => 'Optional';

  @override
  String get childFormDobLabel => 'Date of Birth *';

  @override
  String get childFormDobRequired => 'Date of birth is required.';

  @override
  String get childFormSexLabel => 'Sex *';

  @override
  String get childFormPlaceOfBirthLabel => 'Place of Birth';

  @override
  String get childFormBloodTypeLabel => 'Blood Type';

  @override
  String get childFormBloodTypeUnknown => 'Unknown';

  @override
  String get childFormDisabilityLabel => 'Disability / Special Care Notes';

  @override
  String get childFormDisabilityHint =>
      'Optional special care or disability notes';

  @override
  String get childFormContraindicationsLabel => 'Contraindication Notes';

  @override
  String get childFormContraindicationsHint =>
      'Optional clinical contraindications';

  @override
  String get childFormDomicileLabel => 'Child Domicile Region *';

  @override
  String get childFormDomicileRequired =>
      'Child domicile village/ward is required.';

  @override
  String get childFormGuardianSection => 'Primary Guardian';

  @override
  String get childFormGuardianRelationship => 'Relationship';

  @override
  String get childFormGuardianFullNameLabel => 'Guardian Full Name';

  @override
  String get childFormGuardianFullNameHint => 'Guardian name';

  @override
  String get childFormGuardianFullNameRequired =>
      'Guardian full name is required.';

  @override
  String get childFormGuardianNikLabel => 'Guardian NIK';

  @override
  String get childFormGuardianNikHint => '16 digits';

  @override
  String get childFormGuardianNikRequired => 'Guardian NIK is required.';

  @override
  String get childFormGuardianPhoneLabel => 'Phone Number';

  @override
  String get childFormGuardianPhoneRequired => 'Phone number is required.';

  @override
  String get childFormGuardianAddressLabel => 'Street Address';

  @override
  String get childFormGuardianAddressHint => 'Optional street address';

  @override
  String get childFormSameWilayahLabel => 'Guardian region same as child';

  @override
  String get childFormGuardianDomicileLabel => 'Guardian Domicile Region';

  @override
  String get childFormGuardianDomicileRequired =>
      'Guardian domicile village/ward is required.';

  @override
  String get childFormRegistering => 'Registering...';

  @override
  String childFormSavedOutbox(String name) {
    return 'Saved $name to Sync Outbox.';
  }

  @override
  String childFormRegisteredSuccess(String name, String mrid) {
    return 'Registered $name ($mrid).';
  }

  @override
  String get childFormExistingGuardianTitle => 'Existing Guardian Found';

  @override
  String get childFormExistingGuardianBody =>
      'A guardian with this NIK already exists. Link this child to the existing guardian profile?';

  @override
  String get childFormLinkExistingGuardian => 'Link to Existing Guardian';

  @override
  String get childFormDuplicateNikTitle => 'Duplicate Child NIK';

  @override
  String childFormDuplicateNikBody(String mrid) {
    return 'This NIK is already registered ($mrid).';
  }

  @override
  String childFormOpenExistingChild(String mrid) {
    return 'Open Existing Child ($mrid)';
  }

  @override
  String childFormOpenExistingFailed(String mrid) {
    return 'The existing child record ($mrid) could not be opened. Please verify the record or try again.';
  }

  @override
  String get childFormDiscardTitle => 'Discard Changes?';

  @override
  String get childFormDiscardBody =>
      'You have unsaved registration details. Leaving now will discard them.';

  @override
  String get childFormDiscardConfirm => 'Discard';

  @override
  String get childFormKeepEditing => 'Keep Editing';

  @override
  String get editChildTitle => 'Edit Child Details';

  @override
  String get editChildLoadError => 'Failed to load child record';

  @override
  String editChildSavedOutbox(String name) {
    return 'Saved changes for $name to Sync Outbox.';
  }

  @override
  String editChildUpdatedSuccess(String name) {
    return 'Updated child details for $name.';
  }

  @override
  String get editChildSaving => 'Saving…';

  @override
  String get editChildSaveChanges => 'Save Changes';

  @override
  String get commonReset => 'Reset';

  @override
  String get commonApply => 'Apply';

  @override
  String get scanTitle => 'Clinical Triage & Scan';

  @override
  String get scanNewScan => 'New Scan';

  @override
  String scanLookingUp(String mrid) {
    return 'Looking up $mrid…';
  }

  @override
  String get scanReadyTitle => 'Ready for Triage';

  @override
  String get scanReadySubtitle =>
      'Scan a KMS QR/barcode, enter an MRID above, or select a recent child.';

  @override
  String get scanBarcodeLookupTitle => 'Barcode / QR Lookup';

  @override
  String get scanUseCamera => 'Use Camera';

  @override
  String get scanStopCamera => 'Stop Camera';

  @override
  String get scanCameraUnavailable =>
      'Camera unavailable on this device. Use manual MRID entry or barcode wedge.';

  @override
  String get scanCodeCaptured => 'Code captured · Looking up…';

  @override
  String get scanManualInputLabel => 'Medical Record ID or KMS URL';

  @override
  String get scanSearchingMridSemantics => 'Searching Medical Record ID';

  @override
  String get scanLookupMridSemantics => 'Lookup Medical Record ID';

  @override
  String scanSearchingFor(String mrid) {
    return 'Searching for $mrid…';
  }

  @override
  String scanLookupCompleteFound(String name, String mrid) {
    return 'Scan & lookup complete · $name ($mrid)';
  }

  @override
  String scanLookupCompleteNotFound(String mrid) {
    return 'Lookup complete · No record for $mrid';
  }

  @override
  String scanLookupFailed(String message) {
    return 'Lookup failed · $message';
  }

  @override
  String get scanCameraPermissionDenied =>
      'Camera permission denied. Enter the Medical Record ID manually below.';

  @override
  String get scanCameraUnsupported =>
      'Camera scanning is unsupported on this device. Enter the Medical Record ID manually below.';

  @override
  String get scanCameraFailed =>
      'Camera failed to start. Try again or enter the Medical Record ID manually below.';

  @override
  String get scanRecentChildrenLoadError => 'Unable to load recent children';

  @override
  String get scanNotFoundTitle => 'Child Record Not Found';

  @override
  String get scanNotFoundPrefix => 'No child matched Medical Record ID ';

  @override
  String get scanRecordWalkInVisit => 'Record Walk-in Visit';

  @override
  String scanBloodType(String bloodType) {
    return 'Blood $bloodType';
  }

  @override
  String get scanStatusOffline => 'Status available when online';

  @override
  String get scanDisabilitySpecialCare => 'Disability / Special Care';

  @override
  String get scanImmunizationSeries => 'Immunization Series';

  @override
  String get scanDueTodayPrefix => 'Due today: ';

  @override
  String get scanLatestGrowth => 'Latest Growth';

  @override
  String scanHeadCircShort(String value) {
    return 'HC $value cm';
  }

  @override
  String get scanRecentVisits => 'Recent Visits';

  @override
  String get scanZeroFacilityNotice =>
      'Record Visit is disabled because your account has 0 assigned facilities.';

  @override
  String get scanOpenFullRecord => 'Open Full Record';

  @override
  String get visitNewTitle => 'Record Clinical Visit';

  @override
  String get visitEditDraftTitle => 'Edit Draft Visit';

  @override
  String get visitWalkInLuarTitle => 'Walk-in Visit';

  @override
  String visitWalkInLuarMessage(String mrid) {
    return 'Recording offline walk-in visit for Medical Record ID $mrid.';
  }

  @override
  String get visitSubmissionFailedTitle => 'Submission Failed';

  @override
  String get visitUpdateFailedTitle => 'Update Failed';

  @override
  String get visitEditLoadErrorTitle => 'Failed to load visit details';

  @override
  String get visitCommittedLockedTitle => 'Committed Visit Locked';

  @override
  String get visitCommittedLockedBody =>
      'Committed visits are permanently locked and cannot be edited.';

  @override
  String get visitReturnToChildDetails => 'Return to Child Details';

  @override
  String get visitDuplicateDoseError =>
      'Duplicate dose detected! Cannot record the same vaccine and dose number twice.';

  @override
  String get visitSavedToOutboxToast => 'Visit saved to Sync Outbox.';

  @override
  String get visitCommittedSuccessToast =>
      'Clinical visit committed successfully.';

  @override
  String get visitDraftSavedToast => 'Visit draft saved.';

  @override
  String get visitDraftUpdatedToast => 'Draft changes saved.';

  @override
  String get visitGenericSavedToOutboxToast => 'Saved to Sync Outbox.';

  @override
  String visitPatientMeta(String age, String sex, String mrid) {
    return '$age · $sex · MRN $mrid';
  }

  @override
  String get visitFacilitySectionTitle => 'Encounter Facility';

  @override
  String get visitFacilityReadonlyLabel => 'Facility';

  @override
  String get visitFacilityLabel => 'Health Facility *';

  @override
  String get visitFacilityHint => 'Select a facility';

  @override
  String get visitFacilityRequired => 'Please select a facility';

  @override
  String get visitDateVitalsSectionTitle => 'Encounter Date & Vitals';

  @override
  String get visitDateLabel => 'Visit Date *';

  @override
  String get visitTempLabel => 'Temp (°C, Optional)';

  @override
  String get visitTempHint => 'e.g. 36.8';

  @override
  String get visitInvalidNumber => 'Invalid number';

  @override
  String get visitTempRangeError => '30.0 - 45.0 °C';

  @override
  String get visitDateEstimatedLabel =>
      'Encounter date is estimated / approximate';

  @override
  String get visitImmunizationsTitle => 'Immunizations';

  @override
  String visitSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get visitImmunizationsSubtitle =>
      'Tap any due dose to mark it given today. Add lot numbers only when needed.';

  @override
  String get visitRecommendedLoadError =>
      'Unable to evaluate recommended doses for this date.';

  @override
  String get visitRecommendedEmpty =>
      'No scheduled doses are due or overdue as of this visit date.';

  @override
  String get visitExtraDosesTitle => 'Additional / Off-Schedule Doses';

  @override
  String get visitAddOtherVaccine => 'Add Other Vaccine';

  @override
  String get visitUnknownVaccine => 'Unknown Vaccine';

  @override
  String visitVaccineDoseTitle(String vaccineName, int doseNumber) {
    return '$vaccineName · Dose $doseNumber';
  }

  @override
  String visitScheduledAtAge(int months) {
    return 'Scheduled at $months mo';
  }

  @override
  String get visitDoseDueBadge => 'Due';

  @override
  String get visitLotBatchShortLabel => 'Lot / Batch # (Optional)';

  @override
  String get visitLotBatchFullLabel => 'Lot / Batch Number (Optional)';

  @override
  String get visitVaccineLabel => 'Vaccine';

  @override
  String get visitVaccineRequiredLabel => 'Vaccine *';

  @override
  String get visitVaccineHint => 'Select vaccine';

  @override
  String get visitVaccineRequiredError => 'Select a vaccine';

  @override
  String get visitSelectDoseNumber => 'Select Dose #';

  @override
  String get visitDoseNumberRequiredLabel => 'Dose # *';

  @override
  String get visitAddDoseButton => 'Add Dose';

  @override
  String get visitRemoveDoseTooltip => 'Remove Dose';

  @override
  String get visitRecommendedSectionTitle =>
      'Recommended Doses (as of visit date)';

  @override
  String get visitRecommendedSectionSubtitle =>
      'Tap a recommended or overdue dose chip below to add or remove it from administered records.';

  @override
  String get visitAdministeredTitle => 'Administered Immunizations';

  @override
  String get visitAdministeredEmpty =>
      'No immunizations added for this visit yet.';

  @override
  String get visitGrowthSectionTitle => 'Growth Measurement';

  @override
  String get visitGrowthSectionSubtitle =>
      'Record physical growth parameters (weight, height, and head circumference).';

  @override
  String get visitWeightLabel => 'Weight (kg) *';

  @override
  String get visitWeightHint => 'e.g. 5.4';

  @override
  String get visitWeightRequired => 'Weight required';

  @override
  String get visitHeightLabel => 'Height (cm) *';

  @override
  String get visitHeightHint => 'e.g. 62.0';

  @override
  String get visitHeightRequired => 'Height required';

  @override
  String get visitHeadCircLabel => 'Head Circumference (cm, Optional)';

  @override
  String get visitHeadCircHint => 'e.g. 39.5';

  @override
  String get visitKipiSectionTitle => 'KIPI Report (Adverse Event)';

  @override
  String get visitKipiSectionSubtitle =>
      'Report adverse reactions to previously administered vaccine doses.';

  @override
  String get visitKipiPriorLoadError =>
      'Failed to load prior immunization records';

  @override
  String get visitKipiNoPriorDoses =>
      'No prior immunization records found for this child to link a KIPI report.';

  @override
  String get visitKipiReportedEvents => 'Reported Events';

  @override
  String get visitKipiAddEvent => 'Add Adverse Event';

  @override
  String get visitKipiEmptyRows =>
      'Click \"Add Adverse Event\" to link a reaction to a prior dose.';

  @override
  String get visitKipiPriorDoseLabel => 'Prior Dose *';

  @override
  String get visitKipiPriorDoseHint => 'Select prior dose';

  @override
  String get visitKipiRemoveEventTooltip => 'Remove Event';

  @override
  String get visitKipiReactionTypeLabel => 'Reaction Type *';

  @override
  String get visitKipiReactionTypeHint => 'Select reaction type';

  @override
  String get visitKipiNotesLabel => 'Clinical Notes (Optional)';

  @override
  String get visitKipiNotesHint =>
      'Describe onset, symptoms, or interventions taken...';

  @override
  String get visitSaveAndCommitButton => 'Save & Commit Visit';

  @override
  String get visitSaveAsDraftButton => 'Save as Draft';

  @override
  String get commonBack => 'Back';

  @override
  String get commonUnknown => 'Unknown';

  @override
  String get shellVisitAlreadyCommittedDesc =>
      'Visit was already committed on the server. Local draft changes were discarded because committed visits are immutable.';

  @override
  String get syncConflictsTitle => 'Sync & Conflicts';

  @override
  String get syncConflictsRetryNow => 'Retry Now';

  @override
  String get syncConflictsSyncing => 'Syncing…';

  @override
  String get syncConflictsLoading => 'Loading sync queue…';

  @override
  String get syncConflictsLoadErrorTitle => 'Could not load sync queue';

  @override
  String get syncConflictsAllSyncedTitle => 'All Synced';

  @override
  String get syncConflictsAllSyncedSubtitle =>
      'No pending operations or sync conflicts in the queue.';

  @override
  String syncConflictsCountPending(int count) {
    return '$count Pending';
  }

  @override
  String syncConflictsCountSyncing(int count) {
    return '$count Syncing';
  }

  @override
  String syncConflictsCountDependency(int count) {
    return '$count Waiting on Dependency';
  }

  @override
  String syncConflictsCountConflict(int count) {
    return '$count Conflict';
  }

  @override
  String get syncOutboxStatusSyncing => 'Syncing';

  @override
  String get syncOutboxStatusDependency => 'Waiting on Dependency';

  @override
  String get syncOutboxStatusConflict => 'Conflict';

  @override
  String get syncOutboxStatusPending => 'Pending';

  @override
  String syncOutboxOpRegisterChild(String name) {
    return 'Register Child · $name';
  }

  @override
  String syncOutboxOpUpdateChild(String name) {
    return 'Update Child · $name';
  }

  @override
  String get syncOutboxOpNewVisit => 'New Visit';

  @override
  String get syncOutboxOpUpdateVisit => 'Update Visit';

  @override
  String get syncOutboxOpCommitVisit => 'Commit Visit';

  @override
  String get syncOutboxUnnamedChild => 'Unnamed';

  @override
  String syncOutboxNikSubtitle(String nik) {
    return 'NIK: $nik';
  }

  @override
  String syncOutboxDateSubtitle(String date) {
    return 'Date: $date';
  }

  @override
  String syncOutboxOpMeta(String opId, int seq) {
    return 'Op $opId · seq #$seq';
  }

  @override
  String get syncOutboxDiscardLocalChange => 'Discard Local Change';

  @override
  String get syncOutboxResolveConflict => 'Resolve Conflict';

  @override
  String get syncOutboxDiscardDialogTitle => 'Discard this local change?';

  @override
  String get syncOutboxDiscardDialogBody =>
      'This queued offline operation will be permanently removed and will not be synced to the server.';

  @override
  String get syncOutboxDiscardConfirm => 'Discard';

  @override
  String get syncOutboxDiscardSuccessToast => 'Local change discarded.';

  @override
  String get syncErrorVersionConflict =>
      'This record was updated on the server. Review the differences and choose which values to keep.';

  @override
  String get syncErrorDuplicateChildNik =>
      'A child with this NIK already exists on the server. Link the existing record or update the NIK.';

  @override
  String get syncErrorDuplicateGuardianNik =>
      'A guardian with this NIK already exists on the server. Link the existing profile or update the NIK.';

  @override
  String get syncErrorDuplicateDose =>
      'A matching vaccine dose is already recorded on the server. Remove the duplicate or override it.';

  @override
  String get syncErrorVisitAlreadyCommitted =>
      'This visit was already committed on the server.';

  @override
  String get syncErrorUpstreamFailed =>
      'Waiting for an earlier queued operation to succeed before this change can sync.';

  @override
  String get syncErrorGeneric =>
      'This operation could not be synced. Review or discard the local change.';

  @override
  String get syncVersionConflictTitle => 'Resolve Version Conflict';

  @override
  String syncVersionConflictSubtitle(int serverVersion, int baseVersion) {
    return 'Server version $serverVersion is newer than your offline edit (base v$baseVersion). Choose values to keep and resubmit.';
  }

  @override
  String get syncVersionConflictServerVisitState => 'Server Visit State';

  @override
  String get syncVersionConflictKeepMine => 'Keep Mine';

  @override
  String get syncVersionConflictKeepServer => 'Keep Server';

  @override
  String get syncVersionConflictServerLabel => 'Server';

  @override
  String get syncVersionConflictMineLabel => 'Mine';

  @override
  String get syncVersionConflictMergedHint => 'Merged value';

  @override
  String get syncVersionConflictDiscardLocal => 'Discard Local Edit';

  @override
  String get syncVersionConflictResubmitting => 'Resubmitting…';

  @override
  String get syncVersionConflictKeepMineRetryCommit =>
      'Keep Mine & Retry Commit';

  @override
  String get syncVersionConflictSaveAndResubmit => 'Save & Resubmit';

  @override
  String get syncDuplicateChildNikTitle => 'Duplicate Child NIK';

  @override
  String get syncDuplicateChildNikSubtitle =>
      'A child with this NIK already exists on the server. Link to the existing child or correct the NIK.';

  @override
  String get syncDuplicateChildExistingTitle => 'Existing Server Child';

  @override
  String get syncUnknownChild => 'Unknown Child';

  @override
  String get syncDuplicateChildConfirmCheckbox =>
      'I confirm this is the same child and want to link queued visits to the existing record';

  @override
  String get syncDuplicateChildLinkButton => 'Link to Existing Child';

  @override
  String get syncDuplicateChildOrEditNik => 'Or Edit Child NIK';

  @override
  String get syncDuplicateChildNikHint => '16-digit NIK';

  @override
  String get syncDuplicateChildEditNikButton => 'Edit NIK & Resubmit';

  @override
  String get syncDuplicateGuardianNikTitle => 'Duplicate Guardian NIK';

  @override
  String get syncDuplicateGuardianNikSubtitle =>
      'A guardian profile with this NIK already exists. Link the existing guardian or correct the NIK.';

  @override
  String get syncDuplicateGuardianExistingTitle => 'Existing Guardian Profile';

  @override
  String get syncDuplicateGuardianLinkButton => 'Link Existing Guardian';

  @override
  String get syncDuplicateGuardianOrEditNik => 'Or Correct Guardian NIK';

  @override
  String get syncDuplicateGuardianNikHint => '16-digit guardian NIK';

  @override
  String get syncDuplicateGuardianEditNikButton => 'Update NIK & Resubmit';

  @override
  String get syncDuplicateDoseTitle => 'Duplicate Immunization Dose';

  @override
  String get syncDuplicateDoseSubtitle =>
      'The server already has a matching dose recorded. Remove the duplicate dose or confirm a clinically intentional override.';

  @override
  String get syncDuplicateDoseExistingTitle => 'Existing Immunization Records';

  @override
  String syncDuplicateDoseValue(String doseNumber) {
    return 'Dose $doseNumber';
  }

  @override
  String get syncDuplicateDoseRemoveButton => 'Remove Duplicate Dose';

  @override
  String get syncDuplicateDoseOverrideButton => 'Override & Resubmit';

  @override
  String get syncNikDigitsError => 'NIK must be exactly 16 digits.';

  @override
  String get syncFieldName => 'Name';

  @override
  String get syncFieldFullName => 'Full Name';

  @override
  String get syncFieldNik => 'NIK';

  @override
  String get syncFieldMrn => 'MRN';

  @override
  String get syncFieldPlaceOfBirth => 'Place of Birth';

  @override
  String get syncFieldDateOfBirth => 'Date of Birth';

  @override
  String get syncFieldSex => 'Sex';

  @override
  String get syncFieldBloodType => 'Blood Type';

  @override
  String get syncFieldDisability => 'Disability';

  @override
  String get syncFieldContraindicationNotes => 'Contraindication Notes';

  @override
  String get syncFieldWilayah => 'Region';

  @override
  String get syncFieldWilayahId => 'Region ID';

  @override
  String get syncFieldVisitDate => 'Visit Date';

  @override
  String get syncFieldTemperature => 'Temperature (°C)';

  @override
  String get syncFieldDateEstimated => 'Date Estimated';

  @override
  String get syncFieldStatus => 'Status';

  @override
  String get syncFieldVersion => 'Version';

  @override
  String get syncFieldPhone => 'Phone';

  @override
  String get syncFieldAddress => 'Address';

  @override
  String get syncFieldVaccine => 'Vaccine';

  @override
  String get syncFieldDose => 'Dose';

  @override
  String get syncFieldDate => 'Date';

  @override
  String get syncFieldFacility => 'Facility';

  @override
  String get syncFieldVisitStatus => 'Visit Status';

  @override
  String growthDaysSincePrev(int days) {
    return '+${days}d';
  }

  @override
  String get growthWeightShort => 'W: ';

  @override
  String get growthHeightShort => 'H: ';

  @override
  String get growthHeadCircShort => 'HC: ';

  @override
  String get visitLotBatchHint => 'e.g., LOT-2024-X1';

  @override
  String get visitLotBatchShortHint => 'e.g. OPV-26B4';

  @override
  String get visitLotBatchAltHint => 'e.g. LOT-2026-A1';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get wilayahNotFoundError => 'Region not found';

  @override
  String get childContraindicationEmpty =>
      'No contraindication notes recorded.';

  @override
  String immunizationDosesCompleted(int administered, int total) {
    return '$administered / $total doses completed';
  }

  @override
  String get immunizationRecommendedAgeLabel => 'Recommended age:';

  @override
  String immunizationMonthsCount(int count) {
    return '$count months';
  }

  @override
  String get immunizationExpectedScheduleLabel => 'Expected schedule:';

  @override
  String get immunizationAdministeredDateLabel => 'Administered date:';

  @override
  String get immunizationDayStatusLabel => 'Day status:';

  @override
  String immunizationDaysLate(int days) {
    return '$days days late';
  }

  @override
  String immunizationDaysLeft(int days) {
    return '$days days left';
  }

  @override
  String get immunizationAlreadyDue => 'Already due';

  @override
  String immunizationGivenOn(String date) {
    return 'Given on $date';
  }

  @override
  String visitCommittedBy(String name) {
    return 'Committed by $name';
  }

  @override
  String visitLotBadge(String lotBatch) {
    return 'Lot: $lotBatch';
  }

  @override
  String get visitNoLot => 'No lot';

  @override
  String visitKipiFromImmunization(String vaccine, int dose) {
    return 'From $vaccine (Dose $dose)';
  }

  @override
  String get guardiansNikLabel => 'NIK';

  @override
  String get guardiansPhoneLabel => 'Phone';

  @override
  String get guardiansAddressLabel => 'Address';

  @override
  String get editChildOpenExistingShort => 'Open Existing Record';

  @override
  String get kmsQrLoadError => 'Could not load QR code.';

  @override
  String get kmsBarcodeLoadError => 'Could not load barcode.';

  @override
  String get kmsCodeFallbackHint =>
      'Use the Medical Record ID above if the code cannot be scanned.';

  @override
  String kmsCopyMridSemantics(String mrid) {
    return 'Copy Medical Record ID $mrid';
  }

  @override
  String get kmsCopyFailed => 'Could not copy Medical Record ID.';

  @override
  String get scanOfflineNotFoundTitle => 'Not Available Offline';

  @override
  String get scanOfflineNotFoundPrefix =>
      'No cached record was found on this device for ';

  @override
  String get scanOfflineNotFoundHint =>
      'Reconnect and retry to check the central registry, or record a walk-in visit.';

  @override
  String scanDosesRecorded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count doses recorded',
      one: '1 dose recorded',
    );
    return '$_temp0';
  }

  @override
  String scanSeriesProgress(int completed, int total, int pct) {
    return '$completed/$total series ($pct%)';
  }

  @override
  String scanDosesProgress(int completed, int total, int pct) {
    return '$completed/$total doses ($pct%)';
  }

  @override
  String get scanPhoneCopyFailed => 'Could not copy phone number.';

  @override
  String get commonRefresh => 'Refresh';

  @override
  String get schedulesStaffUnassigned => 'Unassigned';

  @override
  String get schedulesDateUnavailable => 'Date unavailable';

  @override
  String get scheduleStatusUnknown => 'Unknown';

  @override
  String get schedulesPreviousPage => 'Previous Page';

  @override
  String get syncConflictsOfflineNotice =>
      'You are offline. Reconnect to retry queued changes.';

  @override
  String get syncConflictsPausedNotice =>
      'Sync is paused until you sign in again.';

  @override
  String syncOutboxDiscardChildImpact(String childName, int visitCount) {
    String _temp0 = intl.Intl.pluralLogic(
      visitCount,
      locale: localeName,
      other: '$visitCount queued local visits',
      one: '1 queued local visit',
      zero: 'no local visits',
    );
    return 'Discarding registration for $childName will also permanently delete $_temp0 linked to this child.';
  }

  @override
  String get syncDuplicateDoseSelectTitle => 'Queued Visit Immunizations';

  @override
  String get syncDuplicateDoseAmbiguousWarning =>
      'No exact match was found between the queued doses and the server record. Select the specific dose(s) to remove or override.';

  @override
  String syncDuplicateDoseKipiWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count linked KIPI reports will also be removed.',
      one: '1 linked KIPI report will also be removed.',
    );
    return '$_temp0';
  }

  @override
  String get syncDuplicateDoseConfirmTitle => 'Confirm immunization removal';

  @override
  String syncDuplicateDoseConfirmBody(int doseCount, int kipiCount) {
    String _temp0 = intl.Intl.pluralLogic(
      kipiCount,
      locale: localeName,
      other:
          'Remove $doseCount selected immunization dose(s) and $kipiCount linked KIPI report(s) from this queued visit?',
      zero:
          'Remove $doseCount selected immunization dose(s) from this queued visit?',
    );
    return '$_temp0';
  }

  @override
  String syncVersionConflictNestedNotice(String summary) {
    return 'Keep Server only updates top-level fields above. Local nested visit data ($summary) will still be submitted unless you discard this local edit.';
  }

  @override
  String syncVersionConflictNestedImmunizations(
    int localCount,
    int serverCount,
  ) {
    return '$localCount local vs $serverCount server immunizations';
  }

  @override
  String get syncVersionConflictNestedGrowth => 'growth measurement';

  @override
  String syncVersionConflictNestedKipi(int localCount, int serverCount) {
    return '$localCount local vs $serverCount server KIPI reports';
  }

  @override
  String get profileSignOutSyncing => 'Syncing pending changes…';

  @override
  String get profileSignOutSyncSuccess => 'Pending changes synced.';

  @override
  String get profileSignOutSyncFailed =>
      'Could not sync all changes. Resolve pending items or try again.';

  @override
  String get dbRecoveryTitle => 'Local Database Unavailable';

  @override
  String get dbRecoveryBody =>
      'Your encrypted local database could not be opened. Unsynced clinical records may still be stored on this device. Retry first before resetting local data.';

  @override
  String get dbRecoveryResetButton => 'Reset Local Data';

  @override
  String get dbRecoveryRetryFailed =>
      'Still unable to open the local database. Please try again or reset local data.';

  @override
  String get dbRecoveryConfirmTitle => 'Reset Local Data?';

  @override
  String get dbRecoveryConfirmBody =>
      'This will permanently delete the local encrypted database and any unsynced Sync Outbox records on this device, then re-sync from the server.';

  @override
  String get dbRecoveryConfirmAction => 'Reset and Re-Sync';

  @override
  String get dbRecoveryResetFailed =>
      'Could not reset the local database. Please try again.';

  @override
  String get shellDbResetNoticeTitle => 'Local data was reset';

  @override
  String get shellDbResetNoticeBody =>
      'Your workspace is being rebuilt from the server. Any previously unsynced changes were cleared.';

  @override
  String connectivitySyncIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sync incomplete — $count changes still pending',
      one: 'Sync incomplete — 1 change still pending',
    );
    return '$_temp0';
  }

  @override
  String get syncOutboxRetryItem => 'Retry';
}
