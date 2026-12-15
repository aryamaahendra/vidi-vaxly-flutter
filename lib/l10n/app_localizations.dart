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
