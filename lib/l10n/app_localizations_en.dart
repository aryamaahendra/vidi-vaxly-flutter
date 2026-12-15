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
}
