import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'AlDol – Aplikasi Imunisasi Dolo'**
  String get appTitle;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navScanner.
  ///
  /// In en, this message translates to:
  /// **'Scanner'**
  String get navScanner;

  /// No description provided for @navChildren.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get navChildren;

  /// No description provided for @navOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get navOverdue;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @shellVisitAlreadyCommitted.
  ///
  /// In en, this message translates to:
  /// **'Visit Already Committed'**
  String get shellVisitAlreadyCommitted;

  /// No description provided for @shellSyncConflictsBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sync conflict requires review} other{{count} sync conflicts require review}}'**
  String shellSyncConflictsBanner(int count);

  /// No description provided for @shellSyncConflictsReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get shellSyncConflictsReview;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get commonSignOut;

  /// No description provided for @commonLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get commonLanguage;

  /// No description provided for @commonViewAll.
  ///
  /// In en, this message translates to:
  /// **'See All'**
  String get commonViewAll;

  /// No description provided for @commonClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get commonClearFilters;

  /// No description provided for @commonClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get commonClearSearch;

  /// No description provided for @cannotRecordVisitNoFacilities.
  ///
  /// In en, this message translates to:
  /// **'Cannot record visit: staff account has 0 assigned facilities.'**
  String get cannotRecordVisitNoFacilities;

  /// No description provided for @splashConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection Failed'**
  String get splashConnectionFailed;

  /// No description provided for @splashVerifyingSession.
  ///
  /// In en, this message translates to:
  /// **'Verifying clinical session…'**
  String get splashVerifyingSession;

  /// No description provided for @outboxCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not verify unsynced records. Try again before signing out.'**
  String get outboxCheckFailed;

  /// No description provided for @outboxCleanupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not clear local data. Try again.'**
  String get outboxCleanupFailed;

  /// No description provided for @outboxUnsyncedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsynced Records'**
  String get outboxUnsyncedTitle;

  /// No description provided for @outboxSplashDiscardPrompt.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You have 1 unsynced record in the Sync Outbox. Signing out now will permanently discard it.} other{You have {count} unsynced records in the Sync Outbox. Signing out now will permanently discard them.}}'**
  String outboxSplashDiscardPrompt(int count);

  /// No description provided for @outboxDiscardAndSignOut.
  ///
  /// In en, this message translates to:
  /// **'Discard {count} & Sign Out'**
  String outboxDiscardAndSignOut(int count);

  /// No description provided for @outboxProfileDiscardPrompt.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You have 1 unsynced record in the Sync Outbox. Sync before signing out, or discard it to sign out now.} other{You have {count} unsynced records in the Sync Outbox. Sync before signing out, or discard them to sign out now.}}'**
  String outboxProfileDiscardPrompt(int count);

  /// No description provided for @outboxSyncFirst.
  ///
  /// In en, this message translates to:
  /// **'Sync First'**
  String get outboxSyncFirst;

  /// No description provided for @loginWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back,\nClinician.'**
  String get loginWelcomeTitle;

  /// No description provided for @loginMetaNetworkLabel.
  ///
  /// In en, this message translates to:
  /// **'NETWORK'**
  String get loginMetaNetworkLabel;

  /// No description provided for @loginMetaAccessLabel.
  ///
  /// In en, this message translates to:
  /// **'ACCESS'**
  String get loginMetaAccessLabel;

  /// No description provided for @loginMetaAccessValue.
  ///
  /// In en, this message translates to:
  /// **'STAFF ONLY'**
  String get loginMetaAccessValue;

  /// No description provided for @loginEditorialSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Access assigned Posyandu caseloads, digital KMS growth records, and immunization schedules.'**
  String get loginEditorialSubtitle;

  /// No description provided for @loginFeatureCaseloadsTitle.
  ///
  /// In en, this message translates to:
  /// **'Catchment Caseloads'**
  String get loginFeatureCaseloadsTitle;

  /// No description provided for @loginFeatureCaseloadsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track due & overdue child immunizations.'**
  String get loginFeatureCaseloadsSubtitle;

  /// No description provided for @loginFeatureKmsTitle.
  ///
  /// In en, this message translates to:
  /// **'Digital KMS Charts'**
  String get loginFeatureKmsTitle;

  /// No description provided for @loginFeatureKmsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record visits, weights, and growth milestones.'**
  String get loginFeatureKmsSubtitle;

  /// No description provided for @loginFeatureQrTitle.
  ///
  /// In en, this message translates to:
  /// **'Instant QR Triage'**
  String get loginFeatureQrTitle;

  /// No description provided for @loginFeatureQrSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan child cards directly at the clinic desk.'**
  String get loginFeatureQrSubtitle;

  /// No description provided for @loginFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Sign In'**
  String get loginFormTitle;

  /// No description provided for @loginFormSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your district-issued staff email and password.'**
  String get loginFormSubtitle;

  /// No description provided for @loginEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get loginEmailLabel;

  /// No description provided for @loginPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get loginPasswordLabel;

  /// No description provided for @loginSignInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get loginSignInButton;

  /// No description provided for @loginDemoModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo Mode Active'**
  String get loginDemoModeTitle;

  /// No description provided for @loginDemoModeMessage.
  ///
  /// In en, this message translates to:
  /// **'Mock authentication is enabled.\nDefault: kader.dolo@aldol.local'**
  String get loginDemoModeMessage;

  /// No description provided for @loginAuthorizedOnly.
  ///
  /// In en, this message translates to:
  /// **'Authorized district & Posyandu personnel only.'**
  String get loginAuthorizedOnly;

  /// No description provided for @loginCrossUserTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsynced Records From Another Account'**
  String get loginCrossUserTitle;

  /// No description provided for @loginCrossUserMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Another Staff account has 1 unsynced record in the Sync Outbox. Sign in as the original user to sync them, or discard it to continue as {email}.} other{Another Staff account has {count} unsynced records in the Sync Outbox. Sign in as the original user to sync them, or discard them to continue as {email}.}}'**
  String loginCrossUserMessage(int count, String email);

  /// No description provided for @loginCrossUserDiscardContinue.
  ///
  /// In en, this message translates to:
  /// **'Discard {count} & Continue'**
  String loginCrossUserDiscardContinue(int count);

  /// No description provided for @validatorEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get validatorEmailRequired;

  /// No description provided for @validatorEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get validatorEmailInvalid;

  /// No description provided for @validatorPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password'**
  String get validatorPasswordRequired;

  /// No description provided for @validatorPasswordMinLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least {minLength} characters'**
  String validatorPasswordMinLength(int minLength);

  /// No description provided for @validatorRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get validatorRequired;

  /// No description provided for @validatorFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'{fieldName} is required'**
  String validatorFieldRequired(String fieldName);

  /// No description provided for @validatorNikInvalid.
  ///
  /// In en, this message translates to:
  /// **'NIK must be 16 digits'**
  String get validatorNikInvalid;

  /// No description provided for @validatorPositiveNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid positive number'**
  String get validatorPositiveNumber;

  /// No description provided for @profileFacilitiesCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Facilities'**
  String get profileFacilitiesCountLabel;

  /// No description provided for @profileRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get profileRoleLabel;

  /// No description provided for @profileThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get profileThemeLabel;

  /// No description provided for @profileSwitchToLightTheme.
  ///
  /// In en, this message translates to:
  /// **'Switch to Sage Botanical light theme'**
  String get profileSwitchToLightTheme;

  /// No description provided for @profileSwitchToDarkTheme.
  ///
  /// In en, this message translates to:
  /// **'Switch to Obsidian Violet dark theme'**
  String get profileSwitchToDarkTheme;

  /// No description provided for @profileAssignedFacilitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Assigned Facilities'**
  String get profileAssignedFacilitiesTitle;

  /// No description provided for @profileFacilityUnitCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unit} other{{count} units}}'**
  String profileFacilityUnitCount(int count);

  /// No description provided for @profileNoFacilitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'No Assigned Facilities'**
  String get profileNoFacilitiesTitle;

  /// No description provided for @profileNoFacilitiesMessage.
  ///
  /// In en, this message translates to:
  /// **'No facilities assigned yet. Please contact an administrator to assign a Posyandu or Puskesmas.'**
  String get profileNoFacilitiesMessage;

  /// No description provided for @facilityStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get facilityStatusActive;

  /// No description provided for @facilityStatusInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get facilityStatusInactive;

  /// No description provided for @errorAmbiguousWriteTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond. Retry now or save to the Sync Outbox to avoid creating a duplicate.'**
  String get errorAmbiguousWriteTimeout;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'Please check the entered information and try again.'**
  String get errorValidation;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'The requested record could not be found.'**
  String get errorNotFound;

  /// No description provided for @errorConflict.
  ///
  /// In en, this message translates to:
  /// **'This record conflicts with existing data.'**
  String get errorConflict;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired or your credentials are invalid. Please sign in again.'**
  String get errorUnauthorized;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to perform this action.'**
  String get errorForbidden;

  /// No description provided for @errorInternal.
  ///
  /// In en, this message translates to:
  /// **'A server error occurred. Please try again later.'**
  String get errorInternal;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please check your network and try again.'**
  String get errorNetwork;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @dateMonthJanShort.
  ///
  /// In en, this message translates to:
  /// **'Jan'**
  String get dateMonthJanShort;

  /// No description provided for @dateMonthFebShort.
  ///
  /// In en, this message translates to:
  /// **'Feb'**
  String get dateMonthFebShort;

  /// No description provided for @dateMonthMarShort.
  ///
  /// In en, this message translates to:
  /// **'Mar'**
  String get dateMonthMarShort;

  /// No description provided for @dateMonthAprShort.
  ///
  /// In en, this message translates to:
  /// **'Apr'**
  String get dateMonthAprShort;

  /// No description provided for @dateMonthMayShort.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get dateMonthMayShort;

  /// No description provided for @dateMonthJunShort.
  ///
  /// In en, this message translates to:
  /// **'Jun'**
  String get dateMonthJunShort;

  /// No description provided for @dateMonthJulShort.
  ///
  /// In en, this message translates to:
  /// **'Jul'**
  String get dateMonthJulShort;

  /// No description provided for @dateMonthAugShort.
  ///
  /// In en, this message translates to:
  /// **'Aug'**
  String get dateMonthAugShort;

  /// No description provided for @dateMonthSepShort.
  ///
  /// In en, this message translates to:
  /// **'Sep'**
  String get dateMonthSepShort;

  /// No description provided for @dateMonthOctShort.
  ///
  /// In en, this message translates to:
  /// **'Oct'**
  String get dateMonthOctShort;

  /// No description provided for @dateMonthNovShort.
  ///
  /// In en, this message translates to:
  /// **'Nov'**
  String get dateMonthNovShort;

  /// No description provided for @dateMonthDecShort.
  ///
  /// In en, this message translates to:
  /// **'Dec'**
  String get dateMonthDecShort;

  /// No description provided for @ageMonthsShort.
  ///
  /// In en, this message translates to:
  /// **'{months} mo'**
  String ageMonthsShort(int months);

  /// No description provided for @ageYearsShort.
  ///
  /// In en, this message translates to:
  /// **'{years} yr'**
  String ageYearsShort(int years);

  /// No description provided for @ageYearsMonthsShort.
  ///
  /// In en, this message translates to:
  /// **'{years} yr {months} mo'**
  String ageYearsMonthsShort(int years, int months);

  /// No description provided for @ageMonthsFull.
  ///
  /// In en, this message translates to:
  /// **'{months, plural, =1{1 month} other{{months} months}}'**
  String ageMonthsFull(int months);

  /// No description provided for @ageYearsFull.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, =1{1 year} other{{years} years}}'**
  String ageYearsFull(int years);

  /// No description provided for @ageYearsMonthsFull.
  ///
  /// In en, this message translates to:
  /// **'{yearsLabel} {monthsLabel}'**
  String ageYearsMonthsFull(String yearsLabel, String monthsLabel);

  /// No description provided for @overdueDaysDuration.
  ///
  /// In en, this message translates to:
  /// **'{days}d overdue'**
  String overdueDaysDuration(int days);

  /// No description provided for @overdueDaysShort.
  ///
  /// In en, this message translates to:
  /// **'{days}d'**
  String overdueDaysShort(int days);

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'ADMIN'**
  String get roleAdmin;

  /// No description provided for @roleStaff.
  ///
  /// In en, this message translates to:
  /// **'STAFF'**
  String get roleStaff;

  /// No description provided for @roleGuardian.
  ///
  /// In en, this message translates to:
  /// **'Guardian'**
  String get roleGuardian;

  /// No description provided for @userStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get userStatusActive;

  /// No description provided for @userStatusInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get userStatusInactive;

  /// No description provided for @userStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get userStatusSuspended;

  /// No description provided for @facilityTypePosyandu.
  ///
  /// In en, this message translates to:
  /// **'Posyandu'**
  String get facilityTypePosyandu;

  /// No description provided for @facilityTypePuskesmas.
  ///
  /// In en, this message translates to:
  /// **'Puskesmas'**
  String get facilityTypePuskesmas;

  /// No description provided for @visitStatusCommitted.
  ///
  /// In en, this message translates to:
  /// **'COMMITTED'**
  String get visitStatusCommitted;

  /// No description provided for @visitStatusUncommitted.
  ///
  /// In en, this message translates to:
  /// **'UNCOMMITTED'**
  String get visitStatusUncommitted;

  /// No description provided for @visitStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'DRAFT'**
  String get visitStatusDraft;

  /// No description provided for @immunizationStatusUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to Date'**
  String get immunizationStatusUpToDate;

  /// No description provided for @immunizationStatusCompleteForAge.
  ///
  /// In en, this message translates to:
  /// **'Complete for Age'**
  String get immunizationStatusCompleteForAge;

  /// No description provided for @immunizationStatusCompleteShort.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get immunizationStatusCompleteShort;

  /// No description provided for @immunizationStatusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get immunizationStatusOverdue;

  /// No description provided for @immunizationStatusDueSoon.
  ///
  /// In en, this message translates to:
  /// **'Due Soon'**
  String get immunizationStatusDueSoon;

  /// No description provided for @immunizationStatusDueOnDate.
  ///
  /// In en, this message translates to:
  /// **'Due On Date'**
  String get immunizationStatusDueOnDate;

  /// No description provided for @immunizationStatusNotYetDue.
  ///
  /// In en, this message translates to:
  /// **'Not Yet Due'**
  String get immunizationStatusNotYetDue;

  /// No description provided for @immunizationStatusAdministered.
  ///
  /// In en, this message translates to:
  /// **'Administered'**
  String get immunizationStatusAdministered;

  /// No description provided for @immunizationStatusOffSchedule.
  ///
  /// In en, this message translates to:
  /// **'Off Schedule'**
  String get immunizationStatusOffSchedule;

  /// No description provided for @scheduleStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get scheduleStatusAll;

  /// No description provided for @scheduleStatusToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get scheduleStatusToday;

  /// No description provided for @scheduleStatusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get scheduleStatusUpcoming;

  /// No description provided for @scheduleStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get scheduleStatusCompleted;

  /// No description provided for @eligibleChildStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get eligibleChildStatusPending;

  /// No description provided for @eligibleChildStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get eligibleChildStatusPartial;

  /// No description provided for @eligibleChildStatusServed.
  ///
  /// In en, this message translates to:
  /// **'Served'**
  String get eligibleChildStatusServed;

  /// No description provided for @relationshipMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get relationshipMother;

  /// No description provided for @relationshipFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get relationshipFather;

  /// No description provided for @relationshipGuardian.
  ///
  /// In en, this message translates to:
  /// **'Guardian'**
  String get relationshipGuardian;

  /// No description provided for @relationshipGrandmother.
  ///
  /// In en, this message translates to:
  /// **'Grandmother'**
  String get relationshipGrandmother;

  /// No description provided for @relationshipGrandfather.
  ///
  /// In en, this message translates to:
  /// **'Grandfather'**
  String get relationshipGrandfather;

  /// No description provided for @sexMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get sexMale;

  /// No description provided for @sexFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get sexFemale;

  /// No description provided for @sexMaleShort.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get sexMaleShort;

  /// No description provided for @sexFemaleShort.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get sexFemaleShort;

  /// No description provided for @wilayahLevelProvinsi.
  ///
  /// In en, this message translates to:
  /// **'Province'**
  String get wilayahLevelProvinsi;

  /// No description provided for @wilayahLevelKabupatenKota.
  ///
  /// In en, this message translates to:
  /// **'Regency / City'**
  String get wilayahLevelKabupatenKota;

  /// No description provided for @wilayahLevelKecamatan.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get wilayahLevelKecamatan;

  /// No description provided for @wilayahLevelDesaKelurahan.
  ///
  /// In en, this message translates to:
  /// **'Village / Ward'**
  String get wilayahLevelDesaKelurahan;

  /// No description provided for @overdueRangeUnder1Month.
  ///
  /// In en, this message translates to:
  /// **'Under 1 month'**
  String get overdueRangeUnder1Month;

  /// No description provided for @overdueRange1To3Months.
  ///
  /// In en, this message translates to:
  /// **'1–3 months'**
  String get overdueRange1To3Months;

  /// No description provided for @overdueRangeOver3Months.
  ///
  /// In en, this message translates to:
  /// **'Over 3 months'**
  String get overdueRangeOver3Months;

  /// No description provided for @walkInLabel.
  ///
  /// In en, this message translates to:
  /// **'Walk-in'**
  String get walkInLabel;

  /// No description provided for @statusBadgeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Status: {label}'**
  String statusBadgeSemantics(String label);

  /// No description provided for @childCardProvisionalSync.
  ///
  /// In en, this message translates to:
  /// **'Provisional · Pending Sync'**
  String get childCardProvisionalSync;

  /// No description provided for @childCardAgeAndSex.
  ///
  /// In en, this message translates to:
  /// **'Age & Sex'**
  String get childCardAgeAndSex;

  /// No description provided for @childCardDoses.
  ///
  /// In en, this message translates to:
  /// **'Doses'**
  String get childCardDoses;

  /// No description provided for @childCardSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get childCardSeries;

  /// No description provided for @childCardWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get childCardWeight;

  /// No description provided for @childCardNoGuardian.
  ///
  /// In en, this message translates to:
  /// **'No guardian'**
  String get childCardNoGuardian;

  /// No description provided for @childCardNoVisits.
  ///
  /// In en, this message translates to:
  /// **'No visits'**
  String get childCardNoVisits;

  /// No description provided for @overdueCardDosesLabel.
  ///
  /// In en, this message translates to:
  /// **'Overdue doses: '**
  String get overdueCardDosesLabel;

  /// No description provided for @overdueCardRecordVisit.
  ///
  /// In en, this message translates to:
  /// **'Record Visit'**
  String get overdueCardRecordVisit;

  /// No description provided for @overdueCardChildDetail.
  ///
  /// In en, this message translates to:
  /// **'Child Detail'**
  String get overdueCardChildDetail;

  /// No description provided for @overdueCardCopiedPhone.
  ///
  /// In en, this message translates to:
  /// **'Copied {phone}'**
  String overdueCardCopiedPhone(String phone);

  /// No description provided for @overdueCardCopyPhoneSemantics.
  ///
  /// In en, this message translates to:
  /// **'Copy {phone}'**
  String overdueCardCopyPhoneSemantics(String phone);

  /// No description provided for @wilayahSelectProvince.
  ///
  /// In en, this message translates to:
  /// **'Select province'**
  String get wilayahSelectProvince;

  /// No description provided for @wilayahSelectKabupatenKota.
  ///
  /// In en, this message translates to:
  /// **'Select regency or city'**
  String get wilayahSelectKabupatenKota;

  /// No description provided for @wilayahSelectKecamatan.
  ///
  /// In en, this message translates to:
  /// **'Select district'**
  String get wilayahSelectKecamatan;

  /// No description provided for @wilayahVillageRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Village / Ward (Required)'**
  String get wilayahVillageRequiredLabel;

  /// No description provided for @wilayahSelectDesaKelurahan.
  ///
  /// In en, this message translates to:
  /// **'Select a village or ward'**
  String get wilayahSelectDesaKelurahan;

  /// No description provided for @wilayahLoadingOptions.
  ///
  /// In en, this message translates to:
  /// **'Loading options…'**
  String get wilayahLoadingOptions;

  /// No description provided for @wilayahEmptyOptions.
  ///
  /// In en, this message translates to:
  /// **'No options available'**
  String get wilayahEmptyOptions;

  /// No description provided for @paginationTotalItems.
  ///
  /// In en, this message translates to:
  /// **'{count} total'**
  String paginationTotalItems(int count);

  /// No description provided for @paginationPreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get paginationPreviousPage;

  /// No description provided for @paginationNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get paginationNextPage;

  /// No description provided for @paginationPerPage.
  ///
  /// In en, this message translates to:
  /// **'{size} / page'**
  String paginationPerPage(int size);

  /// No description provided for @timeoutDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection Timed Out'**
  String get timeoutDialogTitle;

  /// No description provided for @timeoutDialogSaveToOutbox.
  ///
  /// In en, this message translates to:
  /// **'Save to Sync Outbox'**
  String get timeoutDialogSaveToOutbox;

  /// No description provided for @datePickerClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get datePickerClearDate;

  /// No description provided for @homeUserGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String homeUserGreeting(String name);

  /// No description provided for @homeRefreshDashboardTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh Dashboard'**
  String get homeRefreshDashboardTooltip;

  /// No description provided for @homeDefaultStaffName.
  ///
  /// In en, this message translates to:
  /// **'Field Staff'**
  String get homeDefaultStaffName;

  /// No description provided for @homeRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get homeRoleAdmin;

  /// No description provided for @homeRoleStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get homeRoleStaff;

  /// No description provided for @homeRoleGuardian.
  ///
  /// In en, this message translates to:
  /// **'Guardian'**
  String get homeRoleGuardian;

  /// No description provided for @homeNoFacilityAssigned.
  ///
  /// In en, this message translates to:
  /// **'No facility assigned'**
  String get homeNoFacilityAssigned;

  /// No description provided for @homeFacilitiesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Facility} other{{count} Facilities}}'**
  String homeFacilitiesCount(int count);

  /// No description provided for @homeNoFacilitiesMessage.
  ///
  /// In en, this message translates to:
  /// **'No assigned facilities. Please contact an administrator to assign a facility to your account.'**
  String get homeNoFacilitiesMessage;

  /// No description provided for @homeKpiTotalChildren.
  ///
  /// In en, this message translates to:
  /// **'Total Children'**
  String get homeKpiTotalChildren;

  /// No description provided for @homeKpiOverdueChildren.
  ///
  /// In en, this message translates to:
  /// **'Overdue Children'**
  String get homeKpiOverdueChildren;

  /// No description provided for @homeKpiAssignedFacilities.
  ///
  /// In en, this message translates to:
  /// **'Assigned Facilities'**
  String get homeKpiAssignedFacilities;

  /// No description provided for @homeQuickActionScan.
  ///
  /// In en, this message translates to:
  /// **'Scan KMS Card'**
  String get homeQuickActionScan;

  /// No description provided for @homeQuickActionScanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'QR / manual lookup'**
  String get homeQuickActionScanSubtitle;

  /// No description provided for @homeQuickActionRegisterChild.
  ///
  /// In en, this message translates to:
  /// **'Register Child'**
  String get homeQuickActionRegisterChild;

  /// No description provided for @homeQuickActionRegisterChildSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add new record'**
  String get homeQuickActionRegisterChildSubtitle;

  /// No description provided for @homeQuickActionSchedulesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming sessions'**
  String get homeQuickActionSchedulesSubtitle;

  /// No description provided for @homeQuickActionOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue Follow-up'**
  String get homeQuickActionOverdue;

  /// No description provided for @homeQuickActionOverdueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Priority visits'**
  String get homeQuickActionOverdueSubtitle;

  /// No description provided for @homeSyncErrorBadge.
  ///
  /// In en, this message translates to:
  /// **'SYNC ERROR'**
  String get homeSyncErrorBadge;

  /// No description provided for @homeErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load field dashboard'**
  String get homeErrorTitle;

  /// No description provided for @homeErrorHint.
  ///
  /// In en, this message translates to:
  /// **'Check connection and retry.'**
  String get homeErrorHint;

  /// No description provided for @homeRecentChildrenTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Children'**
  String get homeRecentChildrenTitle;

  /// No description provided for @homeRecentChildrenEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Children Registered'**
  String get homeRecentChildrenEmptyTitle;

  /// No description provided for @homeRecentChildrenEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Register Child\" to enroll children into the vaccination program.'**
  String get homeRecentChildrenEmptyMessage;

  /// No description provided for @homeChildSeries.
  ///
  /// In en, this message translates to:
  /// **'Vaccine series'**
  String get homeChildSeries;

  /// No description provided for @homeChildMeasuredOn.
  ///
  /// In en, this message translates to:
  /// **'Measured on'**
  String get homeChildMeasuredOn;

  /// No description provided for @homeChildLastVisit.
  ///
  /// In en, this message translates to:
  /// **'Last visit'**
  String get homeChildLastVisit;

  /// No description provided for @homeOverdueDetails.
  ///
  /// In en, this message translates to:
  /// **'Overdue details'**
  String get homeOverdueDetails;

  /// No description provided for @homeGuardianParent.
  ///
  /// In en, this message translates to:
  /// **'Guardian/Parent'**
  String get homeGuardianParent;

  /// No description provided for @homeMissedDoses.
  ///
  /// In en, this message translates to:
  /// **'Missed doses'**
  String get homeMissedDoses;

  /// No description provided for @homeMoreDoses.
  ///
  /// In en, this message translates to:
  /// **'+{count} more doses'**
  String homeMoreDoses(int count);

  /// No description provided for @homeChildInfo.
  ///
  /// In en, this message translates to:
  /// **'Child information'**
  String get homeChildInfo;

  /// No description provided for @homeClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get homeClose;

  /// No description provided for @homeTopOverdueTitle.
  ///
  /// In en, this message translates to:
  /// **'Overdue Vaccines'**
  String get homeTopOverdueTitle;

  /// No description provided for @homeTopOverdueEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'All Immunizations Up to Date!'**
  String get homeTopOverdueEmptyTitle;

  /// No description provided for @homeTopOverdueEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No children in your catchment area are currently overdue for vaccinations.'**
  String get homeTopOverdueEmptyMessage;

  /// No description provided for @homeUpcomingSchedulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Posyandu Schedules'**
  String get homeUpcomingSchedulesTitle;

  /// No description provided for @homeUpcomingSchedulesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Upcoming Schedules'**
  String get homeUpcomingSchedulesEmptyTitle;

  /// No description provided for @homeUpcomingSchedulesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No active or planned Posyandu sessions scheduled.'**
  String get homeUpcomingSchedulesEmptyMessage;

  /// No description provided for @homeUpcomingSchedulesErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load schedules'**
  String get homeUpcomingSchedulesErrorTitle;

  /// No description provided for @homeSchedulesEmptyDayMessage.
  ///
  /// In en, this message translates to:
  /// **'No Posyandu schedules on {date}'**
  String homeSchedulesEmptyDayMessage(String date);

  /// No description provided for @homeSchedulesJumpToNext.
  ///
  /// In en, this message translates to:
  /// **'Next schedule ({date})'**
  String homeSchedulesJumpToNext(String date);

  /// No description provided for @homeScheduleEligibleAndDoses.
  ///
  /// In en, this message translates to:
  /// **'{eligibleCount} eligible children • {dosesCount} doses'**
  String homeScheduleEligibleAndDoses(int eligibleCount, int dosesCount);

  /// No description provided for @connectivitySwitchOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to Offline Mode?'**
  String get connectivitySwitchOfflineTitle;

  /// No description provided for @connectivitySwitchOfflineMessage.
  ///
  /// In en, this message translates to:
  /// **'Automatic syncing will pause, and new visits or changes will be saved locally on this device until you go back online.'**
  String get connectivitySwitchOfflineMessage;

  /// No description provided for @connectivityWorkOffline.
  ///
  /// In en, this message translates to:
  /// **'Work Offline'**
  String get connectivityWorkOffline;

  /// No description provided for @connectivityGoOnline.
  ///
  /// In en, this message translates to:
  /// **'Go Online'**
  String get connectivityGoOnline;

  /// No description provided for @connectivityOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get connectivityOnline;

  /// No description provided for @connectivityOfflineAuto.
  ///
  /// In en, this message translates to:
  /// **'Offline (No Signal)'**
  String get connectivityOfflineAuto;

  /// No description provided for @connectivityOfflineManual.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode'**
  String get connectivityOfflineManual;

  /// No description provided for @connectivityOfflineSession.
  ///
  /// In en, this message translates to:
  /// **'Offline Session'**
  String get connectivityOfflineSession;

  /// No description provided for @connectivityViewingCachedData.
  ///
  /// In en, this message translates to:
  /// **'Viewing cached data'**
  String get connectivityViewingCachedData;

  /// No description provided for @connectivityPendingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String connectivityPendingCount(int count);

  /// No description provided for @connectivityLastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced '**
  String get connectivityLastSynced;

  /// No description provided for @connectivityAllChangesSynced.
  ///
  /// In en, this message translates to:
  /// **'All changes synced'**
  String get connectivityAllChangesSynced;

  /// No description provided for @connectivityChangesSavedLocally.
  ///
  /// In en, this message translates to:
  /// **'Changes saved locally'**
  String get connectivityChangesSavedLocally;

  /// No description provided for @connectivitySyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get connectivitySyncing;

  /// No description provided for @connectivitySyncPaused.
  ///
  /// In en, this message translates to:
  /// **'Sync paused — sign in again to continue.'**
  String get connectivitySyncPaused;

  /// No description provided for @connectivitySyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed. Please try again.'**
  String get connectivitySyncFailed;

  /// No description provided for @connectivitySyncPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting to sync} other{{count} changes waiting to sync}}'**
  String connectivitySyncPending(int count);

  /// No description provided for @connectivitySyncConflictsFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 conflict requires review} other{{count} conflicts require review}}'**
  String connectivitySyncConflictsFound(int count);

  /// No description provided for @connectivitySyncUnavailableOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Go online to sync your changes.'**
  String get connectivitySyncUnavailableOffline;

  /// No description provided for @connectivitySyncComplete.
  ///
  /// In en, this message translates to:
  /// **'Sync complete.'**
  String get connectivitySyncComplete;

  /// No description provided for @connectivitySyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Now'**
  String get connectivitySyncNow;

  /// No description provided for @connectivitySyncQueue.
  ///
  /// In en, this message translates to:
  /// **'Sync & Conflicts'**
  String get connectivitySyncQueue;

  /// No description provided for @connectivitySyncQueueWithConflicts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Sync & Conflicts (1 conflict)} other{Sync & Conflicts ({count} conflicts)}}'**
  String connectivitySyncQueueWithConflicts(int count);

  /// No description provided for @connectivityOpenSyncQueue.
  ///
  /// In en, this message translates to:
  /// **'Open Sync & Conflicts queue'**
  String get connectivityOpenSyncQueue;

  /// No description provided for @connectivityOpenSyncQueueWithConflicts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Open Sync & Conflicts queue (1 conflict)} other{Open Sync & Conflicts queue ({count} conflicts)}}'**
  String connectivityOpenSyncQueueWithConflicts(int count);

  /// No description provided for @schedulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Posyandu Schedules'**
  String get schedulesTitle;

  /// No description provided for @schedulesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search facility, region, or staff...'**
  String get schedulesSearchHint;

  /// No description provided for @schedulesFilterMySchedules.
  ///
  /// In en, this message translates to:
  /// **'My Schedules'**
  String get schedulesFilterMySchedules;

  /// No description provided for @schedulesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Posyandu Schedules found'**
  String get schedulesEmptyTitle;

  /// No description provided for @schedulesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Try adjusting your search or filters.'**
  String get schedulesEmptyMessage;

  /// No description provided for @schedulesColDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date & Time'**
  String get schedulesColDateTime;

  /// No description provided for @schedulesColFacilityWilayah.
  ///
  /// In en, this message translates to:
  /// **'Facility / Region'**
  String get schedulesColFacilityWilayah;

  /// No description provided for @schedulesColStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get schedulesColStatus;

  /// No description provided for @schedulesColAssignedStaff.
  ///
  /// In en, this message translates to:
  /// **'Assigned Staff'**
  String get schedulesColAssignedStaff;

  /// No description provided for @schedulesColAttendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get schedulesColAttendance;

  /// No description provided for @schedulesAllFacilities.
  ///
  /// In en, this message translates to:
  /// **'All Facilities'**
  String get schedulesAllFacilities;

  /// No description provided for @schedulesRetryFacilities.
  ///
  /// In en, this message translates to:
  /// **'Retry facilities'**
  String get schedulesRetryFacilities;

  /// No description provided for @schedulesStaffLabel.
  ///
  /// In en, this message translates to:
  /// **'Staff: {names}'**
  String schedulesStaffLabel(String names);

  /// No description provided for @schedulesAttendanceValue.
  ///
  /// In en, this message translates to:
  /// **'Attendance: {served}/{eligible}'**
  String schedulesAttendanceValue(int served, int eligible);

  /// No description provided for @schedulesDosesValue.
  ///
  /// In en, this message translates to:
  /// **'Doses: {count}'**
  String schedulesDosesValue(int count);

  /// No description provided for @schedulesPaginationTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Total: 1 schedule} other{Total: {count} schedules}}'**
  String schedulesPaginationTotal(int count);

  /// No description provided for @schedulesPaginationPageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String schedulesPaginationPageOf(int current, int total);

  /// No description provided for @scheduleDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Posyandu Schedule Detail'**
  String get scheduleDetailTitle;

  /// No description provided for @scheduleDetailChildrenServed.
  ///
  /// In en, this message translates to:
  /// **'Children Served'**
  String get scheduleDetailChildrenServed;

  /// No description provided for @scheduleDetailTotalDoses.
  ///
  /// In en, this message translates to:
  /// **'Total Doses'**
  String get scheduleDetailTotalDoses;

  /// No description provided for @scheduleStaffConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Staff Scheduling Conflict Detected'**
  String get scheduleStaffConflictTitle;

  /// No description provided for @scheduleStaffConflictItem.
  ///
  /// In en, this message translates to:
  /// **'{staffName} is also assigned to {facilityName} ({time})'**
  String scheduleStaffConflictItem(
    String staffName,
    String facilityName,
    String time,
  );

  /// No description provided for @scheduleVaccineSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Vaccine Preparation'**
  String get scheduleVaccineSummaryTitle;

  /// No description provided for @scheduleVaccineSummaryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No vaccine dose preparation required for this session.'**
  String get scheduleVaccineSummaryEmpty;

  /// No description provided for @scheduleVaccineSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested: {count}'**
  String scheduleVaccineSuggested(int count);

  /// No description provided for @scheduleVaccinePending.
  ///
  /// In en, this message translates to:
  /// **'Pending: {count}'**
  String scheduleVaccinePending(int count);

  /// No description provided for @scheduleVaccineDone.
  ///
  /// In en, this message translates to:
  /// **'Done: {count}'**
  String scheduleVaccineDone(int count);

  /// No description provided for @scheduleVaccinePendingLabel.
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get scheduleVaccinePendingLabel;

  /// No description provided for @scheduleVaccineDoneLabel.
  ///
  /// In en, this message translates to:
  /// **'done'**
  String get scheduleVaccineDoneLabel;

  /// No description provided for @scheduleEligibleChildrenTitle.
  ///
  /// In en, this message translates to:
  /// **'Eligible List'**
  String get scheduleEligibleChildrenTitle;

  /// No description provided for @scheduleEligibleSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search child name or Medical Record ID...'**
  String get scheduleEligibleSearchHint;

  /// No description provided for @scheduleEligibleFilterButton.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get scheduleEligibleFilterButton;

  /// No description provided for @scheduleEligibleFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter Eligible List'**
  String get scheduleEligibleFilterTitle;

  /// No description provided for @scheduleEligibleFilterServiceStatus.
  ///
  /// In en, this message translates to:
  /// **'Service Status'**
  String get scheduleEligibleFilterServiceStatus;

  /// No description provided for @scheduleEligibleFilterUrgency.
  ///
  /// In en, this message translates to:
  /// **'Dose Urgency'**
  String get scheduleEligibleFilterUrgency;

  /// No description provided for @scheduleEligibleUrgencyOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get scheduleEligibleUrgencyOverdue;

  /// No description provided for @scheduleEligibleUrgencyOnSchedule.
  ///
  /// In en, this message translates to:
  /// **'On Schedule'**
  String get scheduleEligibleUrgencyOnSchedule;

  /// No description provided for @scheduleEligibleFilterAllVaccines.
  ///
  /// In en, this message translates to:
  /// **'All Vaccines'**
  String get scheduleEligibleFilterAllVaccines;

  /// No description provided for @scheduleEligibleFilterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply ({count})'**
  String scheduleEligibleFilterApply(int count);

  /// No description provided for @scheduleEligibleEmpty.
  ///
  /// In en, this message translates to:
  /// **'No eligible children rostered for this Posyandu Schedule.'**
  String get scheduleEligibleEmpty;

  /// No description provided for @scheduleEligibleEmptyFiltered.
  ///
  /// In en, this message translates to:
  /// **'No children match the active search or status filter.'**
  String get scheduleEligibleEmptyFiltered;

  /// No description provided for @scheduleEligibleColChildNameId.
  ///
  /// In en, this message translates to:
  /// **'Child Name & ID'**
  String get scheduleEligibleColChildNameId;

  /// No description provided for @scheduleEligibleColSuggestedDoses.
  ///
  /// In en, this message translates to:
  /// **'Suggested Doses'**
  String get scheduleEligibleColSuggestedDoses;

  /// No description provided for @scheduleEligibleDob.
  ///
  /// In en, this message translates to:
  /// **'DOB: {dob}'**
  String scheduleEligibleDob(String dob);

  /// No description provided for @scheduleEligibleCompactMeta.
  ///
  /// In en, this message translates to:
  /// **'Age: {age} (DOB: {dob}) • Sex: {sex}'**
  String scheduleEligibleCompactMeta(String age, String dob, String sex);

  /// No description provided for @scheduleEligibleGuardianPrefix.
  ///
  /// In en, this message translates to:
  /// **'Guardian: {info}'**
  String scheduleEligibleGuardianPrefix(String info);

  /// No description provided for @scheduleDoseDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get scheduleDoseDone;

  /// No description provided for @scheduleDoseDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due Today'**
  String get scheduleDoseDueToday;

  /// No description provided for @scheduleDoseDueTooltip.
  ///
  /// In en, this message translates to:
  /// **'Due: {date}'**
  String scheduleDoseDueTooltip(String date);

  /// No description provided for @scheduleDoseAdministeredTooltip.
  ///
  /// In en, this message translates to:
  /// **'Administered: {date}'**
  String scheduleDoseAdministeredTooltip(String date);

  /// No description provided for @scheduleSessionDate.
  ///
  /// In en, this message translates to:
  /// **'Session Date'**
  String get scheduleSessionDate;

  /// No description provided for @scheduleLastMeasurement.
  ///
  /// In en, this message translates to:
  /// **'Last Measurement'**
  String get scheduleLastMeasurement;

  /// No description provided for @scheduleDoseEarly.
  ///
  /// In en, this message translates to:
  /// **'Early'**
  String get scheduleDoseEarly;

  /// No description provided for @scheduleDoseDaysAhead.
  ///
  /// In en, this message translates to:
  /// **'in {days}d'**
  String scheduleDoseDaysAhead(int days);

  /// No description provided for @overdueTitle.
  ///
  /// In en, this message translates to:
  /// **'Overdue Outreach'**
  String get overdueTitle;

  /// No description provided for @overdueTotalCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Overdue'**
  String overdueTotalCount(int count);

  /// No description provided for @overdueNoFacilitiesMessage.
  ///
  /// In en, this message translates to:
  /// **'Your staff account has 0 assigned facilities. Visit recording is currently restricted.'**
  String get overdueNoFacilitiesMessage;

  /// No description provided for @overdueSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search child name or MRID...'**
  String get overdueSearchHint;

  /// No description provided for @overdueToggleFiltersTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle outreach filters'**
  String get overdueToggleFiltersTooltip;

  /// No description provided for @overdueRangeShortUnder1Month.
  ///
  /// In en, this message translates to:
  /// **'< 1 Mo'**
  String get overdueRangeShortUnder1Month;

  /// No description provided for @overdueRangeShort1To3Months.
  ///
  /// In en, this message translates to:
  /// **'1–3 Mo'**
  String get overdueRangeShort1To3Months;

  /// No description provided for @overdueRangeShortOver3Months.
  ///
  /// In en, this message translates to:
  /// **'> 3 Mo'**
  String get overdueRangeShortOver3Months;

  /// No description provided for @overdueFilterSex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get overdueFilterSex;

  /// No description provided for @overdueFilterVaccine.
  ///
  /// In en, this message translates to:
  /// **'Vaccine'**
  String get overdueFilterVaccine;

  /// No description provided for @overdueFilterAllVaccines.
  ///
  /// In en, this message translates to:
  /// **'All Vaccines'**
  String get overdueFilterAllVaccines;

  /// No description provided for @overdueFilterFacility.
  ///
  /// In en, this message translates to:
  /// **'Facility'**
  String get overdueFilterFacility;

  /// No description provided for @overdueFilterAllAssigned.
  ///
  /// In en, this message translates to:
  /// **'All Assigned'**
  String get overdueFilterAllAssigned;

  /// No description provided for @overdueFilterEvaluationDate.
  ///
  /// In en, this message translates to:
  /// **'Evaluation Date'**
  String get overdueFilterEvaluationDate;

  /// No description provided for @overdueFilterWilayah.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get overdueFilterWilayah;

  /// No description provided for @overdueColChildNameMrid.
  ///
  /// In en, this message translates to:
  /// **'Child Name / MRID'**
  String get overdueColChildNameMrid;

  /// No description provided for @overdueColAgeSex.
  ///
  /// In en, this message translates to:
  /// **'Age / Sex'**
  String get overdueColAgeSex;

  /// No description provided for @overdueColWilayahFacility.
  ///
  /// In en, this message translates to:
  /// **'Region / Facility'**
  String get overdueColWilayahFacility;

  /// No description provided for @overdueColOverdueDoses.
  ///
  /// In en, this message translates to:
  /// **'Overdue Doses'**
  String get overdueColOverdueDoses;

  /// No description provided for @overdueColPrimaryGuardian.
  ///
  /// In en, this message translates to:
  /// **'Primary Guardian'**
  String get overdueColPrimaryGuardian;

  /// No description provided for @overdueColAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get overdueColAction;

  /// No description provided for @overdueEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'No matches for active filters'**
  String get overdueEmptyFilteredTitle;

  /// No description provided for @overdueEmptyFilteredMessage.
  ///
  /// In en, this message translates to:
  /// **'Clear or broaden your outreach filters to view overdue children.'**
  String get overdueEmptyFilteredMessage;

  /// No description provided for @overdueEmptyInScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'No overdue children in scope'**
  String get overdueEmptyInScopeTitle;

  /// No description provided for @overdueEmptyInScopeMessage.
  ///
  /// In en, this message translates to:
  /// **'All children in your scope are up to date.'**
  String get overdueEmptyInScopeMessage;

  /// No description provided for @overdueErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load overdue roster'**
  String get overdueErrorTitle;

  /// No description provided for @childrenSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name, NIK, or MRID...'**
  String get childrenSearchHint;

  /// No description provided for @childrenToggleFilters.
  ///
  /// In en, this message translates to:
  /// **'Toggle filters'**
  String get childrenToggleFilters;

  /// No description provided for @childrenShowingCount.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total} children'**
  String childrenShowingCount(int shown, int total);

  /// No description provided for @childrenColNameMrid.
  ///
  /// In en, this message translates to:
  /// **'Child Name / MRID'**
  String get childrenColNameMrid;

  /// No description provided for @childrenColDobAge.
  ///
  /// In en, this message translates to:
  /// **'DOB / Age'**
  String get childrenColDobAge;

  /// No description provided for @childrenColSex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get childrenColSex;

  /// No description provided for @childrenColWilayah.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get childrenColWilayah;

  /// No description provided for @childrenColPrimaryGuardian.
  ///
  /// In en, this message translates to:
  /// **'Primary Guardian'**
  String get childrenColPrimaryGuardian;

  /// No description provided for @childrenColGrowthVisit.
  ///
  /// In en, this message translates to:
  /// **'Growth / Visit'**
  String get childrenColGrowthVisit;

  /// No description provided for @childrenColStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get childrenColStatus;

  /// No description provided for @childrenErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load children roster'**
  String get childrenErrorTitle;

  /// No description provided for @childrenEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No children found'**
  String get childrenEmptyTitle;

  /// No description provided for @childrenEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Adjust active filters or register a new child.'**
  String get childrenEmptyMessage;

  /// No description provided for @childrenRowVisitPrefix.
  ///
  /// In en, this message translates to:
  /// **'Visit: {date}'**
  String childrenRowVisitPrefix(String date);

  /// No description provided for @childrenFacilityLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load facilities'**
  String get childrenFacilityLoadError;

  /// No description provided for @childrenFacilityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No facilities assigned'**
  String get childrenFacilityEmpty;

  /// No description provided for @childrenFacilitySelectedFallback.
  ///
  /// In en, this message translates to:
  /// **'Selected facility ({id})'**
  String childrenFacilitySelectedFallback(String id);

  /// No description provided for @childDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Child Clinical Detail'**
  String get childDetailTitle;

  /// No description provided for @childDetailNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Child Not Found'**
  String get childDetailNotFoundTitle;

  /// No description provided for @childDetailErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load child clinical profile'**
  String get childDetailErrorTitle;

  /// No description provided for @childDetailBackToRoster.
  ///
  /// In en, this message translates to:
  /// **'Back to Roster'**
  String get childDetailBackToRoster;

  /// No description provided for @childDetailBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get childDetailBack;

  /// No description provided for @childDetailEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get childDetailEdit;

  /// No description provided for @childDetailEditSemantics.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String childDetailEditSemantics(String name);

  /// No description provided for @childDetailVisit.
  ///
  /// In en, this message translates to:
  /// **'Visit'**
  String get childDetailVisit;

  /// No description provided for @childDetailRecordVisitSemantics.
  ///
  /// In en, this message translates to:
  /// **'Record visit for {name}'**
  String childDetailRecordVisitSemantics(String name);

  /// No description provided for @childDetailContraindications.
  ///
  /// In en, this message translates to:
  /// **'Clinical Contraindications'**
  String get childDetailContraindications;

  /// No description provided for @childDetailSpecialCare.
  ///
  /// In en, this message translates to:
  /// **'Special Care / Disability'**
  String get childDetailSpecialCare;

  /// No description provided for @childDetailFacilitiesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading assigned facilities…'**
  String get childDetailFacilitiesLoading;

  /// No description provided for @childDetailFacilitiesError.
  ///
  /// In en, this message translates to:
  /// **'Could not verify assigned facilities. Please retry.'**
  String get childDetailFacilitiesError;

  /// No description provided for @childDemoDateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get childDemoDateOfBirth;

  /// No description provided for @childDemoSexBloodType.
  ///
  /// In en, this message translates to:
  /// **'Sex & Blood Type'**
  String get childDemoSexBloodType;

  /// No description provided for @childDemoDomicileWilayah.
  ///
  /// In en, this message translates to:
  /// **'Domicile Region'**
  String get childDemoDomicileWilayah;

  /// No description provided for @childDemoRecordStatus.
  ///
  /// In en, this message translates to:
  /// **'Record Status'**
  String get childDemoRecordStatus;

  /// No description provided for @childDemoPlaceOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Place of Birth'**
  String get childDemoPlaceOfBirth;

  /// No description provided for @childDemoNik.
  ///
  /// In en, this message translates to:
  /// **'NIK'**
  String get childDemoNik;

  /// No description provided for @kmsTiger.
  ///
  /// In en, this message translates to:
  /// **'Tiger'**
  String get kmsTiger;

  /// No description provided for @kmsElephant.
  ///
  /// In en, this message translates to:
  /// **'Elephant'**
  String get kmsElephant;

  /// No description provided for @kmsPanda.
  ///
  /// In en, this message translates to:
  /// **'Panda'**
  String get kmsPanda;

  /// No description provided for @kmsLion.
  ///
  /// In en, this message translates to:
  /// **'Lion'**
  String get kmsLion;

  /// No description provided for @kmsRegion.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get kmsRegion;

  /// No description provided for @kmsQrUnavailable.
  ///
  /// In en, this message translates to:
  /// **'QR code unavailable'**
  String get kmsQrUnavailable;

  /// No description provided for @kmsCopyMrid.
  ///
  /// In en, this message translates to:
  /// **'Copy medical record ID'**
  String get kmsCopyMrid;

  /// No description provided for @kmsCardTitle.
  ///
  /// In en, this message translates to:
  /// **'KMS Identification Card'**
  String get kmsCardTitle;

  /// No description provided for @kmsDownloadButton.
  ///
  /// In en, this message translates to:
  /// **'Download PNG'**
  String get kmsDownloadButton;

  /// No description provided for @kmsFullscreenButton.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get kmsFullscreenButton;

  /// No description provided for @kmsAdditionalGuardians.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String kmsAdditionalGuardians(int count);

  /// No description provided for @kmsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get kmsSaving;

  /// No description provided for @kmsSaved.
  ///
  /// In en, this message translates to:
  /// **'KMS image saved'**
  String get kmsSaved;

  /// No description provided for @kmsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the KMS image. Please try again.'**
  String get kmsSaveFailed;

  /// No description provided for @kmsCopiedMrid.
  ///
  /// In en, this message translates to:
  /// **'Copied Medical Record ID to clipboard'**
  String get kmsCopiedMrid;

  /// No description provided for @kmsBarcodeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Barcode unavailable'**
  String get kmsBarcodeUnavailable;

  /// No description provided for @kmsScannerTitle.
  ///
  /// In en, this message translates to:
  /// **'KMS Card Scanner View'**
  String get kmsScannerTitle;

  /// No description provided for @kmsScannerDobMeta.
  ///
  /// In en, this message translates to:
  /// **'DOB: {dob} ({age}) • {wilayah}'**
  String kmsScannerDobMeta(String dob, String age, String wilayah);

  /// No description provided for @kmsQrCodeHeader.
  ///
  /// In en, this message translates to:
  /// **'QR CODE'**
  String get kmsQrCodeHeader;

  /// No description provided for @kmsBarcodeHeader.
  ///
  /// In en, this message translates to:
  /// **'CODE 128 BARCODE'**
  String get kmsBarcodeHeader;

  /// No description provided for @kmsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load KMS card'**
  String get kmsLoadError;

  /// No description provided for @guardiansSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Guardians'**
  String get guardiansSectionTitle;

  /// No description provided for @guardiansEmpty.
  ///
  /// In en, this message translates to:
  /// **'No guardians linked.'**
  String get guardiansEmpty;

  /// No description provided for @guardiansCopiedPhone.
  ///
  /// In en, this message translates to:
  /// **'Copied phone: {phone}'**
  String guardiansCopiedPhone(String phone);

  /// No description provided for @immunizationScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Immunization Schedule'**
  String get immunizationScheduleTitle;

  /// No description provided for @immunizationOverduePrefix.
  ///
  /// In en, this message translates to:
  /// **'Overdue: '**
  String get immunizationOverduePrefix;

  /// No description provided for @immunizationNextDuePrefix.
  ///
  /// In en, this message translates to:
  /// **'Next due: '**
  String get immunizationNextDuePrefix;

  /// No description provided for @immunizationEmptySchedules.
  ///
  /// In en, this message translates to:
  /// **'No vaccine schedules registered for child.'**
  String get immunizationEmptySchedules;

  /// No description provided for @immunizationOfflineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Immunization eligibility is available when online'**
  String get immunizationOfflineUnavailable;

  /// No description provided for @immunizationLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load immunization status'**
  String get immunizationLoadError;

  /// No description provided for @immunizationDoseLabel.
  ///
  /// In en, this message translates to:
  /// **'Dose {number}'**
  String immunizationDoseLabel(int number);

  /// No description provided for @growthCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Growth Trend & History'**
  String get growthCardTitle;

  /// No description provided for @growthRecordsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} records'**
  String growthRecordsCount(int count);

  /// No description provided for @growthEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No growth measurements recorded yet.'**
  String get growthEmptyMessage;

  /// No description provided for @growthLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load growth measurements'**
  String get growthLoadError;

  /// No description provided for @growthWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get growthWeightLabel;

  /// No description provided for @growthHeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Height (cm)'**
  String get growthHeightLabel;

  /// No description provided for @growthTableColDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get growthTableColDate;

  /// No description provided for @growthTableColAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get growthTableColAge;

  /// No description provided for @growthTableColWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get growthTableColWeight;

  /// No description provided for @growthTableColHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get growthTableColHeight;

  /// No description provided for @growthTableColHeadCirc.
  ///
  /// In en, this message translates to:
  /// **'Head Circ.'**
  String get growthTableColHeadCirc;

  /// No description provided for @growthTableColWeightDelta.
  ///
  /// In en, this message translates to:
  /// **'Weight Δ'**
  String get growthTableColWeightDelta;

  /// No description provided for @growthTableColHeightDelta.
  ///
  /// In en, this message translates to:
  /// **'Height Δ'**
  String get growthTableColHeightDelta;

  /// No description provided for @visitTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Visit Timeline'**
  String get visitTimelineTitle;

  /// No description provided for @visitTimelineCount.
  ///
  /// In en, this message translates to:
  /// **'{count} visits'**
  String visitTimelineCount(int count);

  /// No description provided for @visitTimelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No visits recorded yet.'**
  String get visitTimelineEmpty;

  /// No description provided for @visitTimelineLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load visits'**
  String get visitTimelineLoadError;

  /// No description provided for @visitCommitDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Commit Clinical Visit?'**
  String get visitCommitDialogTitle;

  /// No description provided for @visitCommitDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Once committed, this clinical visit becomes permanent and can no longer be edited.'**
  String get visitCommitDialogBody;

  /// No description provided for @visitCommitButton.
  ///
  /// In en, this message translates to:
  /// **'Commit Visit'**
  String get visitCommitButton;

  /// No description provided for @visitCommittingButton.
  ///
  /// In en, this message translates to:
  /// **'Committing…'**
  String get visitCommittingButton;

  /// No description provided for @visitEditDraftButton.
  ///
  /// In en, this message translates to:
  /// **'Edit Draft'**
  String get visitEditDraftButton;

  /// No description provided for @visitCommitQueuedToast.
  ///
  /// In en, this message translates to:
  /// **'Visit commit queued in Sync Outbox.'**
  String get visitCommitQueuedToast;

  /// No description provided for @visitCommittedToast.
  ///
  /// In en, this message translates to:
  /// **'Visit committed and immunization status updated.'**
  String get visitCommittedToast;

  /// No description provided for @visitEstimatedBadge.
  ///
  /// In en, this message translates to:
  /// **'(Est.)'**
  String get visitEstimatedBadge;

  /// No description provided for @visitRecordedBy.
  ///
  /// In en, this message translates to:
  /// **'By {name}'**
  String visitRecordedBy(String name);

  /// No description provided for @visitVaccinesPrefix.
  ///
  /// In en, this message translates to:
  /// **'Vaccines: {list}'**
  String visitVaccinesPrefix(String list);

  /// No description provided for @visitGrowthPrefix.
  ///
  /// In en, this message translates to:
  /// **'Growth: {list}'**
  String visitGrowthPrefix(String list);

  /// No description provided for @visitKipiReportsCount.
  ///
  /// In en, this message translates to:
  /// **'KIPI Reports ({count})'**
  String visitKipiReportsCount(int count);

  /// No description provided for @childFormCancelGoBack.
  ///
  /// In en, this message translates to:
  /// **'Cancel and go back'**
  String get childFormCancelGoBack;

  /// No description provided for @childFormDemographicsSection.
  ///
  /// In en, this message translates to:
  /// **'Child Demographics'**
  String get childFormDemographicsSection;

  /// No description provided for @childFormFullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name *'**
  String get childFormFullNameLabel;

  /// No description provided for @childFormFullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Child full name'**
  String get childFormFullNameHint;

  /// No description provided for @childFormFullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Child full name is required.'**
  String get childFormFullNameRequired;

  /// No description provided for @childFormNikLabel.
  ///
  /// In en, this message translates to:
  /// **'NIK (16 digits)'**
  String get childFormNikLabel;

  /// No description provided for @childFormOptionalHint.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get childFormOptionalHint;

  /// No description provided for @childFormDobLabel.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth *'**
  String get childFormDobLabel;

  /// No description provided for @childFormDobRequired.
  ///
  /// In en, this message translates to:
  /// **'Date of birth is required.'**
  String get childFormDobRequired;

  /// No description provided for @childFormSexLabel.
  ///
  /// In en, this message translates to:
  /// **'Sex *'**
  String get childFormSexLabel;

  /// No description provided for @childFormPlaceOfBirthLabel.
  ///
  /// In en, this message translates to:
  /// **'Place of Birth'**
  String get childFormPlaceOfBirthLabel;

  /// No description provided for @childFormBloodTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Blood Type'**
  String get childFormBloodTypeLabel;

  /// No description provided for @childFormBloodTypeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get childFormBloodTypeUnknown;

  /// No description provided for @childFormDisabilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Disability / Special Care Notes'**
  String get childFormDisabilityLabel;

  /// No description provided for @childFormDisabilityHint.
  ///
  /// In en, this message translates to:
  /// **'Optional special care or disability notes'**
  String get childFormDisabilityHint;

  /// No description provided for @childFormContraindicationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Contraindication Notes'**
  String get childFormContraindicationsLabel;

  /// No description provided for @childFormContraindicationsHint.
  ///
  /// In en, this message translates to:
  /// **'Optional clinical contraindications'**
  String get childFormContraindicationsHint;

  /// No description provided for @childFormDomicileLabel.
  ///
  /// In en, this message translates to:
  /// **'Child Domicile Region *'**
  String get childFormDomicileLabel;

  /// No description provided for @childFormDomicileRequired.
  ///
  /// In en, this message translates to:
  /// **'Child domicile village/ward is required.'**
  String get childFormDomicileRequired;

  /// No description provided for @childFormGuardianSection.
  ///
  /// In en, this message translates to:
  /// **'Primary Guardian'**
  String get childFormGuardianSection;

  /// No description provided for @childFormGuardianRelationship.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get childFormGuardianRelationship;

  /// No description provided for @childFormGuardianFullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Guardian Full Name'**
  String get childFormGuardianFullNameLabel;

  /// No description provided for @childFormGuardianFullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Guardian name'**
  String get childFormGuardianFullNameHint;

  /// No description provided for @childFormGuardianFullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Guardian full name is required.'**
  String get childFormGuardianFullNameRequired;

  /// No description provided for @childFormGuardianNikLabel.
  ///
  /// In en, this message translates to:
  /// **'Guardian NIK'**
  String get childFormGuardianNikLabel;

  /// No description provided for @childFormGuardianNikHint.
  ///
  /// In en, this message translates to:
  /// **'16 digits'**
  String get childFormGuardianNikHint;

  /// No description provided for @childFormGuardianNikRequired.
  ///
  /// In en, this message translates to:
  /// **'Guardian NIK is required.'**
  String get childFormGuardianNikRequired;

  /// No description provided for @childFormGuardianPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get childFormGuardianPhoneLabel;

  /// No description provided for @childFormGuardianPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Phone number is required.'**
  String get childFormGuardianPhoneRequired;

  /// No description provided for @childFormGuardianAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Street Address'**
  String get childFormGuardianAddressLabel;

  /// No description provided for @childFormGuardianAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Optional street address'**
  String get childFormGuardianAddressHint;

  /// No description provided for @childFormSameWilayahLabel.
  ///
  /// In en, this message translates to:
  /// **'Guardian region same as child'**
  String get childFormSameWilayahLabel;

  /// No description provided for @childFormGuardianDomicileLabel.
  ///
  /// In en, this message translates to:
  /// **'Guardian Domicile Region'**
  String get childFormGuardianDomicileLabel;

  /// No description provided for @childFormGuardianDomicileRequired.
  ///
  /// In en, this message translates to:
  /// **'Guardian domicile village/ward is required.'**
  String get childFormGuardianDomicileRequired;

  /// No description provided for @childFormRegistering.
  ///
  /// In en, this message translates to:
  /// **'Registering...'**
  String get childFormRegistering;

  /// No description provided for @childFormSavedOutbox.
  ///
  /// In en, this message translates to:
  /// **'Saved {name} to Sync Outbox.'**
  String childFormSavedOutbox(String name);

  /// No description provided for @childFormRegisteredSuccess.
  ///
  /// In en, this message translates to:
  /// **'Registered {name} ({mrid}).'**
  String childFormRegisteredSuccess(String name, String mrid);

  /// No description provided for @childFormExistingGuardianTitle.
  ///
  /// In en, this message translates to:
  /// **'Existing Guardian Found'**
  String get childFormExistingGuardianTitle;

  /// No description provided for @childFormExistingGuardianBody.
  ///
  /// In en, this message translates to:
  /// **'A guardian with this NIK already exists. Link this child to the existing guardian profile?'**
  String get childFormExistingGuardianBody;

  /// No description provided for @childFormLinkExistingGuardian.
  ///
  /// In en, this message translates to:
  /// **'Link to Existing Guardian'**
  String get childFormLinkExistingGuardian;

  /// No description provided for @childFormDuplicateNikTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Child NIK'**
  String get childFormDuplicateNikTitle;

  /// No description provided for @childFormDuplicateNikBody.
  ///
  /// In en, this message translates to:
  /// **'This NIK is already registered ({mrid}).'**
  String childFormDuplicateNikBody(String mrid);

  /// No description provided for @childFormOpenExistingChild.
  ///
  /// In en, this message translates to:
  /// **'Open Existing Child ({mrid})'**
  String childFormOpenExistingChild(String mrid);

  /// No description provided for @childFormOpenExistingFailed.
  ///
  /// In en, this message translates to:
  /// **'The existing child record ({mrid}) could not be opened. Please verify the record or try again.'**
  String childFormOpenExistingFailed(String mrid);

  /// No description provided for @childFormDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard Changes?'**
  String get childFormDiscardTitle;

  /// No description provided for @childFormDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved registration details. Leaving now will discard them.'**
  String get childFormDiscardBody;

  /// No description provided for @childFormDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get childFormDiscardConfirm;

  /// No description provided for @childFormKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep Editing'**
  String get childFormKeepEditing;

  /// No description provided for @editChildTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Child Details'**
  String get editChildTitle;

  /// No description provided for @editChildLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load child record'**
  String get editChildLoadError;

  /// No description provided for @editChildSavedOutbox.
  ///
  /// In en, this message translates to:
  /// **'Saved changes for {name} to Sync Outbox.'**
  String editChildSavedOutbox(String name);

  /// No description provided for @editChildUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Updated child details for {name}.'**
  String editChildUpdatedSuccess(String name);

  /// No description provided for @editChildSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get editChildSaving;

  /// No description provided for @editChildSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get editChildSaveChanges;

  /// No description provided for @commonReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get commonReset;

  /// No description provided for @commonApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get commonApply;

  /// No description provided for @scanTitle.
  ///
  /// In en, this message translates to:
  /// **'Clinical Triage & Scan'**
  String get scanTitle;

  /// No description provided for @scanNewScan.
  ///
  /// In en, this message translates to:
  /// **'New Scan'**
  String get scanNewScan;

  /// No description provided for @scanLookingUp.
  ///
  /// In en, this message translates to:
  /// **'Looking up {mrid}…'**
  String scanLookingUp(String mrid);

  /// No description provided for @scanReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready for Triage'**
  String get scanReadyTitle;

  /// No description provided for @scanReadySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan a KMS QR/barcode, enter an MRID above, or select a recent child.'**
  String get scanReadySubtitle;

  /// No description provided for @scanBarcodeLookupTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcode / QR Lookup'**
  String get scanBarcodeLookupTitle;

  /// No description provided for @scanUseCamera.
  ///
  /// In en, this message translates to:
  /// **'Use Camera'**
  String get scanUseCamera;

  /// No description provided for @scanStopCamera.
  ///
  /// In en, this message translates to:
  /// **'Stop Camera'**
  String get scanStopCamera;

  /// No description provided for @scanCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable on this device. Use manual MRID entry or barcode wedge.'**
  String get scanCameraUnavailable;

  /// No description provided for @scanCodeCaptured.
  ///
  /// In en, this message translates to:
  /// **'Code captured · Looking up…'**
  String get scanCodeCaptured;

  /// No description provided for @scanManualInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Medical Record ID or KMS URL'**
  String get scanManualInputLabel;

  /// No description provided for @scanSearchingMridSemantics.
  ///
  /// In en, this message translates to:
  /// **'Searching Medical Record ID'**
  String get scanSearchingMridSemantics;

  /// No description provided for @scanLookupMridSemantics.
  ///
  /// In en, this message translates to:
  /// **'Lookup Medical Record ID'**
  String get scanLookupMridSemantics;

  /// No description provided for @scanSearchingFor.
  ///
  /// In en, this message translates to:
  /// **'Searching for {mrid}…'**
  String scanSearchingFor(String mrid);

  /// No description provided for @scanLookupCompleteFound.
  ///
  /// In en, this message translates to:
  /// **'Scan & lookup complete · {name} ({mrid})'**
  String scanLookupCompleteFound(String name, String mrid);

  /// No description provided for @scanLookupCompleteNotFound.
  ///
  /// In en, this message translates to:
  /// **'Lookup complete · No record for {mrid}'**
  String scanLookupCompleteNotFound(String mrid);

  /// No description provided for @scanLookupFailed.
  ///
  /// In en, this message translates to:
  /// **'Lookup failed · {message}'**
  String scanLookupFailed(String message);

  /// No description provided for @scanCameraPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Camera permission denied. Enter the Medical Record ID manually below.'**
  String get scanCameraPermissionDenied;

  /// No description provided for @scanCameraUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Camera scanning is unsupported on this device. Enter the Medical Record ID manually below.'**
  String get scanCameraUnsupported;

  /// No description provided for @scanCameraFailed.
  ///
  /// In en, this message translates to:
  /// **'Camera failed to start. Try again or enter the Medical Record ID manually below.'**
  String get scanCameraFailed;

  /// No description provided for @scanRecentChildrenLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load recent children'**
  String get scanRecentChildrenLoadError;

  /// No description provided for @scanNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Child Record Not Found'**
  String get scanNotFoundTitle;

  /// No description provided for @scanNotFoundPrefix.
  ///
  /// In en, this message translates to:
  /// **'No child matched Medical Record ID '**
  String get scanNotFoundPrefix;

  /// No description provided for @scanRecordWalkInVisit.
  ///
  /// In en, this message translates to:
  /// **'Record Walk-in Visit'**
  String get scanRecordWalkInVisit;

  /// No description provided for @scanBloodType.
  ///
  /// In en, this message translates to:
  /// **'Blood {bloodType}'**
  String scanBloodType(String bloodType);

  /// No description provided for @scanStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'Status available when online'**
  String get scanStatusOffline;

  /// No description provided for @scanDisabilitySpecialCare.
  ///
  /// In en, this message translates to:
  /// **'Disability / Special Care'**
  String get scanDisabilitySpecialCare;

  /// No description provided for @scanImmunizationSeries.
  ///
  /// In en, this message translates to:
  /// **'Immunization Series'**
  String get scanImmunizationSeries;

  /// No description provided for @scanDueTodayPrefix.
  ///
  /// In en, this message translates to:
  /// **'Due today: '**
  String get scanDueTodayPrefix;

  /// No description provided for @scanLatestGrowth.
  ///
  /// In en, this message translates to:
  /// **'Latest Growth'**
  String get scanLatestGrowth;

  /// No description provided for @scanHeadCircShort.
  ///
  /// In en, this message translates to:
  /// **'HC {value} cm'**
  String scanHeadCircShort(String value);

  /// No description provided for @scanRecentVisits.
  ///
  /// In en, this message translates to:
  /// **'Recent Visits'**
  String get scanRecentVisits;

  /// No description provided for @scanZeroFacilityNotice.
  ///
  /// In en, this message translates to:
  /// **'Record Visit is disabled because your account has 0 assigned facilities.'**
  String get scanZeroFacilityNotice;

  /// No description provided for @scanOpenFullRecord.
  ///
  /// In en, this message translates to:
  /// **'Open Full Record'**
  String get scanOpenFullRecord;

  /// No description provided for @visitNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Record Clinical Visit'**
  String get visitNewTitle;

  /// No description provided for @visitEditDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Draft Visit'**
  String get visitEditDraftTitle;

  /// No description provided for @visitWalkInLuarTitle.
  ///
  /// In en, this message translates to:
  /// **'Walk-in Visit'**
  String get visitWalkInLuarTitle;

  /// No description provided for @visitWalkInLuarMessage.
  ///
  /// In en, this message translates to:
  /// **'Recording offline walk-in visit for Medical Record ID {mrid}.'**
  String visitWalkInLuarMessage(String mrid);

  /// No description provided for @visitSubmissionFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Submission Failed'**
  String get visitSubmissionFailedTitle;

  /// No description provided for @visitUpdateFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Failed'**
  String get visitUpdateFailedTitle;

  /// No description provided for @visitEditLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load visit details'**
  String get visitEditLoadErrorTitle;

  /// No description provided for @visitCommittedLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Committed Visit Locked'**
  String get visitCommittedLockedTitle;

  /// No description provided for @visitCommittedLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Committed visits are permanently locked and cannot be edited.'**
  String get visitCommittedLockedBody;

  /// No description provided for @visitReturnToChildDetails.
  ///
  /// In en, this message translates to:
  /// **'Return to Child Details'**
  String get visitReturnToChildDetails;

  /// No description provided for @visitDuplicateDoseError.
  ///
  /// In en, this message translates to:
  /// **'Duplicate dose detected! Cannot record the same vaccine and dose number twice.'**
  String get visitDuplicateDoseError;

  /// No description provided for @visitSavedToOutboxToast.
  ///
  /// In en, this message translates to:
  /// **'Visit saved to Sync Outbox.'**
  String get visitSavedToOutboxToast;

  /// No description provided for @visitCommittedSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Clinical visit committed successfully.'**
  String get visitCommittedSuccessToast;

  /// No description provided for @visitDraftSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Visit draft saved.'**
  String get visitDraftSavedToast;

  /// No description provided for @visitDraftUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'Draft changes saved.'**
  String get visitDraftUpdatedToast;

  /// No description provided for @visitGenericSavedToOutboxToast.
  ///
  /// In en, this message translates to:
  /// **'Saved to Sync Outbox.'**
  String get visitGenericSavedToOutboxToast;

  /// No description provided for @visitPatientMeta.
  ///
  /// In en, this message translates to:
  /// **'{age} · {sex} · MRN {mrid}'**
  String visitPatientMeta(String age, String sex, String mrid);

  /// No description provided for @visitFacilitySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Encounter Facility'**
  String get visitFacilitySectionTitle;

  /// No description provided for @visitFacilityReadonlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Facility'**
  String get visitFacilityReadonlyLabel;

  /// No description provided for @visitFacilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Health Facility *'**
  String get visitFacilityLabel;

  /// No description provided for @visitFacilityHint.
  ///
  /// In en, this message translates to:
  /// **'Select a facility'**
  String get visitFacilityHint;

  /// No description provided for @visitFacilityRequired.
  ///
  /// In en, this message translates to:
  /// **'Please select a facility'**
  String get visitFacilityRequired;

  /// No description provided for @visitDateVitalsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Encounter Date & Vitals'**
  String get visitDateVitalsSectionTitle;

  /// No description provided for @visitDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Visit Date *'**
  String get visitDateLabel;

  /// No description provided for @visitTempLabel.
  ///
  /// In en, this message translates to:
  /// **'Temp (°C, Optional)'**
  String get visitTempLabel;

  /// No description provided for @visitTempHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 36.8'**
  String get visitTempHint;

  /// No description provided for @visitInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Invalid number'**
  String get visitInvalidNumber;

  /// No description provided for @visitTempRangeError.
  ///
  /// In en, this message translates to:
  /// **'30.0 - 45.0 °C'**
  String get visitTempRangeError;

  /// No description provided for @visitDateEstimatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Encounter date is estimated / approximate'**
  String get visitDateEstimatedLabel;

  /// No description provided for @visitImmunizationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Immunizations'**
  String get visitImmunizationsTitle;

  /// No description provided for @visitSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String visitSelectedCount(int count);

  /// No description provided for @visitImmunizationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap any due dose to mark it given today. Add lot numbers only when needed.'**
  String get visitImmunizationsSubtitle;

  /// No description provided for @visitRecommendedLoadError.
  ///
  /// In en, this message translates to:
  /// **'Unable to evaluate recommended doses for this date.'**
  String get visitRecommendedLoadError;

  /// No description provided for @visitRecommendedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No scheduled doses are due or overdue as of this visit date.'**
  String get visitRecommendedEmpty;

  /// No description provided for @visitExtraDosesTitle.
  ///
  /// In en, this message translates to:
  /// **'Additional / Off-Schedule Doses'**
  String get visitExtraDosesTitle;

  /// No description provided for @visitAddOtherVaccine.
  ///
  /// In en, this message translates to:
  /// **'Add Other Vaccine'**
  String get visitAddOtherVaccine;

  /// No description provided for @visitUnknownVaccine.
  ///
  /// In en, this message translates to:
  /// **'Unknown Vaccine'**
  String get visitUnknownVaccine;

  /// No description provided for @visitVaccineDoseTitle.
  ///
  /// In en, this message translates to:
  /// **'{vaccineName} · Dose {doseNumber}'**
  String visitVaccineDoseTitle(String vaccineName, int doseNumber);

  /// No description provided for @visitScheduledAtAge.
  ///
  /// In en, this message translates to:
  /// **'Scheduled at {months} mo'**
  String visitScheduledAtAge(int months);

  /// No description provided for @visitDoseDueBadge.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get visitDoseDueBadge;

  /// No description provided for @visitLotBatchShortLabel.
  ///
  /// In en, this message translates to:
  /// **'Lot / Batch # (Optional)'**
  String get visitLotBatchShortLabel;

  /// No description provided for @visitLotBatchFullLabel.
  ///
  /// In en, this message translates to:
  /// **'Lot / Batch Number (Optional)'**
  String get visitLotBatchFullLabel;

  /// No description provided for @visitVaccineLabel.
  ///
  /// In en, this message translates to:
  /// **'Vaccine'**
  String get visitVaccineLabel;

  /// No description provided for @visitVaccineRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Vaccine *'**
  String get visitVaccineRequiredLabel;

  /// No description provided for @visitVaccineHint.
  ///
  /// In en, this message translates to:
  /// **'Select vaccine'**
  String get visitVaccineHint;

  /// No description provided for @visitVaccineRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Select a vaccine'**
  String get visitVaccineRequiredError;

  /// No description provided for @visitSelectDoseNumber.
  ///
  /// In en, this message translates to:
  /// **'Select Dose #'**
  String get visitSelectDoseNumber;

  /// No description provided for @visitDoseNumberRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Dose # *'**
  String get visitDoseNumberRequiredLabel;

  /// No description provided for @visitAddDoseButton.
  ///
  /// In en, this message translates to:
  /// **'Add Dose'**
  String get visitAddDoseButton;

  /// No description provided for @visitRemoveDoseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove Dose'**
  String get visitRemoveDoseTooltip;

  /// No description provided for @visitRecommendedSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Recommended Doses (as of visit date)'**
  String get visitRecommendedSectionTitle;

  /// No description provided for @visitRecommendedSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap a recommended or overdue dose chip below to add or remove it from administered records.'**
  String get visitRecommendedSectionSubtitle;

  /// No description provided for @visitAdministeredTitle.
  ///
  /// In en, this message translates to:
  /// **'Administered Immunizations'**
  String get visitAdministeredTitle;

  /// No description provided for @visitAdministeredEmpty.
  ///
  /// In en, this message translates to:
  /// **'No immunizations added for this visit yet.'**
  String get visitAdministeredEmpty;

  /// No description provided for @visitGrowthSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Growth Measurement'**
  String get visitGrowthSectionTitle;

  /// No description provided for @visitGrowthSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record physical growth parameters (weight, height, and head circumference).'**
  String get visitGrowthSectionSubtitle;

  /// No description provided for @visitWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg) *'**
  String get visitWeightLabel;

  /// No description provided for @visitWeightHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 5.4'**
  String get visitWeightHint;

  /// No description provided for @visitWeightRequired.
  ///
  /// In en, this message translates to:
  /// **'Weight required'**
  String get visitWeightRequired;

  /// No description provided for @visitHeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Height (cm) *'**
  String get visitHeightLabel;

  /// No description provided for @visitHeightHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 62.0'**
  String get visitHeightHint;

  /// No description provided for @visitHeightRequired.
  ///
  /// In en, this message translates to:
  /// **'Height required'**
  String get visitHeightRequired;

  /// No description provided for @visitHeadCircLabel.
  ///
  /// In en, this message translates to:
  /// **'Head Circumference (cm, Optional)'**
  String get visitHeadCircLabel;

  /// No description provided for @visitHeadCircHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 39.5'**
  String get visitHeadCircHint;

  /// No description provided for @visitKipiSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'KIPI Report (Adverse Event)'**
  String get visitKipiSectionTitle;

  /// No description provided for @visitKipiSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Report adverse reactions to previously administered vaccine doses.'**
  String get visitKipiSectionSubtitle;

  /// No description provided for @visitKipiPriorLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load prior immunization records'**
  String get visitKipiPriorLoadError;

  /// No description provided for @visitKipiNoPriorDoses.
  ///
  /// In en, this message translates to:
  /// **'No prior immunization records found for this child to link a KIPI report.'**
  String get visitKipiNoPriorDoses;

  /// No description provided for @visitKipiReportedEvents.
  ///
  /// In en, this message translates to:
  /// **'Reported Events'**
  String get visitKipiReportedEvents;

  /// No description provided for @visitKipiAddEvent.
  ///
  /// In en, this message translates to:
  /// **'Add Adverse Event'**
  String get visitKipiAddEvent;

  /// No description provided for @visitKipiEmptyRows.
  ///
  /// In en, this message translates to:
  /// **'Click \"Add Adverse Event\" to link a reaction to a prior dose.'**
  String get visitKipiEmptyRows;

  /// No description provided for @visitKipiPriorDoseLabel.
  ///
  /// In en, this message translates to:
  /// **'Prior Dose *'**
  String get visitKipiPriorDoseLabel;

  /// No description provided for @visitKipiPriorDoseHint.
  ///
  /// In en, this message translates to:
  /// **'Select prior dose'**
  String get visitKipiPriorDoseHint;

  /// No description provided for @visitKipiRemoveEventTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove Event'**
  String get visitKipiRemoveEventTooltip;

  /// No description provided for @visitKipiReactionTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Reaction Type *'**
  String get visitKipiReactionTypeLabel;

  /// No description provided for @visitKipiReactionTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Select reaction type'**
  String get visitKipiReactionTypeHint;

  /// No description provided for @visitKipiNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Clinical Notes (Optional)'**
  String get visitKipiNotesLabel;

  /// No description provided for @visitKipiNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Describe onset, symptoms, or interventions taken...'**
  String get visitKipiNotesHint;

  /// No description provided for @visitSaveAndCommitButton.
  ///
  /// In en, this message translates to:
  /// **'Save & Commit Visit'**
  String get visitSaveAndCommitButton;

  /// No description provided for @visitSaveAsDraftButton.
  ///
  /// In en, this message translates to:
  /// **'Save as Draft'**
  String get visitSaveAsDraftButton;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get commonUnknown;

  /// No description provided for @shellVisitAlreadyCommittedDesc.
  ///
  /// In en, this message translates to:
  /// **'Visit was already committed on the server. Local draft changes were discarded because committed visits are immutable.'**
  String get shellVisitAlreadyCommittedDesc;

  /// No description provided for @syncConflictsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync & Conflicts'**
  String get syncConflictsTitle;

  /// No description provided for @syncConflictsRetryNow.
  ///
  /// In en, this message translates to:
  /// **'Retry Now'**
  String get syncConflictsRetryNow;

  /// No description provided for @syncConflictsSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncConflictsSyncing;

  /// No description provided for @syncConflictsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading sync queue…'**
  String get syncConflictsLoading;

  /// No description provided for @syncConflictsLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load sync queue'**
  String get syncConflictsLoadErrorTitle;

  /// No description provided for @syncConflictsAllSyncedTitle.
  ///
  /// In en, this message translates to:
  /// **'All Synced'**
  String get syncConflictsAllSyncedTitle;

  /// No description provided for @syncConflictsAllSyncedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No pending operations or sync conflicts in the queue.'**
  String get syncConflictsAllSyncedSubtitle;

  /// No description provided for @syncConflictsCountPending.
  ///
  /// In en, this message translates to:
  /// **'{count} Pending'**
  String syncConflictsCountPending(int count);

  /// No description provided for @syncConflictsCountSyncing.
  ///
  /// In en, this message translates to:
  /// **'{count} Syncing'**
  String syncConflictsCountSyncing(int count);

  /// No description provided for @syncConflictsCountDependency.
  ///
  /// In en, this message translates to:
  /// **'{count} Waiting on Dependency'**
  String syncConflictsCountDependency(int count);

  /// No description provided for @syncConflictsCountConflict.
  ///
  /// In en, this message translates to:
  /// **'{count} Conflict'**
  String syncConflictsCountConflict(int count);

  /// No description provided for @syncOutboxStatusSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get syncOutboxStatusSyncing;

  /// No description provided for @syncOutboxStatusDependency.
  ///
  /// In en, this message translates to:
  /// **'Waiting on Dependency'**
  String get syncOutboxStatusDependency;

  /// No description provided for @syncOutboxStatusConflict.
  ///
  /// In en, this message translates to:
  /// **'Conflict'**
  String get syncOutboxStatusConflict;

  /// No description provided for @syncOutboxStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get syncOutboxStatusPending;

  /// No description provided for @syncOutboxOpRegisterChild.
  ///
  /// In en, this message translates to:
  /// **'Register Child · {name}'**
  String syncOutboxOpRegisterChild(String name);

  /// No description provided for @syncOutboxOpUpdateChild.
  ///
  /// In en, this message translates to:
  /// **'Update Child · {name}'**
  String syncOutboxOpUpdateChild(String name);

  /// No description provided for @syncOutboxOpNewVisit.
  ///
  /// In en, this message translates to:
  /// **'New Visit'**
  String get syncOutboxOpNewVisit;

  /// No description provided for @syncOutboxOpUpdateVisit.
  ///
  /// In en, this message translates to:
  /// **'Update Visit'**
  String get syncOutboxOpUpdateVisit;

  /// No description provided for @syncOutboxOpCommitVisit.
  ///
  /// In en, this message translates to:
  /// **'Commit Visit'**
  String get syncOutboxOpCommitVisit;

  /// No description provided for @syncOutboxUnnamedChild.
  ///
  /// In en, this message translates to:
  /// **'Unnamed'**
  String get syncOutboxUnnamedChild;

  /// No description provided for @syncOutboxNikSubtitle.
  ///
  /// In en, this message translates to:
  /// **'NIK: {nik}'**
  String syncOutboxNikSubtitle(String nik);

  /// No description provided for @syncOutboxDateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Date: {date}'**
  String syncOutboxDateSubtitle(String date);

  /// No description provided for @syncOutboxOpMeta.
  ///
  /// In en, this message translates to:
  /// **'Op {opId} · seq #{seq}'**
  String syncOutboxOpMeta(String opId, int seq);

  /// No description provided for @syncOutboxDiscardLocalChange.
  ///
  /// In en, this message translates to:
  /// **'Discard Local Change'**
  String get syncOutboxDiscardLocalChange;

  /// No description provided for @syncOutboxResolveConflict.
  ///
  /// In en, this message translates to:
  /// **'Resolve Conflict'**
  String get syncOutboxResolveConflict;

  /// No description provided for @syncOutboxDiscardDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this local change?'**
  String get syncOutboxDiscardDialogTitle;

  /// No description provided for @syncOutboxDiscardDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This queued offline operation will be permanently removed and will not be synced to the server.'**
  String get syncOutboxDiscardDialogBody;

  /// No description provided for @syncOutboxDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get syncOutboxDiscardConfirm;

  /// No description provided for @syncOutboxDiscardSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Local change discarded.'**
  String get syncOutboxDiscardSuccessToast;

  /// No description provided for @syncErrorVersionConflict.
  ///
  /// In en, this message translates to:
  /// **'This record was updated on the server. Review the differences and choose which values to keep.'**
  String get syncErrorVersionConflict;

  /// No description provided for @syncErrorDuplicateChildNik.
  ///
  /// In en, this message translates to:
  /// **'A child with this NIK already exists on the server. Link the existing record or update the NIK.'**
  String get syncErrorDuplicateChildNik;

  /// No description provided for @syncErrorDuplicateGuardianNik.
  ///
  /// In en, this message translates to:
  /// **'A guardian with this NIK already exists on the server. Link the existing profile or update the NIK.'**
  String get syncErrorDuplicateGuardianNik;

  /// No description provided for @syncErrorDuplicateDose.
  ///
  /// In en, this message translates to:
  /// **'A matching vaccine dose is already recorded on the server. Remove the duplicate or override it.'**
  String get syncErrorDuplicateDose;

  /// No description provided for @syncErrorVisitAlreadyCommitted.
  ///
  /// In en, this message translates to:
  /// **'This visit was already committed on the server.'**
  String get syncErrorVisitAlreadyCommitted;

  /// No description provided for @syncErrorUpstreamFailed.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an earlier queued operation to succeed before this change can sync.'**
  String get syncErrorUpstreamFailed;

  /// No description provided for @syncErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'This operation could not be synced. Review or discard the local change.'**
  String get syncErrorGeneric;

  /// No description provided for @syncVersionConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Resolve Version Conflict'**
  String get syncVersionConflictTitle;

  /// No description provided for @syncVersionConflictSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Server version {serverVersion} is newer than your offline edit (base v{baseVersion}). Choose values to keep and resubmit.'**
  String syncVersionConflictSubtitle(int serverVersion, int baseVersion);

  /// No description provided for @syncVersionConflictServerVisitState.
  ///
  /// In en, this message translates to:
  /// **'Server Visit State'**
  String get syncVersionConflictServerVisitState;

  /// No description provided for @syncVersionConflictKeepMine.
  ///
  /// In en, this message translates to:
  /// **'Keep Mine'**
  String get syncVersionConflictKeepMine;

  /// No description provided for @syncVersionConflictKeepServer.
  ///
  /// In en, this message translates to:
  /// **'Keep Server'**
  String get syncVersionConflictKeepServer;

  /// No description provided for @syncVersionConflictServerLabel.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get syncVersionConflictServerLabel;

  /// No description provided for @syncVersionConflictMineLabel.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get syncVersionConflictMineLabel;

  /// No description provided for @syncVersionConflictMergedHint.
  ///
  /// In en, this message translates to:
  /// **'Merged value'**
  String get syncVersionConflictMergedHint;

  /// No description provided for @syncVersionConflictDiscardLocal.
  ///
  /// In en, this message translates to:
  /// **'Discard Local Edit'**
  String get syncVersionConflictDiscardLocal;

  /// No description provided for @syncVersionConflictResubmitting.
  ///
  /// In en, this message translates to:
  /// **'Resubmitting…'**
  String get syncVersionConflictResubmitting;

  /// No description provided for @syncVersionConflictKeepMineRetryCommit.
  ///
  /// In en, this message translates to:
  /// **'Keep Mine & Retry Commit'**
  String get syncVersionConflictKeepMineRetryCommit;

  /// No description provided for @syncVersionConflictSaveAndResubmit.
  ///
  /// In en, this message translates to:
  /// **'Save & Resubmit'**
  String get syncVersionConflictSaveAndResubmit;

  /// No description provided for @syncDuplicateChildNikTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Child NIK'**
  String get syncDuplicateChildNikTitle;

  /// No description provided for @syncDuplicateChildNikSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A child with this NIK already exists on the server. Link to the existing child or correct the NIK.'**
  String get syncDuplicateChildNikSubtitle;

  /// No description provided for @syncDuplicateChildExistingTitle.
  ///
  /// In en, this message translates to:
  /// **'Existing Server Child'**
  String get syncDuplicateChildExistingTitle;

  /// No description provided for @syncUnknownChild.
  ///
  /// In en, this message translates to:
  /// **'Unknown Child'**
  String get syncUnknownChild;

  /// No description provided for @syncDuplicateChildConfirmCheckbox.
  ///
  /// In en, this message translates to:
  /// **'I confirm this is the same child and want to link queued visits to the existing record'**
  String get syncDuplicateChildConfirmCheckbox;

  /// No description provided for @syncDuplicateChildLinkButton.
  ///
  /// In en, this message translates to:
  /// **'Link to Existing Child'**
  String get syncDuplicateChildLinkButton;

  /// No description provided for @syncDuplicateChildOrEditNik.
  ///
  /// In en, this message translates to:
  /// **'Or Edit Child NIK'**
  String get syncDuplicateChildOrEditNik;

  /// No description provided for @syncDuplicateChildNikHint.
  ///
  /// In en, this message translates to:
  /// **'16-digit NIK'**
  String get syncDuplicateChildNikHint;

  /// No description provided for @syncDuplicateChildEditNikButton.
  ///
  /// In en, this message translates to:
  /// **'Edit NIK & Resubmit'**
  String get syncDuplicateChildEditNikButton;

  /// No description provided for @syncDuplicateGuardianNikTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Guardian NIK'**
  String get syncDuplicateGuardianNikTitle;

  /// No description provided for @syncDuplicateGuardianNikSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A guardian profile with this NIK already exists. Link the existing guardian or correct the NIK.'**
  String get syncDuplicateGuardianNikSubtitle;

  /// No description provided for @syncDuplicateGuardianExistingTitle.
  ///
  /// In en, this message translates to:
  /// **'Existing Guardian Profile'**
  String get syncDuplicateGuardianExistingTitle;

  /// No description provided for @syncDuplicateGuardianLinkButton.
  ///
  /// In en, this message translates to:
  /// **'Link Existing Guardian'**
  String get syncDuplicateGuardianLinkButton;

  /// No description provided for @syncDuplicateGuardianOrEditNik.
  ///
  /// In en, this message translates to:
  /// **'Or Correct Guardian NIK'**
  String get syncDuplicateGuardianOrEditNik;

  /// No description provided for @syncDuplicateGuardianNikHint.
  ///
  /// In en, this message translates to:
  /// **'16-digit guardian NIK'**
  String get syncDuplicateGuardianNikHint;

  /// No description provided for @syncDuplicateGuardianEditNikButton.
  ///
  /// In en, this message translates to:
  /// **'Update NIK & Resubmit'**
  String get syncDuplicateGuardianEditNikButton;

  /// No description provided for @syncDuplicateDoseTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Immunization Dose'**
  String get syncDuplicateDoseTitle;

  /// No description provided for @syncDuplicateDoseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The server already has a matching dose recorded. Remove the duplicate dose or confirm a clinically intentional override.'**
  String get syncDuplicateDoseSubtitle;

  /// No description provided for @syncDuplicateDoseExistingTitle.
  ///
  /// In en, this message translates to:
  /// **'Existing Immunization Records'**
  String get syncDuplicateDoseExistingTitle;

  /// No description provided for @syncDuplicateDoseValue.
  ///
  /// In en, this message translates to:
  /// **'Dose {doseNumber}'**
  String syncDuplicateDoseValue(String doseNumber);

  /// No description provided for @syncDuplicateDoseRemoveButton.
  ///
  /// In en, this message translates to:
  /// **'Remove Duplicate Dose'**
  String get syncDuplicateDoseRemoveButton;

  /// No description provided for @syncDuplicateDoseOverrideButton.
  ///
  /// In en, this message translates to:
  /// **'Override & Resubmit'**
  String get syncDuplicateDoseOverrideButton;

  /// No description provided for @syncNikDigitsError.
  ///
  /// In en, this message translates to:
  /// **'NIK must be exactly 16 digits.'**
  String get syncNikDigitsError;

  /// No description provided for @syncFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get syncFieldName;

  /// No description provided for @syncFieldFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get syncFieldFullName;

  /// No description provided for @syncFieldNik.
  ///
  /// In en, this message translates to:
  /// **'NIK'**
  String get syncFieldNik;

  /// No description provided for @syncFieldMrn.
  ///
  /// In en, this message translates to:
  /// **'MRN'**
  String get syncFieldMrn;

  /// No description provided for @syncFieldPlaceOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Place of Birth'**
  String get syncFieldPlaceOfBirth;

  /// No description provided for @syncFieldDateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get syncFieldDateOfBirth;

  /// No description provided for @syncFieldSex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get syncFieldSex;

  /// No description provided for @syncFieldBloodType.
  ///
  /// In en, this message translates to:
  /// **'Blood Type'**
  String get syncFieldBloodType;

  /// No description provided for @syncFieldDisability.
  ///
  /// In en, this message translates to:
  /// **'Disability'**
  String get syncFieldDisability;

  /// No description provided for @syncFieldContraindicationNotes.
  ///
  /// In en, this message translates to:
  /// **'Contraindication Notes'**
  String get syncFieldContraindicationNotes;

  /// No description provided for @syncFieldWilayah.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get syncFieldWilayah;

  /// No description provided for @syncFieldWilayahId.
  ///
  /// In en, this message translates to:
  /// **'Region ID'**
  String get syncFieldWilayahId;

  /// No description provided for @syncFieldVisitDate.
  ///
  /// In en, this message translates to:
  /// **'Visit Date'**
  String get syncFieldVisitDate;

  /// No description provided for @syncFieldTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature (°C)'**
  String get syncFieldTemperature;

  /// No description provided for @syncFieldDateEstimated.
  ///
  /// In en, this message translates to:
  /// **'Date Estimated'**
  String get syncFieldDateEstimated;

  /// No description provided for @syncFieldStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get syncFieldStatus;

  /// No description provided for @syncFieldVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get syncFieldVersion;

  /// No description provided for @syncFieldPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get syncFieldPhone;

  /// No description provided for @syncFieldAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get syncFieldAddress;

  /// No description provided for @syncFieldVaccine.
  ///
  /// In en, this message translates to:
  /// **'Vaccine'**
  String get syncFieldVaccine;

  /// No description provided for @syncFieldDose.
  ///
  /// In en, this message translates to:
  /// **'Dose'**
  String get syncFieldDose;

  /// No description provided for @syncFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get syncFieldDate;

  /// No description provided for @syncFieldFacility.
  ///
  /// In en, this message translates to:
  /// **'Facility'**
  String get syncFieldFacility;

  /// No description provided for @syncFieldVisitStatus.
  ///
  /// In en, this message translates to:
  /// **'Visit Status'**
  String get syncFieldVisitStatus;

  /// No description provided for @growthDaysSincePrev.
  ///
  /// In en, this message translates to:
  /// **'+{days}d'**
  String growthDaysSincePrev(int days);

  /// No description provided for @growthWeightShort.
  ///
  /// In en, this message translates to:
  /// **'W: '**
  String get growthWeightShort;

  /// No description provided for @growthHeightShort.
  ///
  /// In en, this message translates to:
  /// **'H: '**
  String get growthHeightShort;

  /// No description provided for @growthHeadCircShort.
  ///
  /// In en, this message translates to:
  /// **'HC: '**
  String get growthHeadCircShort;

  /// No description provided for @visitLotBatchHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., LOT-2024-X1'**
  String get visitLotBatchHint;

  /// No description provided for @visitLotBatchShortHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. OPV-26B4'**
  String get visitLotBatchShortHint;

  /// No description provided for @visitLotBatchAltHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. LOT-2026-A1'**
  String get visitLotBatchAltHint;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @wilayahNotFoundError.
  ///
  /// In en, this message translates to:
  /// **'Region not found'**
  String get wilayahNotFoundError;

  /// No description provided for @childContraindicationEmpty.
  ///
  /// In en, this message translates to:
  /// **'No contraindication notes recorded.'**
  String get childContraindicationEmpty;

  /// No description provided for @immunizationDosesCompleted.
  ///
  /// In en, this message translates to:
  /// **'{administered} / {total} doses completed'**
  String immunizationDosesCompleted(int administered, int total);

  /// No description provided for @immunizationRecommendedAgeLabel.
  ///
  /// In en, this message translates to:
  /// **'Recommended age:'**
  String get immunizationRecommendedAgeLabel;

  /// No description provided for @immunizationMonthsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} months'**
  String immunizationMonthsCount(int count);

  /// No description provided for @immunizationExpectedScheduleLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected schedule:'**
  String get immunizationExpectedScheduleLabel;

  /// No description provided for @immunizationAdministeredDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Administered date:'**
  String get immunizationAdministeredDateLabel;

  /// No description provided for @immunizationDayStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Day status:'**
  String get immunizationDayStatusLabel;

  /// No description provided for @immunizationDaysLate.
  ///
  /// In en, this message translates to:
  /// **'{days} days late'**
  String immunizationDaysLate(int days);

  /// No description provided for @immunizationDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days} days left'**
  String immunizationDaysLeft(int days);

  /// No description provided for @immunizationAlreadyDue.
  ///
  /// In en, this message translates to:
  /// **'Already due'**
  String get immunizationAlreadyDue;

  /// No description provided for @immunizationGivenOn.
  ///
  /// In en, this message translates to:
  /// **'Given on {date}'**
  String immunizationGivenOn(String date);

  /// No description provided for @visitCommittedBy.
  ///
  /// In en, this message translates to:
  /// **'Committed by {name}'**
  String visitCommittedBy(String name);

  /// No description provided for @visitLotBadge.
  ///
  /// In en, this message translates to:
  /// **'Lot: {lotBatch}'**
  String visitLotBadge(String lotBatch);

  /// No description provided for @visitNoLot.
  ///
  /// In en, this message translates to:
  /// **'No lot'**
  String get visitNoLot;

  /// No description provided for @visitKipiFromImmunization.
  ///
  /// In en, this message translates to:
  /// **'From {vaccine} (Dose {dose})'**
  String visitKipiFromImmunization(String vaccine, int dose);

  /// No description provided for @guardiansNikLabel.
  ///
  /// In en, this message translates to:
  /// **'NIK'**
  String get guardiansNikLabel;

  /// No description provided for @guardiansPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get guardiansPhoneLabel;

  /// No description provided for @guardiansAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get guardiansAddressLabel;

  /// No description provided for @editChildOpenExistingShort.
  ///
  /// In en, this message translates to:
  /// **'Open Existing Record'**
  String get editChildOpenExistingShort;

  /// No description provided for @kmsQrLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load QR code.'**
  String get kmsQrLoadError;

  /// No description provided for @kmsBarcodeLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load barcode.'**
  String get kmsBarcodeLoadError;

  /// No description provided for @kmsCodeFallbackHint.
  ///
  /// In en, this message translates to:
  /// **'Use the Medical Record ID above if the code cannot be scanned.'**
  String get kmsCodeFallbackHint;

  /// No description provided for @kmsCopyMridSemantics.
  ///
  /// In en, this message translates to:
  /// **'Copy Medical Record ID {mrid}'**
  String kmsCopyMridSemantics(String mrid);

  /// No description provided for @kmsCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy Medical Record ID.'**
  String get kmsCopyFailed;

  /// No description provided for @scanOfflineNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Not Available Offline'**
  String get scanOfflineNotFoundTitle;

  /// No description provided for @scanOfflineNotFoundPrefix.
  ///
  /// In en, this message translates to:
  /// **'No cached record was found on this device for '**
  String get scanOfflineNotFoundPrefix;

  /// No description provided for @scanOfflineNotFoundHint.
  ///
  /// In en, this message translates to:
  /// **'Reconnect and retry to check the central registry, or record a walk-in visit.'**
  String get scanOfflineNotFoundHint;

  /// No description provided for @scanDosesRecorded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dose recorded} other{{count} doses recorded}}'**
  String scanDosesRecorded(int count);

  /// No description provided for @scanSeriesProgress.
  ///
  /// In en, this message translates to:
  /// **'{completed}/{total} series ({pct}%)'**
  String scanSeriesProgress(int completed, int total, int pct);

  /// No description provided for @scanDosesProgress.
  ///
  /// In en, this message translates to:
  /// **'{completed}/{total} doses ({pct}%)'**
  String scanDosesProgress(int completed, int total, int pct);

  /// No description provided for @scanPhoneCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy phone number.'**
  String get scanPhoneCopyFailed;

  /// No description provided for @commonRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get commonRefresh;

  /// No description provided for @schedulesStaffUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get schedulesStaffUnassigned;

  /// No description provided for @schedulesDateUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Date unavailable'**
  String get schedulesDateUnavailable;

  /// No description provided for @scheduleStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get scheduleStatusUnknown;

  /// No description provided for @schedulesPreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous Page'**
  String get schedulesPreviousPage;

  /// No description provided for @syncConflictsOfflineNotice.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Reconnect to retry queued changes.'**
  String get syncConflictsOfflineNotice;

  /// No description provided for @syncConflictsPausedNotice.
  ///
  /// In en, this message translates to:
  /// **'Sync is paused until you sign in again.'**
  String get syncConflictsPausedNotice;

  /// No description provided for @syncOutboxDiscardChildImpact.
  ///
  /// In en, this message translates to:
  /// **'Discarding registration for {childName} will also permanently delete {visitCount, plural, =0{no local visits} =1{1 queued local visit} other{{visitCount} queued local visits}} linked to this child.'**
  String syncOutboxDiscardChildImpact(String childName, int visitCount);

  /// No description provided for @syncDuplicateDoseSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'Queued Visit Immunizations'**
  String get syncDuplicateDoseSelectTitle;

  /// No description provided for @syncDuplicateDoseAmbiguousWarning.
  ///
  /// In en, this message translates to:
  /// **'No exact match was found between the queued doses and the server record. Select the specific dose(s) to remove or override.'**
  String get syncDuplicateDoseAmbiguousWarning;

  /// No description provided for @syncDuplicateDoseKipiWarning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 linked KIPI report will also be removed.} other{{count} linked KIPI reports will also be removed.}}'**
  String syncDuplicateDoseKipiWarning(int count);

  /// No description provided for @syncDuplicateDoseConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm immunization removal'**
  String get syncDuplicateDoseConfirmTitle;

  /// No description provided for @syncDuplicateDoseConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{kipiCount, plural, =0{Remove {doseCount} selected immunization dose(s) from this queued visit?} other{Remove {doseCount} selected immunization dose(s) and {kipiCount} linked KIPI report(s) from this queued visit?}}'**
  String syncDuplicateDoseConfirmBody(int doseCount, int kipiCount);

  /// No description provided for @syncVersionConflictNestedNotice.
  ///
  /// In en, this message translates to:
  /// **'Keep Server only updates top-level fields above. Local nested visit data ({summary}) will still be submitted unless you discard this local edit.'**
  String syncVersionConflictNestedNotice(String summary);

  /// No description provided for @syncVersionConflictNestedImmunizations.
  ///
  /// In en, this message translates to:
  /// **'{localCount} local vs {serverCount} server immunizations'**
  String syncVersionConflictNestedImmunizations(
    int localCount,
    int serverCount,
  );

  /// No description provided for @syncVersionConflictNestedGrowth.
  ///
  /// In en, this message translates to:
  /// **'growth measurement'**
  String get syncVersionConflictNestedGrowth;

  /// No description provided for @syncVersionConflictNestedKipi.
  ///
  /// In en, this message translates to:
  /// **'{localCount} local vs {serverCount} server KIPI reports'**
  String syncVersionConflictNestedKipi(int localCount, int serverCount);

  /// No description provided for @profileSignOutSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing pending changes…'**
  String get profileSignOutSyncing;

  /// No description provided for @profileSignOutSyncSuccess.
  ///
  /// In en, this message translates to:
  /// **'Pending changes synced.'**
  String get profileSignOutSyncSuccess;

  /// No description provided for @profileSignOutSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sync all changes. Resolve pending items or try again.'**
  String get profileSignOutSyncFailed;

  /// No description provided for @dbRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Local Database Unavailable'**
  String get dbRecoveryTitle;

  /// No description provided for @dbRecoveryBody.
  ///
  /// In en, this message translates to:
  /// **'Your encrypted local database could not be opened. Unsynced clinical records may still be stored on this device. Retry first before resetting local data.'**
  String get dbRecoveryBody;

  /// No description provided for @dbRecoveryResetButton.
  ///
  /// In en, this message translates to:
  /// **'Reset Local Data'**
  String get dbRecoveryResetButton;

  /// No description provided for @dbRecoveryRetryFailed.
  ///
  /// In en, this message translates to:
  /// **'Still unable to open the local database. Please try again or reset local data.'**
  String get dbRecoveryRetryFailed;

  /// No description provided for @dbRecoveryConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Local Data?'**
  String get dbRecoveryConfirmTitle;

  /// No description provided for @dbRecoveryConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete the local encrypted database and any unsynced Sync Outbox records on this device, then re-sync from the server.'**
  String get dbRecoveryConfirmBody;

  /// No description provided for @dbRecoveryConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Reset and Re-Sync'**
  String get dbRecoveryConfirmAction;

  /// No description provided for @dbRecoveryResetFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reset the local database. Please try again.'**
  String get dbRecoveryResetFailed;

  /// No description provided for @shellDbResetNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Local data was reset'**
  String get shellDbResetNoticeTitle;

  /// No description provided for @shellDbResetNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'Your workspace is being rebuilt from the server. Any previously unsynced changes were cleared.'**
  String get shellDbResetNoticeBody;

  /// No description provided for @connectivitySyncIncomplete.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Sync incomplete — 1 change still pending} other{Sync incomplete — {count} changes still pending}}'**
  String connectivitySyncIncomplete(int count);

  /// No description provided for @syncOutboxRetryItem.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get syncOutboxRetryItem;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
