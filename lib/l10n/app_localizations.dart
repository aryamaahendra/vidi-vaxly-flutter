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
  /// **'Vidi-Vaxly Clinical'**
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

  /// No description provided for @splashConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection Failed'**
  String get splashConnectionFailed;

  /// No description provided for @splashVerifyingSession.
  ///
  /// In en, this message translates to:
  /// **'Verifying clinical session...'**
  String get splashVerifyingSession;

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
  /// **'Mock authentication is enabled.\nDefault: kader.melati@vidi-vaxly.local'**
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
