import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('zh'),
  ];

  /// Application name shown in MaterialApp title
  ///
  /// In en, this message translates to:
  /// **'Hmm Console'**
  String get appTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageFollowSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get settingsLanguageFollowSystem;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// Always rendered in the native script so Chinese users recognize it regardless of current locale
  ///
  /// In en, this message translates to:
  /// **'中文'**
  String get settingsLanguageChinese;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsAppearanceSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsAppearanceSystem;

  /// No description provided for @settingsAppearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsAppearanceLight;

  /// No description provided for @settingsAppearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsAppearanceDark;

  /// No description provided for @settingsDataStorage.
  ///
  /// In en, this message translates to:
  /// **'Data Storage'**
  String get settingsDataStorage;

  /// No description provided for @settingsStorageMode.
  ///
  /// In en, this message translates to:
  /// **'Storage Mode'**
  String get settingsStorageMode;

  /// No description provided for @settingsCloudProvider.
  ///
  /// In en, this message translates to:
  /// **'Cloud Provider'**
  String get settingsCloudProvider;

  /// No description provided for @settingsSignInOneDrive.
  ///
  /// In en, this message translates to:
  /// **'Sign in to OneDrive'**
  String get settingsSignInOneDrive;

  /// No description provided for @settingsSignOutOneDrive.
  ///
  /// In en, this message translates to:
  /// **'Sign out of OneDrive'**
  String get settingsSignOutOneDrive;

  /// No description provided for @oneDriveChooseFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your Hmm data in OneDrive'**
  String get oneDriveChooseFolderTitle;

  /// No description provided for @oneDriveFolderModified.
  ///
  /// In en, this message translates to:
  /// **'Last changed {date}'**
  String oneDriveFolderModified(String date);

  /// No description provided for @settingsSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get settingsSyncNow;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @settingsLauncher.
  ///
  /// In en, this message translates to:
  /// **'Launcher'**
  String get settingsLauncher;

  /// No description provided for @settingsLauncherSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pin favorites and set search aliases'**
  String get settingsLauncherSubtitle;

  /// No description provided for @settingsGeoCapture.
  ///
  /// In en, this message translates to:
  /// **'Add location to new notes'**
  String get settingsGeoCapture;

  /// No description provided for @settingsGeoCaptureSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture your location when you create a note'**
  String get settingsGeoCaptureSubtitle;

  /// No description provided for @settingsQuickPanel.
  ///
  /// In en, this message translates to:
  /// **'Quick access panel'**
  String get settingsQuickPanel;

  /// No description provided for @settingsQuickPanelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Long-press the bottom-right corner for Home & quick Sync'**
  String get settingsQuickPanelSubtitle;

  /// No description provided for @settingsQuickPanelReplay.
  ///
  /// In en, this message translates to:
  /// **'Show me how'**
  String get settingsQuickPanelReplay;

  /// No description provided for @settingsQuickPanelReplaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Replay the quick-access hint'**
  String get settingsQuickPanelReplaySubtitle;

  /// No description provided for @settingsSwitchedToMode.
  ///
  /// In en, this message translates to:
  /// **'Switched to {mode}. Restart app to apply.'**
  String settingsSwitchedToMode(String mode);

  /// Developer-facing build configuration error. The flag name and file path are literal and must not be translated.
  ///
  /// In en, this message translates to:
  /// **'OneDrive client ID not set. Rebuild with --dart-define=ONEDRIVE_CLIENT_ID=<app-id> (see docs/cloud_storage_setup.md §1).'**
  String get settingsOneDriveClientIdMissing;

  /// No description provided for @settingsAuthStateError.
  ///
  /// In en, this message translates to:
  /// **'Auth state error: {error}'**
  String settingsAuthStateError(String error);

  /// No description provided for @settingsDatabaseLocation.
  ///
  /// In en, this message translates to:
  /// **'Database Location'**
  String get settingsDatabaseLocation;

  /// No description provided for @settingsChangeLocation.
  ///
  /// In en, this message translates to:
  /// **'Change Location'**
  String get settingsChangeLocation;

  /// No description provided for @settingsResetToDefault.
  ///
  /// In en, this message translates to:
  /// **'Reset to Default'**
  String get settingsResetToDefault;

  /// No description provided for @settingsChooseDatabaseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose database folder'**
  String get settingsChooseDatabaseFolder;

  /// No description provided for @settingsDatabaseLocationSet.
  ///
  /// In en, this message translates to:
  /// **'Database location set to {path}. Restart app to apply.'**
  String settingsDatabaseLocationSet(String path);

  /// No description provided for @settingsDatabaseLocationReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to default location. Restart app to apply.'**
  String get settingsDatabaseLocationReset;

  /// No description provided for @settingsGenericError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String settingsGenericError(String error);

  /// No description provided for @settingsChooseVaultFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose vault folder (e.g. inside your OneDrive)'**
  String get settingsChooseVaultFolder;

  /// No description provided for @settingsVaultFolderSet.
  ///
  /// In en, this message translates to:
  /// **'Vault folder set to {path}/vault. New photos will land there.'**
  String settingsVaultFolderSet(String path);

  /// No description provided for @settingsVaultFolderReset.
  ///
  /// In en, this message translates to:
  /// **'Vault folder reset to default (app docs). cloudStorage byte sync will not work until you choose a folder.'**
  String get settingsVaultFolderReset;

  /// No description provided for @settingsVaultFolderLabel.
  ///
  /// In en, this message translates to:
  /// **'Vault folder (for photos)'**
  String get settingsVaultFolderLabel;

  /// No description provided for @settingsVaultFolderHelper.
  ///
  /// In en, this message translates to:
  /// **'Point this inside your OneDrive folder so vehicle photos sync across devices automatically.'**
  String get settingsVaultFolderHelper;

  /// No description provided for @settingsVaultFolderDefault.
  ///
  /// In en, this message translates to:
  /// **'Default (app sandbox — no cross-device sync)'**
  String get settingsVaultFolderDefault;

  /// No description provided for @settingsVaultPathError.
  ///
  /// In en, this message translates to:
  /// **'Vault path error: {error}'**
  String settingsVaultPathError(String error);

  /// No description provided for @settingsChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose Folder'**
  String get settingsChooseFolder;

  /// No description provided for @settingsCleanUpPhotos.
  ///
  /// In en, this message translates to:
  /// **'Clean up unused photos'**
  String get settingsCleanUpPhotos;

  /// No description provided for @settingsCleanUpNone.
  ///
  /// In en, this message translates to:
  /// **'No unused photo files to clean up.'**
  String get settingsCleanUpNone;

  /// No description provided for @settingsCleanUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Clean up unused photos?'**
  String get settingsCleanUpTitle;

  /// No description provided for @settingsCleanUpBody.
  ///
  /// In en, this message translates to:
  /// **'Found {count, plural, =1{1 unused file} other{{count} unused files}} ({size}) left behind by cancelled or replaced photo picks. These are not referenced by any vehicle and can be safely deleted.'**
  String settingsCleanUpBody(int count, String size);

  /// No description provided for @settingsCleanUpDone.
  ///
  /// In en, this message translates to:
  /// **'Reclaimed {count, plural, =1{1 file} other{{count} files}} ({size}).'**
  String settingsCleanUpDone(int count, String size);

  /// No description provided for @settingsCleanUpFailed.
  ///
  /// In en, this message translates to:
  /// **'Clean-up failed: {error}'**
  String settingsCleanUpFailed(String error);

  /// No description provided for @settingsSignedInOneDrive.
  ///
  /// In en, this message translates to:
  /// **'Signed in to OneDrive'**
  String get settingsSignedInOneDrive;

  /// No description provided for @settingsSignInOneDriveFailed.
  ///
  /// In en, this message translates to:
  /// **'OneDrive sign-in failed: {error}'**
  String settingsSignInOneDriveFailed(String error);

  /// No description provided for @settingsSignedOutOneDrive.
  ///
  /// In en, this message translates to:
  /// **'Signed out of OneDrive'**
  String get settingsSignedOutOneDrive;

  /// No description provided for @settingsSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get settingsSyncing;

  /// No description provided for @settingsSyncSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Synced — pushed {pushed} / pulled {pulled} notes'**
  String settingsSyncSucceeded(int pushed, int pulled);

  /// No description provided for @settingsSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed: {error}'**
  String settingsSyncFailed(String error);

  /// No description provided for @settingsSyncOver.
  ///
  /// In en, this message translates to:
  /// **'Sync over'**
  String get settingsSyncOver;

  /// No description provided for @settingsSyncWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'WiFi only'**
  String get settingsSyncWifiOnly;

  /// No description provided for @settingsSyncWifiOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync waits for WiFi. Manual \"Sync now\" asks first when you\'re on cellular.'**
  String get settingsSyncWifiOnlySubtitle;

  /// No description provided for @settingsSyncAnyNetwork.
  ///
  /// In en, this message translates to:
  /// **'Any network'**
  String get settingsSyncAnyNetwork;

  /// No description provided for @settingsSyncAnyNetworkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync may use cellular data. You pay for any overage.'**
  String get settingsSyncAnyNetworkSubtitle;

  /// No description provided for @settingsVehicleInformation.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Information'**
  String get settingsVehicleInformation;

  /// No description provided for @settingsShowRegistration.
  ///
  /// In en, this message translates to:
  /// **'Show Registration card'**
  String get settingsShowRegistration;

  /// No description provided for @settingsShowRegistrationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off if your jurisdiction no longer requires periodic vehicle-registration renewal (e.g. Ontario retired the renewal sticker in 2022).'**
  String get settingsShowRegistrationSubtitle;

  /// No description provided for @settingsGasLogDefaults.
  ///
  /// In en, this message translates to:
  /// **'Gas Log Defaults'**
  String get settingsGasLogDefaults;

  /// No description provided for @settingsDistanceUnit.
  ///
  /// In en, this message translates to:
  /// **'Distance Unit'**
  String get settingsDistanceUnit;

  /// No description provided for @settingsFuelUnit.
  ///
  /// In en, this message translates to:
  /// **'Fuel Unit'**
  String get settingsFuelUnit;

  /// No description provided for @settingsCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get settingsCurrency;

  /// No description provided for @unitMile.
  ///
  /// In en, this message translates to:
  /// **'Mile'**
  String get unitMile;

  /// Display name only. The persisted/API value stays the literal 'Kilometer' in DistanceUnit.apiValue and must never be translated.
  ///
  /// In en, this message translates to:
  /// **'Kilometer'**
  String get unitKilometer;

  /// No description provided for @unitGallon.
  ///
  /// In en, this message translates to:
  /// **'Gallon'**
  String get unitGallon;

  /// No description provided for @unitLiter.
  ///
  /// In en, this message translates to:
  /// **'Liter'**
  String get unitLiter;

  /// No description provided for @dataModeLocal.
  ///
  /// In en, this message translates to:
  /// **'Local (Offline)'**
  String get dataModeLocal;

  /// No description provided for @dataModeLocalDescription.
  ///
  /// In en, this message translates to:
  /// **'Your data stays on this device. No sync, no account needed.'**
  String get dataModeLocalDescription;

  /// No description provided for @dataModeCloudStorage.
  ///
  /// In en, this message translates to:
  /// **'Cloud Storage'**
  String get dataModeCloudStorage;

  /// No description provided for @dataModeCloudStorageDescription.
  ///
  /// In en, this message translates to:
  /// **'Data is stored locally and synced to your personal cloud account (OneDrive).'**
  String get dataModeCloudStorageDescription;

  /// No description provided for @dataModeCloudApi.
  ///
  /// In en, this message translates to:
  /// **'Cloud (API)'**
  String get dataModeCloudApi;

  /// No description provided for @dataModeCloudApiDescription.
  ///
  /// In en, this message translates to:
  /// **'Data is stored locally and synced with the Hmm backend API.'**
  String get dataModeCloudApiDescription;

  /// No description provided for @vaultSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure Vault'**
  String get vaultSectionTitle;

  /// No description provided for @vaultSetUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up Secure Vault'**
  String get vaultSetUpTitle;

  /// No description provided for @vaultSetUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypt sensitive attachments (e.g. registration, VIN photos) with a passphrase'**
  String get vaultSetUpSubtitle;

  /// No description provided for @vaultLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure Vault — locked'**
  String get vaultLockedTitle;

  /// No description provided for @vaultLockedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock to view or add sensitive attachments'**
  String get vaultLockedSubtitle;

  /// No description provided for @vaultUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get vaultUnlock;

  /// No description provided for @vaultOnTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure Vault — on'**
  String get vaultOnTitle;

  /// No description provided for @vaultOnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sensitive attachments are unlocked on this device'**
  String get vaultOnSubtitle;

  /// No description provided for @vaultLockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock now'**
  String get vaultLockNow;

  /// No description provided for @vaultNeedsResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure Vault — needs reset'**
  String get vaultNeedsResetTitle;

  /// No description provided for @vaultNeedsResetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The vault configuration could not be read and must be reset'**
  String get vaultNeedsResetSubtitle;

  /// No description provided for @vaultResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Secure Vault'**
  String get vaultResetTitle;

  /// No description provided for @vaultResetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot your passphrase? Reset erases the vault'**
  String get vaultResetSubtitle;

  /// No description provided for @vaultIncorrectPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Incorrect passphrase.'**
  String get vaultIncorrectPassphrase;

  /// No description provided for @vaultPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Passphrase'**
  String get vaultPassphrase;

  /// No description provided for @vaultConfirmPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Confirm passphrase'**
  String get vaultConfirmPassphrase;

  /// No description provided for @vaultForgotWarning.
  ///
  /// In en, this message translates to:
  /// **'If you forget this passphrase, these files cannot be recovered.'**
  String get vaultForgotWarning;

  /// No description provided for @vaultPassphrasesDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passphrases do not match.'**
  String get vaultPassphrasesDoNotMatch;

  /// No description provided for @vaultSetUpAction.
  ///
  /// In en, this message translates to:
  /// **'Set Up'**
  String get vaultSetUpAction;

  /// No description provided for @vaultUnlockDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock Secure Vault'**
  String get vaultUnlockDialogTitle;

  /// {token} is the literal word the user must type. It stays untranslated in every locale so the typed value matches on any keyboard.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes every file in the Secure Vault. This can\'t be undone. Type {token} to confirm.'**
  String vaultResetWarning(String token);

  /// No description provided for @vaultResetTypeToken.
  ///
  /// In en, this message translates to:
  /// **'Type {token}'**
  String vaultResetTypeToken(String token);

  /// No description provided for @syncStatusSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing now…'**
  String get syncStatusSyncing;

  /// No description provided for @syncStatusFailing.
  ///
  /// In en, this message translates to:
  /// **'Sync failing — last {count} attempts'**
  String syncStatusFailing(int count);

  /// No description provided for @syncStatusWaitingWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for WiFi to sync'**
  String get syncStatusWaitingWifi;

  /// No description provided for @syncStatusLastFailed.
  ///
  /// In en, this message translates to:
  /// **'Last sync failed'**
  String get syncStatusLastFailed;

  /// No description provided for @commonCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get commonCopy;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @syncErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync error'**
  String get syncErrorTitle;

  /// No description provided for @syncErrorCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get syncErrorCopied;

  /// {when} is a relative time such as 'just now' or '5 minutes ago'
  ///
  /// In en, this message translates to:
  /// **'Synced {when}'**
  String syncStatusSynced(String when);

  /// No description provided for @syncStatusNever.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncStatusNever;

  /// No description provided for @syncRelativeJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get syncRelativeJustNow;

  /// No description provided for @syncRelativeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{count} minutes ago}}'**
  String syncRelativeMinutes(int count);

  /// No description provided for @syncRelativeHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String syncRelativeHours(int count);

  /// No description provided for @syncRelativeDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String syncRelativeDays(int count);

  /// No description provided for @syncCellularTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync over cellular?'**
  String get syncCellularTitle;

  /// No description provided for @syncCellularBody.
  ///
  /// In en, this message translates to:
  /// **'Your network policy is set to \"WiFi only\", but you tapped Sync now. Proceeding will use cellular data.'**
  String get syncCellularBody;

  /// No description provided for @syncAnyway.
  ///
  /// In en, this message translates to:
  /// **'Sync anyway'**
  String get syncAnyway;

  /// No description provided for @syncSheetSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String syncSheetSignedInAs(String email);

  /// No description provided for @syncSheetSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get syncSheetSignInAgain;

  /// No description provided for @syncSheetSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncSheetSyncNow;

  /// No description provided for @syncSheetAuthExpired.
  ///
  /// In en, this message translates to:
  /// **'Your Hmm sign-in has expired. Sign in again to resume syncing.'**
  String get syncSheetAuthExpired;

  /// No description provided for @catalogGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get catalogGeneral;

  /// No description provided for @catalogGasLog.
  ///
  /// In en, this message translates to:
  /// **'Gas Log'**
  String get catalogGasLog;

  /// No description provided for @catalogAutomobile.
  ///
  /// In en, this message translates to:
  /// **'Automobile'**
  String get catalogAutomobile;

  /// No description provided for @catalogInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get catalogInsurance;

  /// No description provided for @catalogScheduledService.
  ///
  /// In en, this message translates to:
  /// **'Scheduled Service'**
  String get catalogScheduledService;

  /// No description provided for @catalogServiceRecord.
  ///
  /// In en, this message translates to:
  /// **'Service Record'**
  String get catalogServiceRecord;

  /// No description provided for @catalogNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get catalogNote;

  /// No description provided for @domainAutomobile.
  ///
  /// In en, this message translates to:
  /// **'Automobile'**
  String get domainAutomobile;

  /// No description provided for @domainGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get domainGeneral;

  /// No description provided for @domainOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get domainOther;

  /// No description provided for @notesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesTitle;

  /// No description provided for @notesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get notesSearchHint;

  /// No description provided for @notesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your notes'**
  String get notesLoadFailed;

  /// No description provided for @notesAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notesAll;

  /// No description provided for @notesPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a note'**
  String get notesPickTitle;

  /// No description provided for @notesSelectNote.
  ///
  /// In en, this message translates to:
  /// **'Select a note'**
  String get notesSelectNote;

  /// No description provided for @notesNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get notesNone;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesEmpty;

  /// No description provided for @notesNoUnattached.
  ///
  /// In en, this message translates to:
  /// **'No unattached notes'**
  String get notesNoUnattached;

  /// No description provided for @notesNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No notes match “{query}”'**
  String notesNoMatches(String query);

  /// No description provided for @notesSearchNotes.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get notesSearchNotes;

  /// No description provided for @notesLinkedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Linked note unavailable'**
  String get notesLinkedUnavailable;

  /// No description provided for @notesGenericFailure.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String notesGenericFailure(String error);

  /// No description provided for @notesSubjectRequired.
  ///
  /// In en, this message translates to:
  /// **'Subject is required'**
  String get notesSubjectRequired;

  /// No description provided for @notesTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get notesTitleHint;

  /// No description provided for @notesBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Start writing…'**
  String get notesBodyHint;

  /// No description provided for @notesDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get notesDone;

  /// No description provided for @notesRemoveStoredImagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove stored images?'**
  String get notesRemoveStoredImagesTitle;

  /// No description provided for @notesKeepAttached.
  ///
  /// In en, this message translates to:
  /// **'Keep attached'**
  String get notesKeepAttached;

  /// No description provided for @notesDeletedElsewhereTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleted on another device'**
  String get notesDeletedElsewhereTitle;

  /// No description provided for @notesDeletedElsewhereBody.
  ///
  /// In en, this message translates to:
  /// **'This note was deleted on another device while you were editing it. Restore it with your changes, or discard your changes and leave it in Recently Deleted.'**
  String get notesDeletedElsewhereBody;

  /// No description provided for @notesDeletedElsewhereRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore and save'**
  String get notesDeletedElsewhereRestore;

  /// No description provided for @notesDeletedElsewhereDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get notesDeletedElsewhereDiscard;

  /// No description provided for @notesEditAction.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get notesEditAction;

  /// No description provided for @notesViewRaw.
  ///
  /// In en, this message translates to:
  /// **'View raw content'**
  String get notesViewRaw;

  /// No description provided for @notesRawContentTitle.
  ///
  /// In en, this message translates to:
  /// **'Raw content'**
  String get notesRawContentTitle;

  /// No description provided for @notesSubsystemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Subsystems'**
  String get notesSubsystemsTitle;

  /// Display label for the Automobile subsystem anchor. The anchor note's stored SUBJECT stays the English literal 'Automobile' (see features/notes/data/subsystem_anchor.dart) — only this label is translated.
  ///
  /// In en, this message translates to:
  /// **'Automobile'**
  String get notesSubsystemAutomobile;

  /// No description provided for @notesRecordMicPermission.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission needed to record'**
  String get notesRecordMicPermission;

  /// No description provided for @notesRecordStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start recording'**
  String get notesRecordStartFailed;

  /// No description provided for @notesRecordTooLong.
  ///
  /// In en, this message translates to:
  /// **'Recording is too long; please record a shorter one'**
  String get notesRecordTooLong;

  /// No description provided for @notesRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording…  {time}'**
  String notesRecording(String time);

  /// No description provided for @notesRecordStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get notesRecordStop;

  /// No description provided for @notesVaultSetUpPrompt.
  ///
  /// In en, this message translates to:
  /// **'Set up Secure Vault in Settings to view this image.'**
  String get notesVaultSetUpPrompt;

  /// No description provided for @attachmentPhotoLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load photo'**
  String get attachmentPhotoLoadFailed;

  /// No description provided for @cheatsheetWalletTitle.
  ///
  /// In en, this message translates to:
  /// **'Cheatsheets'**
  String get cheatsheetWalletTitle;

  /// No description provided for @cheatsheetNew.
  ///
  /// In en, this message translates to:
  /// **'New cheatsheet'**
  String get cheatsheetNew;

  /// No description provided for @cheatsheetLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your cheatsheets.'**
  String get cheatsheetLoadFailed;

  /// No description provided for @cheatsheetEmpty.
  ///
  /// In en, this message translates to:
  /// **'No cheatsheets yet. Tap + to make one.'**
  String get cheatsheetEmpty;

  /// No description provided for @cheatsheetSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search cheatsheets'**
  String get cheatsheetSearchHint;

  /// No description provided for @cheatsheetNoMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that search.'**
  String get cheatsheetNoMatches;

  /// No description provided for @cheatsheetGone.
  ///
  /// In en, this message translates to:
  /// **'That cheatsheet no longer exists.'**
  String get cheatsheetGone;

  /// No description provided for @cheatsheetSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this cheatsheet.'**
  String get cheatsheetSaveFailed;

  /// No description provided for @cheatsheetDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete this cheatsheet.'**
  String get cheatsheetDeleteFailed;

  /// No description provided for @cheatsheetDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this cheatsheet?'**
  String get cheatsheetDeleteTitle;

  /// No description provided for @cheatsheetEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit cheatsheet'**
  String get cheatsheetEditTooltip;

  /// No description provided for @cheatsheetDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete cheatsheet'**
  String get cheatsheetDeleteTooltip;

  /// No description provided for @cheatsheetOpenSource.
  ///
  /// In en, this message translates to:
  /// **'Open source'**
  String get cheatsheetOpenSource;

  /// No description provided for @cheatsheetOpenSourceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open the source note'**
  String get cheatsheetOpenSourceTooltip;

  /// No description provided for @cheatsheetOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open that.'**
  String get cheatsheetOpenFailed;

  /// No description provided for @cheatsheetTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get cheatsheetTitleLabel;

  /// No description provided for @cheatsheetWalletGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Wallet group'**
  String get cheatsheetWalletGroupLabel;

  /// No description provided for @cheatsheetNewRow.
  ///
  /// In en, this message translates to:
  /// **'New row'**
  String get cheatsheetNewRow;

  /// No description provided for @cheatsheetAddRow.
  ///
  /// In en, this message translates to:
  /// **'Add row'**
  String get cheatsheetAddRow;

  /// No description provided for @cheatsheetTapToBind.
  ///
  /// In en, this message translates to:
  /// **'Tap to bind'**
  String get cheatsheetTapToBind;

  /// No description provided for @cheatsheetStartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Start empty'**
  String get cheatsheetStartEmpty;

  /// No description provided for @cheatsheetRemoveRow.
  ///
  /// In en, this message translates to:
  /// **'Remove this row'**
  String get cheatsheetRemoveRow;

  /// No description provided for @cheatsheetSourceLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load notes: {error}'**
  String cheatsheetSourceLoadFailed(String error);

  /// No description provided for @cheatsheetSourceEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes to reference yet.'**
  String get cheatsheetSourceEmpty;

  /// No description provided for @cheatsheetSourceNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No notes match that search.'**
  String get cheatsheetSourceNoMatches;

  /// No description provided for @cheatsheetSourceBack.
  ///
  /// In en, this message translates to:
  /// **'Back to the note list'**
  String get cheatsheetSourceBack;

  /// No description provided for @cheatsheetWholeNote.
  ///
  /// In en, this message translates to:
  /// **'The whole note'**
  String get cheatsheetWholeNote;

  /// No description provided for @cheatsheetSourceImages.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get cheatsheetSourceImages;

  /// No description provided for @cheatsheetImageSummary.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get cheatsheetImageSummary;

  /// No description provided for @cheatsheetSourceSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get cheatsheetSourceSearchHint;

  /// No description provided for @cheatsheetSourceOther.
  ///
  /// In en, this message translates to:
  /// **'Other notes'**
  String get cheatsheetSourceOther;

  /// Heading over the notes ranked first for a vehicle-domain card. SourceDomain carries an id, not this copy.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get cheatsheetSourceDomainVehicle;

  /// Heading over the contact notes ranked first for a Health Info card. SourceDomain carries an id, not this copy.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get cheatsheetSourceDomainContacts;

  /// No description provided for @cheatsheetGroupVehicle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get cheatsheetGroupVehicle;

  /// No description provided for @cheatsheetGroupHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get cheatsheetGroupHealth;

  /// No description provided for @cheatsheetGroupReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get cheatsheetGroupReference;

  /// No description provided for @cheatsheetGroupUngrouped.
  ///
  /// In en, this message translates to:
  /// **'Ungrouped'**
  String get cheatsheetGroupUngrouped;

  /// No description provided for @cheatsheetTemplateAccidentClaim.
  ///
  /// In en, this message translates to:
  /// **'Accident Claim'**
  String get cheatsheetTemplateAccidentClaim;

  /// No description provided for @cheatsheetTemplateHealthInfo.
  ///
  /// In en, this message translates to:
  /// **'Health Info'**
  String get cheatsheetTemplateHealthInfo;

  /// No description provided for @cheatsheetTemplateDocument.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get cheatsheetTemplateDocument;

  /// No description provided for @cheatsheetTemplateBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get cheatsheetTemplateBlank;

  /// No description provided for @cheatsheetRowPlate.
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get cheatsheetRowPlate;

  /// No description provided for @cheatsheetRowVin.
  ///
  /// In en, this message translates to:
  /// **'VIN'**
  String get cheatsheetRowVin;

  /// No description provided for @cheatsheetRowInsurer.
  ///
  /// In en, this message translates to:
  /// **'Insurer'**
  String get cheatsheetRowInsurer;

  /// No description provided for @cheatsheetRowPolicyNumber.
  ///
  /// In en, this message translates to:
  /// **'Policy #'**
  String get cheatsheetRowPolicyNumber;

  /// No description provided for @cheatsheetRowDriver.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get cheatsheetRowDriver;

  /// No description provided for @cheatsheetRowPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get cheatsheetRowPhone;

  /// No description provided for @cheatsheetRowAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get cheatsheetRowAddress;

  /// No description provided for @cheatsheetRowLicencePhoto.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence'**
  String get cheatsheetRowLicencePhoto;

  /// No description provided for @cheatsheetRowInsuranceCard.
  ///
  /// In en, this message translates to:
  /// **'Insurance card'**
  String get cheatsheetRowInsuranceCard;

  /// No description provided for @cheatsheetRowPerson.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get cheatsheetRowPerson;

  /// No description provided for @cheatsheetRowFamilyDoctor.
  ///
  /// In en, this message translates to:
  /// **'Family doctor'**
  String get cheatsheetRowFamilyDoctor;

  /// No description provided for @cheatsheetRowDoctorPhone.
  ///
  /// In en, this message translates to:
  /// **'Doctor phone'**
  String get cheatsheetRowDoctorPhone;

  /// No description provided for @cheatsheetRowPharmacy.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy'**
  String get cheatsheetRowPharmacy;

  /// No description provided for @cheatsheetRowPharmacyPhone.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy phone'**
  String get cheatsheetRowPharmacyPhone;

  /// No description provided for @cheatsheetRowSection1.
  ///
  /// In en, this message translates to:
  /// **'Section 1'**
  String get cheatsheetRowSection1;

  /// No description provided for @cheatsheetTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{group} · {count, plural, =1{1 row} other{{count} rows}}'**
  String cheatsheetTileSubtitle(String group, int count);

  /// No description provided for @cheatsheetTileSemantics.
  ///
  /// In en, this message translates to:
  /// **'{title}, {group}, {count, plural, =1{1 row} other{{count} rows}}'**
  String cheatsheetTileSemantics(String title, String group, int count);

  /// No description provided for @cheatsheetChipAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get cheatsheetChipAll;

  /// No description provided for @cheatsheetLookTitle.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get cheatsheetLookTitle;

  /// No description provided for @cheatsheetLookTheme.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get cheatsheetLookTheme;

  /// No description provided for @cheatsheetLookPattern.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get cheatsheetLookPattern;

  /// No description provided for @cheatsheetLookIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get cheatsheetLookIcon;

  /// No description provided for @cheatsheetLookCover.
  ///
  /// In en, this message translates to:
  /// **'Cover photo'**
  String get cheatsheetLookCover;

  /// No description provided for @cheatsheetLookLayout.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get cheatsheetLookLayout;

  /// No description provided for @cheatsheetLookReset.
  ///
  /// In en, this message translates to:
  /// **'Reset look'**
  String get cheatsheetLookReset;

  /// No description provided for @cheatsheetLayoutFacts.
  ///
  /// In en, this message translates to:
  /// **'Facts'**
  String get cheatsheetLayoutFacts;

  /// No description provided for @cheatsheetLayoutKeyPoints.
  ///
  /// In en, this message translates to:
  /// **'Key points'**
  String get cheatsheetLayoutKeyPoints;

  /// No description provided for @cheatsheetThemeBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get cheatsheetThemeBlue;

  /// No description provided for @cheatsheetThemeGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get cheatsheetThemeGreen;

  /// No description provided for @cheatsheetThemeOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get cheatsheetThemeOrange;

  /// No description provided for @cheatsheetThemeRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get cheatsheetThemeRed;

  /// No description provided for @cheatsheetThemePurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get cheatsheetThemePurple;

  /// No description provided for @cheatsheetThemeTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get cheatsheetThemeTeal;

  /// No description provided for @cheatsheetThemePink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get cheatsheetThemePink;

  /// No description provided for @cheatsheetThemeAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get cheatsheetThemeAmber;

  /// No description provided for @cheatsheetThemeSlate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get cheatsheetThemeSlate;

  /// No description provided for @cheatsheetThemeIndigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get cheatsheetThemeIndigo;

  /// No description provided for @cheatsheetThemeBrown.
  ///
  /// In en, this message translates to:
  /// **'Brown'**
  String get cheatsheetThemeBrown;

  /// No description provided for @cheatsheetThemeBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get cheatsheetThemeBlack;

  /// No description provided for @cheatsheetPatternNone.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get cheatsheetPatternNone;

  /// No description provided for @cheatsheetPatternDots.
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get cheatsheetPatternDots;

  /// No description provided for @cheatsheetPatternStripes.
  ///
  /// In en, this message translates to:
  /// **'Stripes'**
  String get cheatsheetPatternStripes;

  /// No description provided for @cheatsheetPatternGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get cheatsheetPatternGrid;

  /// No description provided for @cheatsheetPatternWaves.
  ///
  /// In en, this message translates to:
  /// **'Waves'**
  String get cheatsheetPatternWaves;

  /// No description provided for @cheatsheetIconChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose icon'**
  String get cheatsheetIconChoose;

  /// No description provided for @cheatsheetCoverAdd.
  ///
  /// In en, this message translates to:
  /// **'Add cover'**
  String get cheatsheetCoverAdd;

  /// No description provided for @cheatsheetCoverChange.
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get cheatsheetCoverChange;

  /// No description provided for @cheatsheetCoverRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove cover'**
  String get cheatsheetCoverRemove;

  /// No description provided for @cheatsheetCoverCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get cheatsheetCoverCamera;

  /// No description provided for @cheatsheetCoverLibrary.
  ///
  /// In en, this message translates to:
  /// **'Choose from photos'**
  String get cheatsheetCoverLibrary;

  /// No description provided for @cheatsheetCoverScan.
  ///
  /// In en, this message translates to:
  /// **'Scan a document'**
  String get cheatsheetCoverScan;

  /// No description provided for @cheatsheetCoverFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add that photo.'**
  String get cheatsheetCoverFailed;

  /// No description provided for @cheatsheetEmojiPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose an emoji'**
  String get cheatsheetEmojiPickerTitle;

  /// No description provided for @cheatsheetEmojiSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search in English or Chinese'**
  String get cheatsheetEmojiSearchHint;

  /// No description provided for @cheatsheetEmojiCustomLabel.
  ///
  /// In en, this message translates to:
  /// **'Or type any emoji'**
  String get cheatsheetEmojiCustomLabel;

  /// No description provided for @cheatsheetEmojiUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get cheatsheetEmojiUse;

  /// No description provided for @cheatsheetEmojiInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter one emoji.'**
  String get cheatsheetEmojiInvalid;

  /// No description provided for @cheatsheetEmojiClear.
  ///
  /// In en, this message translates to:
  /// **'No emoji'**
  String get cheatsheetEmojiClear;

  /// No description provided for @cheatsheetEmojiNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No emoji match that search.'**
  String get cheatsheetEmojiNoMatches;

  /// No description provided for @cheatsheetEmojiGroupVehicle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get cheatsheetEmojiGroupVehicle;

  /// No description provided for @cheatsheetEmojiGroupHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get cheatsheetEmojiGroupHealth;

  /// No description provided for @cheatsheetEmojiGroupHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get cheatsheetEmojiGroupHome;

  /// No description provided for @cheatsheetEmojiGroupBooks.
  ///
  /// In en, this message translates to:
  /// **'Books & learning'**
  String get cheatsheetEmojiGroupBooks;

  /// No description provided for @cheatsheetEmojiGroupWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get cheatsheetEmojiGroupWork;

  /// No description provided for @cheatsheetEmojiGroupTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get cheatsheetEmojiGroupTravel;

  /// No description provided for @cheatsheetEmojiGroupMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get cheatsheetEmojiGroupMoney;

  /// No description provided for @cheatsheetEmojiGroupMisc.
  ///
  /// In en, this message translates to:
  /// **'Misc'**
  String get cheatsheetEmojiGroupMisc;

  /// No description provided for @cheatsheetRowEmojiTooltip.
  ///
  /// In en, this message translates to:
  /// **'Row emoji'**
  String get cheatsheetRowEmojiTooltip;

  /// No description provided for @cheatsheetTileProtectedSemantics.
  ///
  /// In en, this message translates to:
  /// **', protected'**
  String get cheatsheetTileProtectedSemantics;

  /// No description provided for @cheatsheetTileCoverLockedSemantics.
  ///
  /// In en, this message translates to:
  /// **', cover locked'**
  String get cheatsheetTileCoverLockedSemantics;

  /// No description provided for @launcherTitle.
  ///
  /// In en, this message translates to:
  /// **'Launcher'**
  String get launcherTitle;

  /// No description provided for @launcherPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned (drag to reorder)'**
  String get launcherPinned;

  /// No description provided for @launcherFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get launcherFavorites;

  /// No description provided for @launcherAliases.
  ///
  /// In en, this message translates to:
  /// **'Aliases'**
  String get launcherAliases;

  /// No description provided for @launcherNewAlias.
  ///
  /// In en, this message translates to:
  /// **'New alias (e.g. cs)'**
  String get launcherNewAlias;

  /// No description provided for @launcherDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get launcherDestination;

  /// No description provided for @launcherAddAlias.
  ///
  /// In en, this message translates to:
  /// **'Add alias'**
  String get launcherAddAlias;

  /// No description provided for @launcherNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching features'**
  String get launcherNoMatches;

  /// No description provided for @launcherTypeSlash.
  ///
  /// In en, this message translates to:
  /// **'Type / to jump to a feature'**
  String get launcherTypeSlash;

  /// No description provided for @launcherRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get launcherRecent;

  /// No description provided for @launcherAssistantStub.
  ///
  /// In en, this message translates to:
  /// **'Ask the assistant — coming soon.\nType / to jump to a feature.'**
  String get launcherAssistantStub;

  /// No description provided for @launcherSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Type / for features · ask AI (soon)'**
  String get launcherSearchHint;

  /// No description provided for @launcherAliasMapping.
  ///
  /// In en, this message translates to:
  /// **'\"{alias}\"  →  {destination}'**
  String launcherAliasMapping(String alias, String destination);

  /// No description provided for @launcherDestVehicles.
  ///
  /// In en, this message translates to:
  /// **'Vehicles'**
  String get launcherDestVehicles;

  /// No description provided for @launcherDestGasLog.
  ///
  /// In en, this message translates to:
  /// **'Gas Log'**
  String get launcherDestGasLog;

  /// No description provided for @launcherDestServiceLog.
  ///
  /// In en, this message translates to:
  /// **'Service Log'**
  String get launcherDestServiceLog;

  /// No description provided for @launcherDestScheduledServices.
  ///
  /// In en, this message translates to:
  /// **'Scheduled Services'**
  String get launcherDestScheduledServices;

  /// No description provided for @launcherDestInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get launcherDestInsurance;

  /// No description provided for @launcherDestVehicleNotes.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Notes'**
  String get launcherDestVehicleNotes;

  /// No description provided for @launcherDestNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get launcherDestNotes;

  /// No description provided for @launcherDestGasStations.
  ///
  /// In en, this message translates to:
  /// **'Gas Stations'**
  String get launcherDestGasStations;

  /// No description provided for @launcherDestCheatsheets.
  ///
  /// In en, this message translates to:
  /// **'Cheatsheets'**
  String get launcherDestCheatsheets;

  /// No description provided for @launcherDestSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get launcherDestSettings;

  /// No description provided for @authLogin.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get authLogin;

  /// No description provided for @authSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get authSignUp;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get authConfirmPassword;

  /// No description provided for @authUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get authUsername;

  /// No description provided for @authForgotPasswordPrompt.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get authForgotPasswordPrompt;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password'**
  String get authForgotPassword;

  /// No description provided for @authResendEmail.
  ///
  /// In en, this message translates to:
  /// **'Resend email'**
  String get authResendEmail;

  /// No description provided for @authGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get authGoogle;

  /// No description provided for @authApple.
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get authApple;

  /// No description provided for @dashboardSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get dashboardSettings;

  /// No description provided for @dashboardSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get dashboardSignOut;

  /// No description provided for @dashboardComingSoon.
  ///
  /// In en, this message translates to:
  /// **'{feature} coming soon...'**
  String dashboardComingSoon(String feature);

  /// No description provided for @dashboardLooksGood.
  ///
  /// In en, this message translates to:
  /// **'Looks good'**
  String get dashboardLooksGood;

  /// No description provided for @dashboardOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get dashboardOpenSettings;

  /// No description provided for @dashboardDataStorage.
  ///
  /// In en, this message translates to:
  /// **'Data storage'**
  String get dashboardDataStorage;

  /// No description provided for @dashboardDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get dashboardDistance;

  /// No description provided for @dashboardFuelVolume.
  ///
  /// In en, this message translates to:
  /// **'Fuel volume'**
  String get dashboardFuelVolume;

  /// No description provided for @dashboardCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get dashboardCurrency;

  /// No description provided for @dashboardWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome — quick start'**
  String get dashboardWelcome;

  /// No description provided for @dashboardDefaultsBlurb.
  ///
  /// In en, this message translates to:
  /// **'We picked these defaults for you. Change them in Settings if anything looks off.'**
  String get dashboardDefaultsBlurb;

  /// No description provided for @onboardingWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get onboardingWelcome;

  /// No description provided for @onboardingNewUser.
  ///
  /// In en, this message translates to:
  /// **'New to Hmm'**
  String get onboardingNewUser;

  /// No description provided for @onboardingNewUserSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start fresh on this device. Your data stays local until you turn on cloud sync in Settings.'**
  String get onboardingNewUserSubtitle;

  /// No description provided for @onboardingMigrating.
  ///
  /// In en, this message translates to:
  /// **'I already use Hmm on another device'**
  String get onboardingMigrating;

  /// No description provided for @onboardingMigratingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to OneDrive and pull your existing data + settings down to this device.'**
  String get onboardingMigratingSubtitle;

  /// No description provided for @onboardingHmmCloud.
  ///
  /// In en, this message translates to:
  /// **'Hmm cloud (server)'**
  String get onboardingHmmCloud;

  /// No description provided for @onboardingHmmCloudSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in or register a Hmm account; your data lives on the Hmm server.'**
  String get onboardingHmmCloudSubtitle;

  /// No description provided for @onboardingContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingContinue;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get onboardingSkip;

  /// No description provided for @receiptCloudAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Use Cloud AI for receipts?'**
  String get receiptCloudAiTitle;

  /// No description provided for @receiptCloudAiBody.
  ///
  /// In en, this message translates to:
  /// **'Your receipt photo or PDF will be uploaded to the Hmm server, which uses AI to read it and fill in the fields. On-device extraction keeps everything on your phone but can\'t read PDFs and won\'t itemize as accurately.'**
  String get receiptCloudAiBody;

  /// No description provided for @receiptEnableCloudAi.
  ///
  /// In en, this message translates to:
  /// **'Enable Cloud AI'**
  String get receiptEnableCloudAi;

  /// No description provided for @receiptOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On-device (private)'**
  String get receiptOnDevice;

  /// No description provided for @receiptCloudAi.
  ///
  /// In en, this message translates to:
  /// **'Hmm cloud AI'**
  String get receiptCloudAi;

  /// No description provided for @receiptProvider.
  ///
  /// In en, this message translates to:
  /// **'My AI provider'**
  String get receiptProvider;

  /// No description provided for @receiptProviderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Uses your own AI account. Reads photos, and PDFs when the provider supports them.'**
  String get receiptProviderSubtitle;

  /// No description provided for @receiptScanSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt scanning'**
  String get receiptScanSectionTitle;

  /// No description provided for @receiptScanSectionHint.
  ///
  /// In en, this message translates to:
  /// **'How a scanned receipt, business card or insurance pink slip is read. Hmm cloud AI reads receipts only; business cards and pink slips are then read on this device. The AI provider itself is picked in AI providers → Provider for receipts.'**
  String get receiptScanSectionHint;

  /// No description provided for @receiptProviderUsing.
  ///
  /// In en, this message translates to:
  /// **'Uses {name}. Change it in AI providers → Provider for receipts.'**
  String receiptProviderUsing(String name);

  /// No description provided for @aiProvidersReceiptsActive.
  ///
  /// In en, this message translates to:
  /// **'{name} · in use: Receipt scanning is set to My AI provider'**
  String aiProvidersReceiptsActive(String name);

  /// No description provided for @aiProvidersReceiptsInactive.
  ///
  /// In en, this message translates to:
  /// **'{name} · not in use: Receipt scanning is set to {mode}'**
  String aiProvidersReceiptsInactive(String name, String mode);

  /// No description provided for @recordsNeedsPdfProvider.
  ///
  /// In en, this message translates to:
  /// **'Needs Hmm cloud AI or a provider that reads PDFs (change in Settings)'**
  String get recordsNeedsPdfProvider;

  /// No description provided for @receiptOnDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reads photos on your phone. Nothing is uploaded. Can\'t read PDFs.'**
  String get receiptOnDeviceSubtitle;

  /// No description provided for @receiptCloudAiSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Service receipts are uploaded to the Hmm server for AI reading (reads PDFs, itemizes). Fuel receipts are read on your phone.'**
  String get receiptCloudAiSubtitle;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String commonError(String error);

  /// No description provided for @gasLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Gas Logs'**
  String get gasLogTitle;

  /// No description provided for @gasLogLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load gas logs'**
  String get gasLogLoadFailed;

  /// No description provided for @gasLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No gas logs yet'**
  String get gasLogEmpty;

  /// No description provided for @gasLogLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load More'**
  String get gasLogLoadMore;

  /// No description provided for @gasLogDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Gas Log'**
  String get gasLogDeleteTitle;

  /// No description provided for @gasLogDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this gas log?'**
  String get gasLogDeleteBody;

  /// No description provided for @gasLogDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Delete failed: {error}'**
  String gasLogDeleteFailed(String error);

  /// No description provided for @gasLogCreated.
  ///
  /// In en, this message translates to:
  /// **'Gas log created'**
  String get gasLogCreated;

  /// No description provided for @gasLogUpdated.
  ///
  /// In en, this message translates to:
  /// **'Gas log updated'**
  String get gasLogUpdated;

  /// {unit} is a unit symbol like mi or km — never translated, it comes from DistanceUnit.label
  ///
  /// In en, this message translates to:
  /// **'Odometer ({unit})'**
  String gasLogOdometer(String unit);

  /// No description provided for @gasLogDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance ({unit})'**
  String gasLogDistance(String unit);

  /// No description provided for @gasLogFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel ({unit})'**
  String gasLogFuel(String unit);

  /// No description provided for @gasLogUnitPrice.
  ///
  /// In en, this message translates to:
  /// **'Unit Price ({currency}/{unit})'**
  String gasLogUnitPrice(String currency, String unit);

  /// No description provided for @gasLogTotalPrice.
  ///
  /// In en, this message translates to:
  /// **'Total Price ({currency})'**
  String gasLogTotalPrice(String currency);

  /// No description provided for @gasLogFullTank.
  ///
  /// In en, this message translates to:
  /// **'Full Tank'**
  String get gasLogFullTank;

  /// No description provided for @gasLogComment.
  ///
  /// In en, this message translates to:
  /// **'Comment (optional)'**
  String get gasLogComment;

  /// No description provided for @gasLogSelectStation.
  ///
  /// In en, this message translates to:
  /// **'Please select or enter a gas station'**
  String get gasLogSelectStation;

  /// No description provided for @vehicleNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New Vehicle'**
  String get vehicleNewTitle;

  /// No description provided for @vehicleCreated.
  ///
  /// In en, this message translates to:
  /// **'Vehicle created'**
  String get vehicleCreated;

  /// No description provided for @vehicleUpdated.
  ///
  /// In en, this message translates to:
  /// **'Vehicle updated'**
  String get vehicleUpdated;

  /// No description provided for @vehicleNotFound.
  ///
  /// In en, this message translates to:
  /// **'Vehicle not found'**
  String get vehicleNotFound;

  /// No description provided for @vehicleInformation.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Information'**
  String get vehicleInformation;

  /// No description provided for @vehicleManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Vehicles'**
  String get vehicleManageTitle;

  /// No description provided for @vehicleSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Vehicle'**
  String get vehicleSelectTitle;

  /// No description provided for @vehicleManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get vehicleManage;

  /// No description provided for @vehicleManageVehicles.
  ///
  /// In en, this message translates to:
  /// **'Manage Vehicles'**
  String get vehicleManageVehicles;

  /// No description provided for @vehicleLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load vehicles'**
  String get vehicleLoadFailed;

  /// No description provided for @vehicleEmpty.
  ///
  /// In en, this message translates to:
  /// **'No vehicles yet'**
  String get vehicleEmpty;

  /// No description provided for @vehicleEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add your first vehicle.'**
  String get vehicleEmptyHint;

  /// No description provided for @vehicleNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No vehicles found'**
  String get vehicleNoneFound;

  /// No description provided for @vehicleNoneFoundHint.
  ///
  /// In en, this message translates to:
  /// **'Add a vehicle to get started.'**
  String get vehicleNoneFoundHint;

  /// No description provided for @vehicleAdd.
  ///
  /// In en, this message translates to:
  /// **'Add vehicle'**
  String get vehicleAdd;

  /// No description provided for @automobileHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Automobile'**
  String get automobileHubTitle;

  /// No description provided for @automobileHubVehicles.
  ///
  /// In en, this message translates to:
  /// **'Vehicles'**
  String get automobileHubVehicles;

  /// No description provided for @automobileHubLicenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence'**
  String get automobileHubLicenceTitle;

  /// No description provided for @automobileHubLicenceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add your driver\'s licence'**
  String get automobileHubLicenceAdd;

  /// No description provided for @automobileHubLicenceAddHint.
  ///
  /// In en, this message translates to:
  /// **'Scan the card or type it in'**
  String get automobileHubLicenceAddHint;

  /// No description provided for @automobileHubLicenceExpires.
  ///
  /// In en, this message translates to:
  /// **'expires {date}'**
  String automobileHubLicenceExpires(String date);

  /// No description provided for @automobileHubNoVehicles.
  ///
  /// In en, this message translates to:
  /// **'No vehicles yet'**
  String get automobileHubNoVehicles;

  /// No description provided for @automobileHubNoVehiclesHint.
  ///
  /// In en, this message translates to:
  /// **'Add a vehicle to keep its gas log, insurance and service records together.'**
  String get automobileHubNoVehiclesHint;

  /// No description provided for @automobileHubGasLogFor.
  ///
  /// In en, this message translates to:
  /// **'Gas log for {name}'**
  String automobileHubGasLogFor(String name);

  /// No description provided for @automobileHubNotesFor.
  ///
  /// In en, this message translates to:
  /// **'Notes for {name}'**
  String automobileHubNotesFor(String name);

  /// No description provided for @vehicleStatusUpdated.
  ///
  /// In en, this message translates to:
  /// **'Vehicle status updated'**
  String get vehicleStatusUpdated;

  /// No description provided for @vehicleActiveCount.
  ///
  /// In en, this message translates to:
  /// **'Active ({count})'**
  String vehicleActiveCount(int count);

  /// No description provided for @vehicleInactiveCount.
  ///
  /// In en, this message translates to:
  /// **'Inactive ({count})'**
  String vehicleInactiveCount(int count);

  /// No description provided for @vehicleVin.
  ///
  /// In en, this message translates to:
  /// **'VIN (17 characters)'**
  String get vehicleVin;

  /// No description provided for @vehicleMaker.
  ///
  /// In en, this message translates to:
  /// **'Maker'**
  String get vehicleMaker;

  /// No description provided for @vehicleBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get vehicleBrand;

  /// No description provided for @vehicleModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get vehicleModel;

  /// No description provided for @vehicleTrim.
  ///
  /// In en, this message translates to:
  /// **'Trim (optional)'**
  String get vehicleTrim;

  /// No description provided for @vehicleYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get vehicleYear;

  /// No description provided for @vehicleColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get vehicleColor;

  /// No description provided for @vehicleColorOptional.
  ///
  /// In en, this message translates to:
  /// **'Color (optional)'**
  String get vehicleColorOptional;

  /// No description provided for @vehiclePlate.
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get vehiclePlate;

  /// No description provided for @vehicleTankCapacity.
  ///
  /// In en, this message translates to:
  /// **'Tank Capacity (optional)'**
  String get vehicleTankCapacity;

  /// No description provided for @vehicleCityMpg.
  ///
  /// In en, this message translates to:
  /// **'City MPG'**
  String get vehicleCityMpg;

  /// No description provided for @vehicleHwyMpg.
  ///
  /// In en, this message translates to:
  /// **'Hwy MPG'**
  String get vehicleHwyMpg;

  /// No description provided for @vehicleCombinedMpg.
  ///
  /// In en, this message translates to:
  /// **'Combined'**
  String get vehicleCombinedMpg;

  /// No description provided for @vehicleMeterReading.
  ///
  /// In en, this message translates to:
  /// **'Meter Reading ({unit})'**
  String vehicleMeterReading(String unit);

  /// No description provided for @vehiclePurchasePrice.
  ///
  /// In en, this message translates to:
  /// **'Purchase Price ({currency})'**
  String vehiclePurchasePrice(String currency);

  /// No description provided for @vehicleNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get vehicleNotes;

  /// No description provided for @vehicleNotesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get vehicleNotesOptional;

  /// No description provided for @vehicleMileage.
  ///
  /// In en, this message translates to:
  /// **'Mileage'**
  String get vehicleMileage;

  /// No description provided for @vehicleRegistration.
  ///
  /// In en, this message translates to:
  /// **'Registration'**
  String get vehicleRegistration;

  /// No description provided for @vehicleRegistrationExpiry.
  ///
  /// In en, this message translates to:
  /// **'Registration Expiry'**
  String get vehicleRegistrationExpiry;

  /// No description provided for @vehicleInvalidMeterReading.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid meter reading'**
  String get vehicleInvalidMeterReading;

  /// No description provided for @vehiclePhotoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable'**
  String get vehiclePhotoUnavailable;

  /// No description provided for @vehiclePhotoPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not pick photo: {error}'**
  String vehiclePhotoPickFailed(String error);

  /// No description provided for @vehicleEditIdentityTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit vehicle identity?'**
  String get vehicleEditIdentityTitle;

  /// {action} is a localized verb such as Deactivate or Reactivate
  ///
  /// In en, this message translates to:
  /// **'{action} vehicle?'**
  String vehicleActionConfirm(String action);

  /// No description provided for @vehicleDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get vehicleDeactivate;

  /// No description provided for @vehicleReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get vehicleReactivate;

  /// No description provided for @vehicleDeactivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate vehicle?'**
  String get vehicleDeactivateTitle;

  /// No description provided for @vehicleReactivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Reactivate vehicle?'**
  String get vehicleReactivateTitle;

  /// Whole sentences per action rather than interpolating a verb — a verb slotted into a sentence does not survive translation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to deactivate {vehicle}?'**
  String vehicleDeactivateBody(String vehicle);

  /// No description provided for @vehicleReactivateBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to reactivate {vehicle}?'**
  String vehicleReactivateBody(String vehicle);

  /// No description provided for @stationDeactivateBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to deactivate \"{station}\"?'**
  String stationDeactivateBody(String station);

  /// No description provided for @stationReactivateBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to reactivate \"{station}\"?'**
  String stationReactivateBody(String station);

  /// No description provided for @stationDeactivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Deactivate station?'**
  String get stationDeactivateTitle;

  /// No description provided for @stationReactivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Reactivate station?'**
  String get stationReactivateTitle;

  /// No description provided for @stationTitle.
  ///
  /// In en, this message translates to:
  /// **'Gas Stations'**
  String get stationTitle;

  /// No description provided for @stationLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load gas stations'**
  String get stationLoadFailed;

  /// No description provided for @stationEmpty.
  ///
  /// In en, this message translates to:
  /// **'No gas stations yet'**
  String get stationEmpty;

  /// No description provided for @stationEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add your first gas station.'**
  String get stationEmptyHint;

  /// No description provided for @stationActionConfirm.
  ///
  /// In en, this message translates to:
  /// **'{action} station?'**
  String stationActionConfirm(String action);

  /// No description provided for @stationName.
  ///
  /// In en, this message translates to:
  /// **'Station Name'**
  String get stationName;

  /// No description provided for @stationHintCreate.
  ///
  /// In en, this message translates to:
  /// **'Type to create new station'**
  String get stationHintCreate;

  /// No description provided for @stationHintSelect.
  ///
  /// In en, this message translates to:
  /// **'Select or type new station'**
  String get stationHintSelect;

  /// No description provided for @stationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Station Name *'**
  String get stationNameRequired;

  /// No description provided for @stationAdd.
  ///
  /// In en, this message translates to:
  /// **'Add station'**
  String get stationAdd;

  /// No description provided for @stationAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get stationAddress;

  /// No description provided for @stationCityRequired.
  ///
  /// In en, this message translates to:
  /// **'City *'**
  String get stationCityRequired;

  /// No description provided for @stationStateProvince.
  ///
  /// In en, this message translates to:
  /// **'State/Province'**
  String get stationStateProvince;

  /// No description provided for @stationCountryRequired.
  ///
  /// In en, this message translates to:
  /// **'Country *'**
  String get stationCountryRequired;

  /// No description provided for @stationPostalCode.
  ///
  /// In en, this message translates to:
  /// **'Zip/Postal Code'**
  String get stationPostalCode;

  /// No description provided for @stationDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get stationDescription;

  /// No description provided for @stationCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create station: {error}'**
  String stationCreateFailed(String error);

  /// No description provided for @stationUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update station: {error}'**
  String stationUpdateFailed(String error);

  /// No description provided for @stationLocationCaptured.
  ///
  /// In en, this message translates to:
  /// **'Location and address captured'**
  String get stationLocationCaptured;

  /// No description provided for @stationLocationNoAddress.
  ///
  /// In en, this message translates to:
  /// **'Location captured (address lookup unavailable)'**
  String get stationLocationNoAddress;

  /// No description provided for @stationLocationDenied.
  ///
  /// In en, this message translates to:
  /// **'Could not get location. Check permissions.'**
  String get stationLocationDenied;

  /// No description provided for @stationLocationError.
  ///
  /// In en, this message translates to:
  /// **'Location error: {error}'**
  String stationLocationError(String error);

  /// No description provided for @stationSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to {action} station: {error}'**
  String stationSaveFailed(String action, String error);

  /// No description provided for @sectionIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity'**
  String get sectionIdentity;

  /// No description provided for @sectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get sectionAppearance;

  /// No description provided for @sectionEngine.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get sectionEngine;

  /// No description provided for @sectionOwnership.
  ///
  /// In en, this message translates to:
  /// **'Ownership'**
  String get sectionOwnership;

  /// No description provided for @sectionNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get sectionNotes;

  /// No description provided for @sectionChangeHistory.
  ///
  /// In en, this message translates to:
  /// **'Change history'**
  String get sectionChangeHistory;

  /// No description provided for @fieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fieldDate;

  /// No description provided for @fuelTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Fuel Type'**
  String get fuelTypeLabel;

  /// No description provided for @fuelGradeLabel.
  ///
  /// In en, this message translates to:
  /// **'Fuel Grade'**
  String get fuelGradeLabel;

  /// No description provided for @engineTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Engine Type'**
  String get engineTypeLabel;

  /// No description provided for @ownershipStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Ownership Status'**
  String get ownershipStatusLabel;

  /// No description provided for @optionRegular.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get optionRegular;

  /// No description provided for @optionMidGrade.
  ///
  /// In en, this message translates to:
  /// **'Mid-Grade'**
  String get optionMidGrade;

  /// No description provided for @optionPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get optionPremium;

  /// No description provided for @optionDiesel.
  ///
  /// In en, this message translates to:
  /// **'Diesel'**
  String get optionDiesel;

  /// No description provided for @optionE85.
  ///
  /// In en, this message translates to:
  /// **'E85'**
  String get optionE85;

  /// No description provided for @optionElectric.
  ///
  /// In en, this message translates to:
  /// **'Electric'**
  String get optionElectric;

  /// No description provided for @optionOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get optionOther;

  /// No description provided for @optionGasoline.
  ///
  /// In en, this message translates to:
  /// **'Gasoline'**
  String get optionGasoline;

  /// No description provided for @optionHybrid.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get optionHybrid;

  /// No description provided for @optionPlugInHybrid.
  ///
  /// In en, this message translates to:
  /// **'Plug-in Hybrid'**
  String get optionPlugInHybrid;

  /// No description provided for @optionHydrogen.
  ///
  /// In en, this message translates to:
  /// **'Hydrogen'**
  String get optionHydrogen;

  /// No description provided for @optionCng.
  ///
  /// In en, this message translates to:
  /// **'CNG'**
  String get optionCng;

  /// No description provided for @optionOwned.
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get optionOwned;

  /// No description provided for @optionFinanced.
  ///
  /// In en, this message translates to:
  /// **'Financed'**
  String get optionFinanced;

  /// No description provided for @optionLeased.
  ///
  /// In en, this message translates to:
  /// **'Leased'**
  String get optionLeased;

  /// No description provided for @optionCompany.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get optionCompany;

  /// No description provided for @validationVinRequired.
  ///
  /// In en, this message translates to:
  /// **'VIN is required'**
  String get validationVinRequired;

  /// No description provided for @validationVinLength.
  ///
  /// In en, this message translates to:
  /// **'VIN must be exactly 17 characters'**
  String get validationVinLength;

  /// No description provided for @validationMakerRequired.
  ///
  /// In en, this message translates to:
  /// **'Maker is required'**
  String get validationMakerRequired;

  /// No description provided for @validationMakerTooLong.
  ///
  /// In en, this message translates to:
  /// **'Maker must be 50 characters or less'**
  String get validationMakerTooLong;

  /// No description provided for @validationBrandRequired.
  ///
  /// In en, this message translates to:
  /// **'Brand is required'**
  String get validationBrandRequired;

  /// No description provided for @validationBrandTooLong.
  ///
  /// In en, this message translates to:
  /// **'Brand must be 50 characters or less'**
  String get validationBrandTooLong;

  /// No description provided for @validationModelRequired.
  ///
  /// In en, this message translates to:
  /// **'Model is required'**
  String get validationModelRequired;

  /// No description provided for @validationModelTooLong.
  ///
  /// In en, this message translates to:
  /// **'Model must be 50 characters or less'**
  String get validationModelTooLong;

  /// No description provided for @validationPlateRequired.
  ///
  /// In en, this message translates to:
  /// **'Plate is required'**
  String get validationPlateRequired;

  /// No description provided for @validationPlateTooLong.
  ///
  /// In en, this message translates to:
  /// **'Plate must be 20 characters or less'**
  String get validationPlateTooLong;

  /// No description provided for @validationYearRequired.
  ///
  /// In en, this message translates to:
  /// **'Year is required'**
  String get validationYearRequired;

  /// No description provided for @validationYearRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a year between {min} and {max}'**
  String validationYearRange(int min, int max);

  /// No description provided for @validationOdometerRequired.
  ///
  /// In en, this message translates to:
  /// **'Odometer is required'**
  String get validationOdometerRequired;

  /// No description provided for @validationOdometerInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid odometer reading'**
  String get validationOdometerInvalid;

  /// No description provided for @validationFuelRequired.
  ///
  /// In en, this message translates to:
  /// **'Fuel amount is required'**
  String get validationFuelRequired;

  /// No description provided for @validationFuelInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid fuel amount'**
  String get validationFuelInvalid;

  /// No description provided for @validationPriceRequired.
  ///
  /// In en, this message translates to:
  /// **'Price is required'**
  String get validationPriceRequired;

  /// No description provided for @validationPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid price'**
  String get validationPriceInvalid;

  /// No description provided for @validationDistanceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid distance'**
  String get validationDistanceInvalid;

  /// No description provided for @validationOdometerBelowCurrent.
  ///
  /// In en, this message translates to:
  /// **'Odometer cannot be less than current reading ({current})'**
  String validationOdometerBelowCurrent(String current);

  /// No description provided for @validationOdometerLargeGap.
  ///
  /// In en, this message translates to:
  /// **'Large gap: odometer is {gap} from expected ({expected})'**
  String validationOdometerLargeGap(String gap, String expected);

  /// No description provided for @recordsAddPolicy.
  ///
  /// In en, this message translates to:
  /// **'Add policy'**
  String get recordsAddPolicy;

  /// No description provided for @recordsNoPolicies.
  ///
  /// In en, this message translates to:
  /// **'No insurance policies yet'**
  String get recordsNoPolicies;

  /// No description provided for @recordsNoPoliciesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to record this vehicle\'s policy.'**
  String get recordsNoPoliciesHint;

  /// No description provided for @recordsPoliciesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load policies'**
  String get recordsPoliciesLoadFailed;

  /// No description provided for @recordsDeletePolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete policy?'**
  String get recordsDeletePolicyTitle;

  /// No description provided for @recordsDeletePolicyBody.
  ///
  /// In en, this message translates to:
  /// **'Delete policy {number} from {provider}?'**
  String recordsDeletePolicyBody(String number, String provider);

  /// No description provided for @recordsPolicyNumber.
  ///
  /// In en, this message translates to:
  /// **'Policy {number}'**
  String recordsPolicyNumber(String number);

  /// No description provided for @recordsProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get recordsProvider;

  /// No description provided for @recordsPolicyNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Policy number'**
  String get recordsPolicyNumberLabel;

  /// No description provided for @recordsEffectiveDate.
  ///
  /// In en, this message translates to:
  /// **'Effective date'**
  String get recordsEffectiveDate;

  /// No description provided for @recordsExpiryDate.
  ///
  /// In en, this message translates to:
  /// **'Expiry date'**
  String get recordsExpiryDate;

  /// No description provided for @recordsPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get recordsPremium;

  /// Very short column label for a currency code next to an amount field.
  ///
  /// In en, this message translates to:
  /// **'CCY'**
  String get recordsCurrencyShort;

  /// No description provided for @recordsDeductible.
  ///
  /// In en, this message translates to:
  /// **'Deductible (optional)'**
  String get recordsDeductible;

  /// No description provided for @recordsActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get recordsActive;

  /// No description provided for @recordsNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get recordsNotes;

  /// No description provided for @recordsGasLog.
  ///
  /// In en, this message translates to:
  /// **'Gas log'**
  String get recordsGasLog;

  /// No description provided for @recordsDatesRequired.
  ///
  /// In en, this message translates to:
  /// **'Effective and expiry dates are required'**
  String get recordsDatesRequired;

  /// No description provided for @recordsDateOrderInvalid.
  ///
  /// In en, this message translates to:
  /// **'Effective date must be before expiry date'**
  String get recordsDateOrderInvalid;

  /// No description provided for @recordsAddSchedule.
  ///
  /// In en, this message translates to:
  /// **'Add schedule'**
  String get recordsAddSchedule;

  /// No description provided for @recordsNoSchedules.
  ///
  /// In en, this message translates to:
  /// **'No scheduled services yet'**
  String get recordsNoSchedules;

  /// No description provided for @recordsNoSchedulesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to set up a recurring reminder.'**
  String get recordsNoSchedulesHint;

  /// No description provided for @recordsSchedulesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load schedules'**
  String get recordsSchedulesLoadFailed;

  /// No description provided for @recordsDeleteScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete schedule?'**
  String get recordsDeleteScheduleTitle;

  /// No description provided for @recordsDeleteScheduleBody.
  ///
  /// In en, this message translates to:
  /// **'Delete schedule \"{name}\"?'**
  String recordsDeleteScheduleBody(String name);

  /// No description provided for @recordsNextDueDate.
  ///
  /// In en, this message translates to:
  /// **'Next due {date}'**
  String recordsNextDueDate(String date);

  /// {unit} is a unit symbol such as mi or km and is never translated.
  ///
  /// In en, this message translates to:
  /// **'Next due {mileage} {unit}'**
  String recordsNextDueMileage(String mileage, String unit);

  /// No description provided for @recordsScheduleName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get recordsScheduleName;

  /// No description provided for @recordsEveryNDays.
  ///
  /// In en, this message translates to:
  /// **'Every N days'**
  String get recordsEveryNDays;

  /// No description provided for @recordsEveryNMiles.
  ///
  /// In en, this message translates to:
  /// **'Every N miles'**
  String get recordsEveryNMiles;

  /// No description provided for @recordsNextDueDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Next due date'**
  String get recordsNextDueDateLabel;

  /// No description provided for @recordsNextDueMileageLabel.
  ///
  /// In en, this message translates to:
  /// **'Next due mileage'**
  String get recordsNextDueMileageLabel;

  /// No description provided for @recordsIntervalRequired.
  ///
  /// In en, this message translates to:
  /// **'Set at least one interval (days or mileage)'**
  String get recordsIntervalRequired;

  /// No description provided for @recordsAddRecord.
  ///
  /// In en, this message translates to:
  /// **'Add record'**
  String get recordsAddRecord;

  /// No description provided for @recordsNoServiceRecords.
  ///
  /// In en, this message translates to:
  /// **'No service records yet'**
  String get recordsNoServiceRecords;

  /// No description provided for @recordsNoServiceRecordsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to log this vehicle\'s first service.'**
  String get recordsNoServiceRecordsHint;

  /// No description provided for @recordsServiceLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load service records'**
  String get recordsServiceLoadFailed;

  /// No description provided for @recordsDeleteServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete service record?'**
  String get recordsDeleteServiceTitle;

  /// No description provided for @recordsServiceDateMileage.
  ///
  /// In en, this message translates to:
  /// **'{date} • {mileage} {unit}'**
  String recordsServiceDateMileage(String date, String mileage, String unit);

  /// No description provided for @recordsItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String recordsItemCount(int count);

  /// No description provided for @recordsRecordCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record on file} other{{count} records on file}}'**
  String recordsRecordCount(int count);

  /// No description provided for @recordsActiveSchedules.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active schedule} other{{count} active schedules}}'**
  String recordsActiveSchedules(int count);

  /// No description provided for @recordsServiceName.
  ///
  /// In en, this message translates to:
  /// **'Service name'**
  String get recordsServiceName;

  /// No description provided for @recordsReference.
  ///
  /// In en, this message translates to:
  /// **'Reference # (optional)'**
  String get recordsReference;

  /// No description provided for @recordsServiceDate.
  ///
  /// In en, this message translates to:
  /// **'Service date'**
  String get recordsServiceDate;

  /// No description provided for @recordsMileage.
  ///
  /// In en, this message translates to:
  /// **'Mileage'**
  String get recordsMileage;

  /// No description provided for @recordsServiceTypes.
  ///
  /// In en, this message translates to:
  /// **'Service types'**
  String get recordsServiceTypes;

  /// No description provided for @recordsDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get recordsDescription;

  /// No description provided for @recordsShopName.
  ///
  /// In en, this message translates to:
  /// **'Shop name (optional)'**
  String get recordsShopName;

  /// No description provided for @recordsMarkdownHint.
  ///
  /// In en, this message translates to:
  /// **'Supports markdown'**
  String get recordsMarkdownHint;

  /// No description provided for @recordsPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get recordsPreview;

  /// No description provided for @recordsTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get recordsTakePhoto;

  /// No description provided for @recordsChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get recordsChoosePhoto;

  /// No description provided for @recordsChoosePdf.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF'**
  String get recordsChoosePdf;

  /// No description provided for @recordsNeedsCloudAi.
  ///
  /// In en, this message translates to:
  /// **'Needs Cloud AI (change in Settings)'**
  String get recordsNeedsCloudAi;

  /// No description provided for @recordsScanReceipt.
  ///
  /// In en, this message translates to:
  /// **'Scan a receipt'**
  String get recordsScanReceipt;

  /// No description provided for @recordsCompleteFields.
  ///
  /// In en, this message translates to:
  /// **'Please complete the highlighted fields (e.g. Mileage).'**
  String get recordsCompleteFields;

  /// No description provided for @recordsServiceDateRequired.
  ///
  /// In en, this message translates to:
  /// **'Service date is required'**
  String get recordsServiceDateRequired;

  /// No description provided for @recordsLineItemNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Each line item needs a name'**
  String get recordsLineItemNameRequired;

  /// No description provided for @recordsRemoveStoredImagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove stored images?'**
  String get recordsRemoveStoredImagesTitle;

  /// No description provided for @recordsKeepAttached.
  ///
  /// In en, this message translates to:
  /// **'Keep attached'**
  String get recordsKeepAttached;

  /// No description provided for @recordsLineItems.
  ///
  /// In en, this message translates to:
  /// **'Line items'**
  String get recordsLineItems;

  /// No description provided for @recordsAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get recordsAddItem;

  /// No description provided for @recordsTax.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get recordsTax;

  /// No description provided for @recordsItemHint.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get recordsItemHint;

  /// No description provided for @recordsQtyHint.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get recordsQtyHint;

  /// No description provided for @recordsUnitHint.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get recordsUnitHint;

  /// No description provided for @recordsAmountHint.
  ///
  /// In en, this message translates to:
  /// **'0.00'**
  String get recordsAmountHint;

  /// No description provided for @recordsVehicleNotes.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Notes'**
  String get recordsVehicleNotes;

  /// No description provided for @vehicleNotesNew.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get vehicleNotesNew;

  /// No description provided for @vehicleNotesDomainCaption.
  ///
  /// In en, this message translates to:
  /// **'Automobile · {name}'**
  String vehicleNotesDomainCaption(String name);

  /// No description provided for @serviceTypeOilChange.
  ///
  /// In en, this message translates to:
  /// **'Oil change'**
  String get serviceTypeOilChange;

  /// No description provided for @serviceTypeTireRotation.
  ///
  /// In en, this message translates to:
  /// **'Tire rotation'**
  String get serviceTypeTireRotation;

  /// No description provided for @serviceTypeBrake.
  ///
  /// In en, this message translates to:
  /// **'Brake'**
  String get serviceTypeBrake;

  /// No description provided for @serviceTypeInspection.
  ///
  /// In en, this message translates to:
  /// **'Inspection'**
  String get serviceTypeInspection;

  /// No description provided for @serviceTypeRepair.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get serviceTypeRepair;

  /// No description provided for @serviceTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get serviceTypeOther;

  /// No description provided for @lineItemLabour.
  ///
  /// In en, this message translates to:
  /// **'Labour'**
  String get lineItemLabour;

  /// No description provided for @lineItemPart.
  ///
  /// In en, this message translates to:
  /// **'Part'**
  String get lineItemPart;

  /// No description provided for @lineItemFee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get lineItemFee;

  /// No description provided for @automobileRecordsInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get automobileRecordsInsurance;

  /// No description provided for @automobileRecordsServiceHistory.
  ///
  /// In en, this message translates to:
  /// **'Service history'**
  String get automobileRecordsServiceHistory;

  /// No description provided for @automobileRecordsScheduledService.
  ///
  /// In en, this message translates to:
  /// **'Scheduled service'**
  String get automobileRecordsScheduledService;

  /// No description provided for @automobileRecordsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get automobileRecordsManage;

  /// No description provided for @automobileRecordsViewHistory.
  ///
  /// In en, this message translates to:
  /// **'View history'**
  String get automobileRecordsViewHistory;

  /// No description provided for @automobileRecordsNoActivePolicy.
  ///
  /// In en, this message translates to:
  /// **'No active policy on file'**
  String get automobileRecordsNoActivePolicy;

  /// No description provided for @automobileRecordsNoServiceRecords.
  ///
  /// In en, this message translates to:
  /// **'No service records yet'**
  String get automobileRecordsNoServiceRecords;

  /// No description provided for @automobileRecordsNoSchedules.
  ///
  /// In en, this message translates to:
  /// **'No schedules set up'**
  String get automobileRecordsNoSchedules;

  /// No description provided for @contactBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get contactBlockTitle;

  /// No description provided for @contactBlockAdd.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get contactBlockAdd;

  /// No description provided for @contactBlockRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove contact'**
  String get contactBlockRemove;

  /// No description provided for @contactFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get contactFieldName;

  /// No description provided for @contactFieldOrganization.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get contactFieldOrganization;

  /// No description provided for @contactFieldPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get contactFieldPhone;

  /// No description provided for @contactCountryCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get contactCountryCodeTitle;

  /// No description provided for @contactCountryCodeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by country or code'**
  String get contactCountryCodeSearchHint;

  /// No description provided for @contactCountryCodePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get contactCountryCodePlaceholder;

  /// No description provided for @contactCountryCodeNone.
  ///
  /// In en, this message translates to:
  /// **'No country code'**
  String get contactCountryCodeNone;

  /// No description provided for @contactFieldMobile.
  ///
  /// In en, this message translates to:
  /// **'Cell'**
  String get contactFieldMobile;

  /// No description provided for @contactFieldFax.
  ///
  /// In en, this message translates to:
  /// **'Fax'**
  String get contactFieldFax;

  /// No description provided for @contactFieldEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get contactFieldEmail;

  /// No description provided for @contactFieldAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get contactFieldAddress;

  /// No description provided for @contactFieldStreet.
  ///
  /// In en, this message translates to:
  /// **'Street address'**
  String get contactFieldStreet;

  /// No description provided for @contactFieldCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get contactFieldCity;

  /// No description provided for @contactFieldRegion.
  ///
  /// In en, this message translates to:
  /// **'Province / State'**
  String get contactFieldRegion;

  /// No description provided for @contactFieldPostalCode.
  ///
  /// In en, this message translates to:
  /// **'Postal code'**
  String get contactFieldPostalCode;

  /// No description provided for @contactFieldCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get contactFieldCountry;

  /// No description provided for @contactFieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get contactFieldNotes;

  /// No description provided for @vehicleRegistrationSection.
  ///
  /// In en, this message translates to:
  /// **'Registration'**
  String get vehicleRegistrationSection;

  /// No description provided for @vehicleRegistrationNumber.
  ///
  /// In en, this message translates to:
  /// **'Registration number'**
  String get vehicleRegistrationNumber;

  /// No description provided for @vehicleRegistrationJurisdiction.
  ///
  /// In en, this message translates to:
  /// **'Province / State'**
  String get vehicleRegistrationJurisdiction;

  /// No description provided for @vehicleRegistrationIssued.
  ///
  /// In en, this message translates to:
  /// **'Issued'**
  String get vehicleRegistrationIssued;

  /// No description provided for @vehicleValueNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get vehicleValueNotSet;

  /// No description provided for @launcherDestLicence.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence'**
  String get launcherDestLicence;

  /// No description provided for @licenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence'**
  String get licenceTitle;

  /// No description provided for @licenceEmpty.
  ///
  /// In en, this message translates to:
  /// **'No licence saved yet'**
  String get licenceEmpty;

  /// No description provided for @licenceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add licence'**
  String get licenceAdd;

  /// No description provided for @licenceEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit licence'**
  String get licenceEdit;

  /// No description provided for @licenceNumber.
  ///
  /// In en, this message translates to:
  /// **'Licence number'**
  String get licenceNumber;

  /// No description provided for @licenceClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get licenceClass;

  /// No description provided for @licenceJurisdiction.
  ///
  /// In en, this message translates to:
  /// **'Province / State'**
  String get licenceJurisdiction;

  /// No description provided for @licenceIssued.
  ///
  /// In en, this message translates to:
  /// **'Issued'**
  String get licenceIssued;

  /// No description provided for @licenceExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get licenceExpires;

  /// No description provided for @licenceFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get licenceFront;

  /// No description provided for @licenceBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get licenceBack;

  /// No description provided for @licenceCaptureFront.
  ///
  /// In en, this message translates to:
  /// **'Capture front'**
  String get licenceCaptureFront;

  /// No description provided for @licenceCaptureBack.
  ///
  /// In en, this message translates to:
  /// **'Capture back'**
  String get licenceCaptureBack;

  /// No description provided for @licenceShow.
  ///
  /// In en, this message translates to:
  /// **'Show licence'**
  String get licenceShow;

  /// No description provided for @licenceScan.
  ///
  /// In en, this message translates to:
  /// **'Scan licence'**
  String get licenceScan;

  /// No description provided for @licenceScanExtraPagesIgnored.
  ///
  /// In en, this message translates to:
  /// **'Only the first two pages were used.'**
  String get licenceScanExtraPagesIgnored;

  /// No description provided for @licenceSaved.
  ///
  /// In en, this message translates to:
  /// **'Licence saved'**
  String get licenceSaved;

  /// No description provided for @licenceNoImages.
  ///
  /// In en, this message translates to:
  /// **'No photo captured yet'**
  String get licenceNoImages;

  /// No description provided for @helpButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpButtonTooltip;

  /// No description provided for @helpAutomobileHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Automobile'**
  String get helpAutomobileHubTitle;

  /// No description provided for @helpAutomobileHubSummary.
  ///
  /// In en, this message translates to:
  /// **'Your driver\'s licence and your vehicles in one place.'**
  String get helpAutomobileHubSummary;

  /// No description provided for @helpAutomobileHubLicenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence'**
  String get helpAutomobileHubLicenceTitle;

  /// No description provided for @helpAutomobileHubLicenceBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the card to view or add your licence. Not shown in Cloud API mode.'**
  String get helpAutomobileHubLicenceBody;

  /// No description provided for @helpAutomobileHubVehicleTitle.
  ///
  /// In en, this message translates to:
  /// **'A vehicle'**
  String get helpAutomobileHubVehicleTitle;

  /// No description provided for @helpAutomobileHubVehicleBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a vehicle\'s row to see and edit its details.'**
  String get helpAutomobileHubVehicleBody;

  /// No description provided for @helpAutomobileHubNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get helpAutomobileHubNotesTitle;

  /// No description provided for @helpAutomobileHubNotesBody.
  ///
  /// In en, this message translates to:
  /// **'Opens this car\'s notes. The number is how many notes it has.'**
  String get helpAutomobileHubNotesBody;

  /// No description provided for @helpAutomobileHubFuelTitle.
  ///
  /// In en, this message translates to:
  /// **'Gas log'**
  String get helpAutomobileHubFuelTitle;

  /// No description provided for @helpAutomobileHubFuelBody.
  ///
  /// In en, this message translates to:
  /// **'Opens this car\'s fuel log.'**
  String get helpAutomobileHubFuelBody;

  /// No description provided for @helpAutomobileHubManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get helpAutomobileHubManageTitle;

  /// No description provided for @helpAutomobileHubManageBody.
  ///
  /// In en, this message translates to:
  /// **'Add vehicles and choose which ones are active.'**
  String get helpAutomobileHubManageBody;

  /// No description provided for @helpVehicleNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Car notes'**
  String get helpVehicleNotesTitle;

  /// No description provided for @helpVehicleNotesSummary.
  ///
  /// In en, this message translates to:
  /// **'Everything written about this car. These notes are listed under Automobile in your notes.'**
  String get helpVehicleNotesSummary;

  /// No description provided for @helpVehicleNotesNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get helpVehicleNotesNewTitle;

  /// No description provided for @helpVehicleNotesNewBody.
  ///
  /// In en, this message translates to:
  /// **'Writes a note that is already attached to this car.'**
  String get helpVehicleNotesNewBody;

  /// No description provided for @helpVehicleNotesAttachTitle.
  ///
  /// In en, this message translates to:
  /// **'Attach existing note'**
  String get helpVehicleNotesAttachTitle;

  /// No description provided for @helpVehicleNotesAttachBody.
  ///
  /// In en, this message translates to:
  /// **'Pick a General note that isn\'t attached to anything and attach it to this car.'**
  String get helpVehicleNotesAttachBody;

  /// No description provided for @helpVehicleNotesDetachTitle.
  ///
  /// In en, this message translates to:
  /// **'Detach'**
  String get helpVehicleNotesDetachTitle;

  /// No description provided for @helpVehicleNotesDetachBody.
  ///
  /// In en, this message translates to:
  /// **'Unlinks the note from this car. The note is kept and moves to General; attach it again any time.'**
  String get helpVehicleNotesDetachBody;

  /// No description provided for @helpVehicleNotesOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'Open a note'**
  String get helpVehicleNotesOpenTitle;

  /// No description provided for @helpVehicleNotesOpenBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a note to read or edit it.'**
  String get helpVehicleNotesOpenBody;

  /// No description provided for @undoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// No description provided for @undoNoteDetached.
  ///
  /// In en, this message translates to:
  /// **'Note moved to General'**
  String get undoNoteDetached;

  /// No description provided for @undoNoteDetachFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t detach the note'**
  String get undoNoteDetachFailed;

  /// No description provided for @undoNoteRestored.
  ///
  /// In en, this message translates to:
  /// **'Note is back'**
  String get undoNoteRestored;

  /// No description provided for @undoNoteRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo — the note is in General'**
  String get undoNoteRestoreFailed;

  /// No description provided for @notesAttachExistingTooltip.
  ///
  /// In en, this message translates to:
  /// **'Attach existing note'**
  String get notesAttachExistingTooltip;

  /// No description provided for @notesAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get notesAddTooltip;

  /// No description provided for @notesDetachTooltip.
  ///
  /// In en, this message translates to:
  /// **'Detach note'**
  String get notesDetachTooltip;

  /// No description provided for @contactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get contactsTitle;

  /// No description provided for @contactBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get contactBirthday;

  /// No description provided for @contactBirthdayGregorian.
  ///
  /// In en, this message translates to:
  /// **'Gregorian'**
  String get contactBirthdayGregorian;

  /// No description provided for @contactBirthdayLunar.
  ///
  /// In en, this message translates to:
  /// **'Lunar'**
  String get contactBirthdayLunar;

  /// No description provided for @contactBirthdayLeapMonth.
  ///
  /// In en, this message translates to:
  /// **'Leap month'**
  String get contactBirthdayLeapMonth;

  /// No description provided for @contactBirthdayYear.
  ///
  /// In en, this message translates to:
  /// **'Year (optional)'**
  String get contactBirthdayYear;

  /// No description provided for @contactBirthdayNoYear.
  ///
  /// In en, this message translates to:
  /// **'No year'**
  String get contactBirthdayNoYear;

  /// No description provided for @contactBirthdayClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get contactBirthdayClear;

  /// No description provided for @contactBirthdayAge.
  ///
  /// In en, this message translates to:
  /// **'Age {age}'**
  String contactBirthdayAge(int age);

  /// No description provided for @contactBirthdayNext.
  ///
  /// In en, this message translates to:
  /// **'next {date}'**
  String contactBirthdayNext(String date);

  /// No description provided for @contactBirthdayNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get contactBirthdayNotSet;

  /// No description provided for @contactRemind.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get contactRemind;

  /// No description provided for @contactRemindHint.
  ///
  /// In en, this message translates to:
  /// **'Show on the calendar and remind on the day'**
  String get contactRemindHint;

  /// No description provided for @contactRemindOn.
  ///
  /// In en, this message translates to:
  /// **'Birthday reminder on'**
  String get contactRemindOn;

  /// No description provided for @contactRemindOff.
  ///
  /// In en, this message translates to:
  /// **'Birthday reminder off'**
  String get contactRemindOff;

  /// No description provided for @contactRemindFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change the reminder'**
  String get contactRemindFailed;

  /// No description provided for @contactRemindUndone.
  ///
  /// In en, this message translates to:
  /// **'Reminder change undone'**
  String get contactRemindUndone;

  /// No description provided for @contactRemindUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not undo the reminder change'**
  String get contactRemindUndoFailed;

  /// No description provided for @helpContactEditBirthdayTitle.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get helpContactEditBirthdayTitle;

  /// No description provided for @helpContactEditBirthdayBody.
  ///
  /// In en, this message translates to:
  /// **'Set a Gregorian or lunar birthday, with or without the year. Clearing it also turns off the reminder.'**
  String get helpContactEditBirthdayBody;

  /// No description provided for @helpContactDetailRemindTitle.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get helpContactDetailRemindTitle;

  /// No description provided for @helpContactDetailRemindBody.
  ///
  /// In en, this message translates to:
  /// **'Shows this birthday on the calendar and reminds you at 9:00 on the day. You can adjust the reminder in the calendar.'**
  String get helpContactDetailRemindBody;

  /// No description provided for @contactsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No contacts yet'**
  String get contactsEmpty;

  /// No description provided for @contactsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search contacts'**
  String get contactsSearchHint;

  /// No description provided for @contactAdd.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get contactAdd;

  /// No description provided for @contactEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit contact'**
  String get contactEdit;

  /// No description provided for @contactDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete contact'**
  String get contactDelete;

  /// No description provided for @contactTypePerson.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get contactTypePerson;

  /// No description provided for @contactTypeOrganization.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get contactTypeOrganization;

  /// No description provided for @contactFirstName.
  ///
  /// In en, this message translates to:
  /// **'Given name'**
  String get contactFirstName;

  /// No description provided for @contactLastName.
  ///
  /// In en, this message translates to:
  /// **'Family name'**
  String get contactLastName;

  /// No description provided for @contactOrganizationName.
  ///
  /// In en, this message translates to:
  /// **'Organization name'**
  String get contactOrganizationName;

  /// No description provided for @contactPhones.
  ///
  /// In en, this message translates to:
  /// **'Phones'**
  String get contactPhones;

  /// No description provided for @contactEmails.
  ///
  /// In en, this message translates to:
  /// **'Emails'**
  String get contactEmails;

  /// No description provided for @contactAddresses.
  ///
  /// In en, this message translates to:
  /// **'Addresses'**
  String get contactAddresses;

  /// No description provided for @contactNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get contactNotes;

  /// No description provided for @contactIsSelf.
  ///
  /// In en, this message translates to:
  /// **'This is me'**
  String get contactIsSelf;

  /// No description provided for @contactIsSelfHint.
  ///
  /// In en, this message translates to:
  /// **'Only one contact can be marked as you'**
  String get contactIsSelfHint;

  /// No description provided for @contactRelationship.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get contactRelationship;

  /// No description provided for @contactAddPhone.
  ///
  /// In en, this message translates to:
  /// **'Add phone'**
  String get contactAddPhone;

  /// No description provided for @contactAddEmail.
  ///
  /// In en, this message translates to:
  /// **'Add email'**
  String get contactAddEmail;

  /// No description provided for @contactAddAddress.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get contactAddAddress;

  /// No description provided for @contactNameRequired.
  ///
  /// In en, this message translates to:
  /// **'A contact needs a name'**
  String get contactNameRequired;

  /// No description provided for @contactGroupFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get contactGroupFamily;

  /// No description provided for @contactGroupProviders.
  ///
  /// In en, this message translates to:
  /// **'Providers'**
  String get contactGroupProviders;

  /// No description provided for @contactGroupOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get contactGroupOther;

  /// No description provided for @relationshipSelf.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get relationshipSelf;

  /// No description provided for @relationshipSpouse.
  ///
  /// In en, this message translates to:
  /// **'Spouse'**
  String get relationshipSpouse;

  /// No description provided for @relationshipParent.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get relationshipParent;

  /// No description provided for @relationshipChild.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get relationshipChild;

  /// No description provided for @relationshipFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get relationshipFamily;

  /// No description provided for @relationshipFriend.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get relationshipFriend;

  /// No description provided for @relationshipDoctor.
  ///
  /// In en, this message translates to:
  /// **'Family doctor'**
  String get relationshipDoctor;

  /// No description provided for @relationshipPharmacy.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy'**
  String get relationshipPharmacy;

  /// No description provided for @relationshipInsurer.
  ///
  /// In en, this message translates to:
  /// **'Insurer'**
  String get relationshipInsurer;

  /// No description provided for @relationshipOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get relationshipOther;

  /// No description provided for @fieldLabelMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get fieldLabelMobile;

  /// No description provided for @fieldLabelHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get fieldLabelHome;

  /// No description provided for @fieldLabelWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get fieldLabelWork;

  /// No description provided for @fieldLabelPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get fieldLabelPersonal;

  /// No description provided for @fieldLabelOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get fieldLabelOther;

  /// No description provided for @contactsCloudApiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Contacts are available in Local and Cloud storage modes. Switch data mode in Settings to use them.'**
  String get contactsCloudApiUnavailable;

  /// No description provided for @contactsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load contacts'**
  String get contactsLoadFailed;

  /// No description provided for @contactNotFound.
  ///
  /// In en, this message translates to:
  /// **'This contact no longer exists'**
  String get contactNotFound;

  /// No description provided for @contactDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Contact removed'**
  String get contactDeactivated;

  /// No description provided for @contactDeactivateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not remove the contact'**
  String get contactDeactivateFailed;

  /// No description provided for @contactDeactivateUndone.
  ///
  /// In en, this message translates to:
  /// **'Contact restored'**
  String get contactDeactivateUndone;

  /// No description provided for @contactDeactivateUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore the contact'**
  String get contactDeactivateUndoFailed;

  /// No description provided for @contactAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get contactAddTooltip;

  /// No description provided for @contactEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit contact'**
  String get contactEditTooltip;

  /// No description provided for @contactRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove contact'**
  String get contactRemoveTooltip;

  /// No description provided for @contactRemoveFieldTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove this entry'**
  String get contactRemoveFieldTooltip;

  /// No description provided for @contactAddressCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get contactAddressCountry;

  /// No description provided for @contactAddressCountryUS.
  ///
  /// In en, this message translates to:
  /// **'United States'**
  String get contactAddressCountryUS;

  /// No description provided for @contactAddressCountryCA.
  ///
  /// In en, this message translates to:
  /// **'Canada'**
  String get contactAddressCountryCA;

  /// No description provided for @contactAddressCountryCN.
  ///
  /// In en, this message translates to:
  /// **'China'**
  String get contactAddressCountryCN;

  /// No description provided for @contactAddressCountryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get contactAddressCountryOther;

  /// No description provided for @contactAddressStreet.
  ///
  /// In en, this message translates to:
  /// **'Street address'**
  String get contactAddressStreet;

  /// No description provided for @contactAddressUnit.
  ///
  /// In en, this message translates to:
  /// **'Apt / Suite / Unit'**
  String get contactAddressUnit;

  /// No description provided for @contactAddressCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get contactAddressCity;

  /// No description provided for @contactAddressState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get contactAddressState;

  /// No description provided for @contactAddressProvinceTerritory.
  ///
  /// In en, this message translates to:
  /// **'Province / Territory'**
  String get contactAddressProvinceTerritory;

  /// No description provided for @contactAddressZip.
  ///
  /// In en, this message translates to:
  /// **'ZIP code'**
  String get contactAddressZip;

  /// No description provided for @contactAddressPostalCode.
  ///
  /// In en, this message translates to:
  /// **'Postal code'**
  String get contactAddressPostalCode;

  /// No description provided for @contactAddressCnProvince.
  ///
  /// In en, this message translates to:
  /// **'Province'**
  String get contactAddressCnProvince;

  /// No description provided for @contactAddressCnDistrict.
  ///
  /// In en, this message translates to:
  /// **'District / County'**
  String get contactAddressCnDistrict;

  /// No description provided for @contactAddressCnDetail.
  ///
  /// In en, this message translates to:
  /// **'Detailed address'**
  String get contactAddressCnDetail;

  /// No description provided for @contactAddressRegionSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get contactAddressRegionSelect;

  /// No description provided for @contactAddressRegionSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or code'**
  String get contactAddressRegionSearchHint;

  /// No description provided for @contactAddressInvalidZip.
  ///
  /// In en, this message translates to:
  /// **'Enter a 5-digit ZIP code, or ZIP+4 (12345-6789)'**
  String get contactAddressInvalidZip;

  /// No description provided for @contactAddressInvalidCaPostal.
  ///
  /// In en, this message translates to:
  /// **'Enter a postal code like A1A 1A1'**
  String get contactAddressInvalidCaPostal;

  /// No description provided for @contactAddressInvalidCnPostal.
  ///
  /// In en, this message translates to:
  /// **'Enter a 6-digit postal code'**
  String get contactAddressInvalidCnPostal;

  /// No description provided for @contactAddressFixPostal.
  ///
  /// In en, this message translates to:
  /// **'Fix the highlighted postal code to save'**
  String get contactAddressFixPostal;

  /// No description provided for @helpContactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get helpContactsTitle;

  /// No description provided for @helpContactsSummary.
  ///
  /// In en, this message translates to:
  /// **'Your address book: people and organizations you keep in touch with.'**
  String get helpContactsSummary;

  /// No description provided for @helpContactsAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get helpContactsAddTitle;

  /// No description provided for @helpContactsAddBody.
  ///
  /// In en, this message translates to:
  /// **'Creates a new contact, either a person or an organization.'**
  String get helpContactsAddBody;

  /// No description provided for @helpContactsSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get helpContactsSearchTitle;

  /// No description provided for @helpContactsSearchBody.
  ///
  /// In en, this message translates to:
  /// **'Type to filter contacts by name, phone or email. Chinese names also match their pinyin, written out (zhangwei) or as initials (zw).'**
  String get helpContactsSearchBody;

  /// No description provided for @helpContactsSelfTitle.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get helpContactsSelfTitle;

  /// No description provided for @helpContactsSelfBody.
  ///
  /// In en, this message translates to:
  /// **'The Me contact holds your own details and is marked with a Me badge. Switching on \"This is me\" in the edit form marks it and files it under the Me relationship. Tap it to view or edit them.'**
  String get helpContactsSelfBody;

  /// No description provided for @helpContactDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get helpContactDetailTitle;

  /// No description provided for @helpContactDetailSummary.
  ///
  /// In en, this message translates to:
  /// **'Everything saved about this contact.'**
  String get helpContactDetailSummary;

  /// No description provided for @helpContactDetailCallTitle.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get helpContactDetailCallTitle;

  /// No description provided for @helpContactDetailCallBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a phone number to call it.'**
  String get helpContactDetailCallBody;

  /// No description provided for @helpContactDetailMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Open in maps'**
  String get helpContactDetailMapTitle;

  /// No description provided for @helpContactDetailMapBody.
  ///
  /// In en, this message translates to:
  /// **'Tap an address to see it on a map. Addresses written in Chinese open in Google Maps (the app if installed), which finds Chinese addresses that Apple Maps can\'t.'**
  String get helpContactDetailMapBody;

  /// No description provided for @helpContactDetailEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get helpContactDetailEditTitle;

  /// No description provided for @helpContactDetailEditBody.
  ///
  /// In en, this message translates to:
  /// **'Change this contact\'s name, details or relationship.'**
  String get helpContactDetailEditBody;

  /// No description provided for @helpContactDetailRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get helpContactDetailRemoveTitle;

  /// No description provided for @helpContactDetailRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Removes this contact from your list. Tap Undo right after to bring it back.'**
  String get helpContactDetailRemoveBody;

  /// No description provided for @contactEnglishName.
  ///
  /// In en, this message translates to:
  /// **'English name'**
  String get contactEnglishName;

  /// No description provided for @contactEnglishNameHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. For cheatsheets shown to English speakers.'**
  String get contactEnglishNameHint;

  /// No description provided for @helpContactEditEnglishNameTitle.
  ///
  /// In en, this message translates to:
  /// **'English name'**
  String get helpContactEditEnglishNameTitle;

  /// No description provided for @helpContactEditEnglishNameBody.
  ///
  /// In en, this message translates to:
  /// **'Shown for a name written in Chinese. Add the English name this person or organization uses, such as Michael Wang. It doesn\'t change how the contact is shown or sorted in your list, but search finds it, and a cheatsheet row can show it (pick Contact.englishName) for a card meant for English speakers.'**
  String get helpContactEditEnglishNameBody;

  /// No description provided for @helpContactEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit contact'**
  String get helpContactEditTitle;

  /// No description provided for @helpContactEditSummary.
  ///
  /// In en, this message translates to:
  /// **'Enter the contact\'s name and details, then save.'**
  String get helpContactEditSummary;

  /// No description provided for @helpContactEditTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Person or organization'**
  String get helpContactEditTypeTitle;

  /// No description provided for @helpContactEditTypeBody.
  ///
  /// In en, this message translates to:
  /// **'Choose whether this is a person or an organization. This decides which name fields you see.'**
  String get helpContactEditTypeBody;

  /// No description provided for @contactPhotoChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get contactPhotoChoose;

  /// No description provided for @contactPhotoTake.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get contactPhotoTake;

  /// No description provided for @contactPhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get contactPhotoRemove;

  /// No description provided for @contactPhotoChange.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get contactPhotoChange;

  /// No description provided for @contactPhotoPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add the photo'**
  String get contactPhotoPickFailed;

  /// No description provided for @helpContactEditPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get helpContactEditPhotoTitle;

  /// No description provided for @helpContactEditPhotoBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the circle at the top to choose a photo, take one, or remove it. It shows on the contact and in the list.'**
  String get helpContactEditPhotoBody;

  /// No description provided for @helpContactEditFieldsTitle.
  ///
  /// In en, this message translates to:
  /// **'Phones, emails and addresses'**
  String get helpContactEditFieldsTitle;

  /// No description provided for @helpContactEditFieldsBody.
  ///
  /// In en, this message translates to:
  /// **'Add as many as you need and label each one, such as Mobile or Work. For phones, tap the code beside the number to pick a country calling code, or paste a number that starts with +.'**
  String get helpContactEditFieldsBody;

  /// No description provided for @helpContactEditAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'Addresses'**
  String get helpContactEditAddressTitle;

  /// No description provided for @helpContactEditAddressBody.
  ///
  /// In en, this message translates to:
  /// **'Pick the country for each address. United States, Canada and China get their own fields in that country\'s order: street, unit, city, state or province (pick from the list) and ZIP or postal code; for China, province, city, district, detailed address and postal code. A postal code in the wrong format is flagged and the contact will not save until it is fixed. Switching country keeps the street, city and postal code but clears the state or province and the district. Choose Other to type any address as free text over several lines. Switching to Other keeps what you entered as text.'**
  String get helpContactEditAddressBody;

  /// No description provided for @helpContactEditRelationshipTitle.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get helpContactEditRelationshipTitle;

  /// No description provided for @helpContactEditRelationshipBody.
  ///
  /// In en, this message translates to:
  /// **'How this contact relates to you. For example, a family doctor is a Doctor. Choose Other to describe it yourself.'**
  String get helpContactEditRelationshipBody;

  /// No description provided for @helpContactEditSelfTitle.
  ///
  /// In en, this message translates to:
  /// **'This is me'**
  String get helpContactEditSelfTitle;

  /// No description provided for @helpContactEditSelfBody.
  ///
  /// In en, this message translates to:
  /// **'Marks this contact as yourself. Only one contact can be marked.'**
  String get helpContactEditSelfBody;

  /// No description provided for @helpCheatsheetWalletTitle.
  ///
  /// In en, this message translates to:
  /// **'Cheatsheets'**
  String get helpCheatsheetWalletTitle;

  /// No description provided for @helpCheatsheetWalletSummary.
  ///
  /// In en, this message translates to:
  /// **'Your cards at a glance. Tap a card to open it; use search and the chips to narrow the wallet.'**
  String get helpCheatsheetWalletSummary;

  /// No description provided for @helpCheatsheetWalletTilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get helpCheatsheetWalletTilesTitle;

  /// No description provided for @helpCheatsheetWalletTilesBody.
  ///
  /// In en, this message translates to:
  /// **'Each card shows its colour or cover photo, its icon, its title, and its group with the number of rows. Tap a card to open it.'**
  String get helpCheatsheetWalletTilesBody;

  /// No description provided for @helpCheatsheetWalletGroupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Group chips'**
  String get helpCheatsheetWalletGroupsTitle;

  /// No description provided for @helpCheatsheetWalletGroupsBody.
  ///
  /// In en, this message translates to:
  /// **'The first row of chips shows one wallet group at a time; All shows every card again. Search works within the chosen group.'**
  String get helpCheatsheetWalletGroupsBody;

  /// No description provided for @helpCheatsheetWalletTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag chips'**
  String get helpCheatsheetWalletTagsTitle;

  /// No description provided for @helpCheatsheetWalletTagsBody.
  ///
  /// In en, this message translates to:
  /// **'Tag chips narrow the wallet to cards that carry every tag you select. Tap a tag again to drop it.'**
  String get helpCheatsheetWalletTagsBody;

  /// No description provided for @helpCheatsheetWalletLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock badge'**
  String get helpCheatsheetWalletLockTitle;

  /// No description provided for @helpCheatsheetWalletLockBody.
  ///
  /// In en, this message translates to:
  /// **'A lock marks a protected card. A 🔒 means its cover photo is locked in the vault: the card shows its colour instead, and opening the card lets you unlock the photo.'**
  String get helpCheatsheetWalletLockBody;

  /// No description provided for @helpCheatsheetDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Cheatsheet'**
  String get helpCheatsheetDetailTitle;

  /// No description provided for @helpCheatsheetDetailSummary.
  ///
  /// In en, this message translates to:
  /// **'One card, its rows filled from your notes. Edit or delete it from the top bar.'**
  String get helpCheatsheetDetailSummary;

  /// No description provided for @helpCheatsheetDetailFactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Facts layout'**
  String get helpCheatsheetDetailFactsTitle;

  /// No description provided for @helpCheatsheetDetailFactsBody.
  ///
  /// In en, this message translates to:
  /// **'Each row shows its label with the value from your note underneath. A dash means the row is not linked yet; \"source removed\" means its note was deleted. Tap a phone number or an address to call or map it.'**
  String get helpCheatsheetDetailFactsBody;

  /// No description provided for @helpCheatsheetDetailKeyPointsTitle.
  ///
  /// In en, this message translates to:
  /// **'Key points layout'**
  String get helpCheatsheetDetailKeyPointsTitle;

  /// No description provided for @helpCheatsheetDetailKeyPointsBody.
  ///
  /// In en, this message translates to:
  /// **'Rows are numbered on the card\'s colour, each with its emoji if one was chosen, the label in bold and the value below. Values, actions and photos work as in Facts.'**
  String get helpCheatsheetDetailKeyPointsBody;

  /// No description provided for @helpCheatsheetDetailOpenSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Open the note'**
  String get helpCheatsheetDetailOpenSourceTitle;

  /// No description provided for @helpCheatsheetDetailOpenSourceBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the open button on a row to see where its value comes from. A contact opens on its contact screen; other notes open as notes. Long-press the row to see the raw note instead.'**
  String get helpCheatsheetDetailOpenSourceBody;

  /// No description provided for @helpCheatsheetDetailHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Cover header'**
  String get helpCheatsheetDetailHeaderTitle;

  /// No description provided for @helpCheatsheetDetailHeaderBody.
  ///
  /// In en, this message translates to:
  /// **'The top of the card shows its colour and pattern or its cover photo, its icon, its title, and its group with the number of rows. Change the look in the designer.'**
  String get helpCheatsheetDetailHeaderBody;

  /// No description provided for @helpCheatsheetDetailLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Locked cover'**
  String get helpCheatsheetDetailLockTitle;

  /// No description provided for @helpCheatsheetDetailLockBody.
  ///
  /// In en, this message translates to:
  /// **'When the cover photo is protected and the vault is locked, the header shows a lock tile instead. Tap it to unlock and see the photo.'**
  String get helpCheatsheetDetailLockBody;

  /// No description provided for @helpCheatsheetDesignerTitle.
  ///
  /// In en, this message translates to:
  /// **'Designing a cheatsheet'**
  String get helpCheatsheetDesignerTitle;

  /// No description provided for @helpCheatsheetDesignerSummary.
  ///
  /// In en, this message translates to:
  /// **'Name the card, choose how it looks, then point each row at a piece of a note.'**
  String get helpCheatsheetDesignerSummary;

  /// No description provided for @helpCheatsheetDesignerLookTitle.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get helpCheatsheetDesignerLookTitle;

  /// No description provided for @helpCheatsheetDesignerLookBody.
  ///
  /// In en, this message translates to:
  /// **'Look holds the colour, pattern, icon, cover and layout. It starts open on a new card and folded on an existing one; tap its header to open or fold it. The small tile in the header previews the card as it will appear in the wallet.'**
  String get helpCheatsheetDesignerLookBody;

  /// No description provided for @helpCheatsheetDesignerIconTitle.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get helpCheatsheetDesignerIconTitle;

  /// No description provided for @helpCheatsheetDesignerIconBody.
  ///
  /// In en, this message translates to:
  /// **'Choose an emoji for the card. Search in English or Chinese, or type any emoji yourself.'**
  String get helpCheatsheetDesignerIconBody;

  /// No description provided for @helpCheatsheetDesignerCoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Cover photo'**
  String get helpCheatsheetDesignerCoverTitle;

  /// No description provided for @helpCheatsheetDesignerCoverBody.
  ///
  /// In en, this message translates to:
  /// **'Take a photo, choose one from your photos or scan a document to use as the card\'s background; a dark band behind the title keeps the text readable. Remove it any time and the colour comes back. Covers are available in Local and Cloud Storage modes.'**
  String get helpCheatsheetDesignerCoverBody;

  /// No description provided for @helpCheatsheetDesignerLayoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get helpCheatsheetDesignerLayoutTitle;

  /// No description provided for @helpCheatsheetDesignerLayoutBody.
  ///
  /// In en, this message translates to:
  /// **'Facts shows each label beside its value. Key points numbers the rows and colours them with the card\'s theme, which suits books and documents.'**
  String get helpCheatsheetDesignerLayoutBody;

  /// No description provided for @helpCheatsheetDesignerSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a note for a row'**
  String get helpCheatsheetDesignerSourceTitle;

  /// No description provided for @helpCheatsheetDesignerSourceBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the link line under a row to choose where its value comes from. The Notes screen opens with its search, tags and filters; tap the note, then choose a field, a section, a photo or the whole note. Back from that step returns to the Notes screen.'**
  String get helpCheatsheetDesignerSourceBody;

  /// No description provided for @helpCheatsheetDesignerRowEmojiTitle.
  ///
  /// In en, this message translates to:
  /// **'Row emoji'**
  String get helpCheatsheetDesignerRowEmojiTitle;

  /// No description provided for @helpCheatsheetDesignerRowEmojiBody.
  ///
  /// In en, this message translates to:
  /// **'In Key points, each row can carry its own emoji. Switching to Facts hides them without deleting them.'**
  String get helpCheatsheetDesignerRowEmojiBody;

  /// No description provided for @helpCheatsheetDesignerResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset look'**
  String get helpCheatsheetDesignerResetTitle;

  /// No description provided for @helpCheatsheetDesignerResetBody.
  ///
  /// In en, this message translates to:
  /// **'Returns the colour, pattern, icon and layout to the template\'s defaults, removes the cover photo (in Cloud API mode the cover is kept) and clears every row emoji.'**
  String get helpCheatsheetDesignerResetBody;

  /// No description provided for @contactCustomRelationship.
  ///
  /// In en, this message translates to:
  /// **'Describe the relationship'**
  String get contactCustomRelationship;

  /// No description provided for @contactSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the contact'**
  String get contactSaveFailed;

  /// No description provided for @settingsContactSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort contacts by'**
  String get settingsContactSortBy;

  /// No description provided for @settingsContactSortFamily.
  ///
  /// In en, this message translates to:
  /// **'Family name'**
  String get settingsContactSortFamily;

  /// No description provided for @settingsContactSortGiven.
  ///
  /// In en, this message translates to:
  /// **'Given name'**
  String get settingsContactSortGiven;

  /// No description provided for @helpContactsSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort order'**
  String get helpContactsSortTitle;

  /// No description provided for @helpContactsSortBody.
  ///
  /// In en, this message translates to:
  /// **'Contacts are sorted by family name. To sort by given name instead, change Sort contacts by in Settings. Chinese names sort by their pinyin, next to Latin names.'**
  String get helpContactsSortBody;

  /// No description provided for @contactNameOptions.
  ///
  /// In en, this message translates to:
  /// **'More name options'**
  String get contactNameOptions;

  /// No description provided for @contactNameOrder.
  ///
  /// In en, this message translates to:
  /// **'Name order'**
  String get contactNameOrder;

  /// No description provided for @contactNameOrderAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get contactNameOrderAuto;

  /// No description provided for @contactNameOrderGivenFirst.
  ///
  /// In en, this message translates to:
  /// **'Given name first'**
  String get contactNameOrderGivenFirst;

  /// No description provided for @contactNameOrderFamilyFirst.
  ///
  /// In en, this message translates to:
  /// **'Family name first'**
  String get contactNameOrderFamilyFirst;

  /// No description provided for @contactPhoneticFamily.
  ///
  /// In en, this message translates to:
  /// **'Family name phonetic'**
  String get contactPhoneticFamily;

  /// No description provided for @contactPhoneticGiven.
  ///
  /// In en, this message translates to:
  /// **'Given name phonetic'**
  String get contactPhoneticGiven;

  /// No description provided for @contactPhoneticInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use Latin letters, spaces and apostrophes only'**
  String get contactPhoneticInvalid;

  /// No description provided for @contactPhoneticFixToSave.
  ///
  /// In en, this message translates to:
  /// **'Fix the highlighted phonetic name to save'**
  String get contactPhoneticFixToSave;

  /// No description provided for @contactShownAs.
  ///
  /// In en, this message translates to:
  /// **'Shown as: {name}'**
  String contactShownAs(String name);

  /// No description provided for @helpContactEditNameOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'More name options'**
  String get helpContactEditNameOptionsTitle;

  /// No description provided for @helpContactEditNameOptionsBody.
  ///
  /// In en, this message translates to:
  /// **'Chinese names are shown family name first (张伟), other names given name first (John Smith). Name order changes this for one contact. The phonetic fields set how the name is sorted and searched; left empty, the pinyin shown in grey is used. This section opens by itself for Chinese names.'**
  String get helpContactEditNameOptionsBody;

  /// No description provided for @notesContactTitleFallback.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get notesContactTitleFallback;

  /// No description provided for @notesCalendarEventTitleFallback.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get notesCalendarEventTitleFallback;

  /// No description provided for @notesCheatsheetTitleFallback.
  ///
  /// In en, this message translates to:
  /// **'Cheatsheet card'**
  String get notesCheatsheetTitleFallback;

  /// No description provided for @notesCheatsheetPreview.
  ///
  /// In en, this message translates to:
  /// **'{group} · {count, plural, =1{1 row} other{{count} rows}}'**
  String notesCheatsheetPreview(String group, int count);

  /// No description provided for @notesFlag.
  ///
  /// In en, this message translates to:
  /// **'Flag'**
  String get notesFlag;

  /// No description provided for @notesUnflag.
  ///
  /// In en, this message translates to:
  /// **'Unflag'**
  String get notesUnflag;

  /// No description provided for @notesManageShort.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get notesManageShort;

  /// No description provided for @helpNotesListSwipesTitle.
  ///
  /// In en, this message translates to:
  /// **'Swipe a note'**
  String get helpNotesListSwipesTitle;

  /// No description provided for @helpNotesListSwipesBody.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to pin or unpin. Swipe left to flag it in your last-used colour, or to delete it. Deleted notes go to Recently Deleted for 30 days. Notes that belong to Contacts, Cheatsheets or Automobile show Manage instead of Delete.'**
  String get helpNotesListSwipesBody;

  /// No description provided for @notesPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get notesPin;

  /// No description provided for @notesUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get notesUnpin;

  /// No description provided for @notesFlagAction.
  ///
  /// In en, this message translates to:
  /// **'Flag…'**
  String get notesFlagAction;

  /// No description provided for @notesFlagSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Flag'**
  String get notesFlagSheetTitle;

  /// No description provided for @notesClearFlag.
  ///
  /// In en, this message translates to:
  /// **'Clear flag'**
  String get notesClearFlag;

  /// No description provided for @flagColorRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get flagColorRed;

  /// No description provided for @flagColorOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get flagColorOrange;

  /// No description provided for @flagColorYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get flagColorYellow;

  /// No description provided for @flagColorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get flagColorGreen;

  /// No description provided for @flagColorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get flagColorBlue;

  /// No description provided for @flagColorPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get flagColorPurple;

  /// No description provided for @flagColorGrey.
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get flagColorGrey;

  /// No description provided for @notesPinnedLabel.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get notesPinnedLabel;

  /// No description provided for @notesFlaggedLabel.
  ///
  /// In en, this message translates to:
  /// **'Flagged {color}'**
  String notesFlaggedLabel(String color);

  /// No description provided for @notesPinFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t pin the note'**
  String get notesPinFailed;

  /// No description provided for @notesFlagFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t flag the note'**
  String get notesFlagFailed;

  /// No description provided for @notesMovedToRecentlyDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get notesMovedToRecentlyDeleted;

  /// No description provided for @notesDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the note'**
  String get notesDeleteFailed;

  /// No description provided for @notesRestored.
  ///
  /// In en, this message translates to:
  /// **'Note restored'**
  String get notesRestored;

  /// No description provided for @notesRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore the note'**
  String get notesRestoreFailed;

  /// No description provided for @notesManageIn.
  ///
  /// In en, this message translates to:
  /// **'Manage in {place}'**
  String notesManageIn(String place);

  /// No description provided for @notesManagePlaceOwnScreen.
  ///
  /// In en, this message translates to:
  /// **'its own screen'**
  String get notesManagePlaceOwnScreen;

  /// No description provided for @helpNoteDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get helpNoteDetailTitle;

  /// No description provided for @helpNoteDetailSummary.
  ///
  /// In en, this message translates to:
  /// **'Read a note and use the ⋯ menu to pin, flag, edit or delete it.'**
  String get helpNoteDetailSummary;

  /// No description provided for @helpNoteDetailPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get helpNoteDetailPinTitle;

  /// No description provided for @helpNoteDetailPinBody.
  ///
  /// In en, this message translates to:
  /// **'Marks the note as pinned. Pins sync to your other devices. Choose Unpin to remove it.'**
  String get helpNoteDetailPinBody;

  /// No description provided for @helpNoteDetailFlagTitle.
  ///
  /// In en, this message translates to:
  /// **'Flag'**
  String get helpNoteDetailFlagTitle;

  /// No description provided for @helpNoteDetailFlagBody.
  ///
  /// In en, this message translates to:
  /// **'Marks the note with one of seven colours. Choose Clear flag to remove it.'**
  String get helpNoteDetailFlagBody;

  /// No description provided for @helpNoteDetailDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get helpNoteDetailDeleteTitle;

  /// No description provided for @helpNoteDetailDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Moves the note to Recently Deleted. Tap Undo in the message to bring it back right away, or restore it from Recently Deleted within 30 days.'**
  String get helpNoteDetailDeleteBody;

  /// No description provided for @helpNoteDetailRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get helpNoteDetailRestoreTitle;

  /// No description provided for @helpNoteDetailRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'A note moved to Recently Deleted shows a banner. Tap Restore to put it back in your notes.'**
  String get helpNoteDetailRestoreBody;

  /// No description provided for @helpNoteDetailExpandTitle.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get helpNoteDetailExpandTitle;

  /// No description provided for @helpNoteDetailExpandBody.
  ///
  /// In en, this message translates to:
  /// **'On a wide screen, tap the full-screen button at the top left to hide the side panel and the list so the note fills the screen. Tap it again to bring them back. Notes always opens with the list showing.'**
  String get helpNoteDetailExpandBody;

  /// No description provided for @notesExpandNoteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get notesExpandNoteTooltip;

  /// No description provided for @notesCollapseNoteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get notesCollapseNoteTooltip;

  /// No description provided for @helpNoteDetailManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage in …'**
  String get helpNoteDetailManageTitle;

  /// No description provided for @helpNoteDetailManageBody.
  ///
  /// In en, this message translates to:
  /// **'Contacts, cheatsheet cards, cars, gas logs and other records are deleted from their own screens, not from Notes. Pin and flag still work here.'**
  String get helpNoteDetailManageBody;

  /// No description provided for @notesDensityCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get notesDensityCompact;

  /// No description provided for @notesDensityStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get notesDensityStandard;

  /// No description provided for @notesDensityRich.
  ///
  /// In en, this message translates to:
  /// **'Rich'**
  String get notesDensityRich;

  /// No description provided for @notesRowSemantics.
  ///
  /// In en, this message translates to:
  /// **'{title}, {date}'**
  String notesRowSemantics(String title, String date);

  /// No description provided for @notesRowSemanticsFlagged.
  ///
  /// In en, this message translates to:
  /// **'flagged {color}'**
  String notesRowSemanticsFlagged(String color);

  /// No description provided for @notesRowSemanticsPinned.
  ///
  /// In en, this message translates to:
  /// **'pinned'**
  String get notesRowSemanticsPinned;

  /// No description provided for @notesRowMoreTags.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String notesRowMoreTags(String count);

  /// No description provided for @notesViewTooltip.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get notesViewTooltip;

  /// No description provided for @notesFiltered.
  ///
  /// In en, this message translates to:
  /// **'Filtered'**
  String get notesFiltered;

  /// No description provided for @notesSearchClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get notesSearchClearTooltip;

  /// No description provided for @notesSearchClearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get notesSearchClearAction;

  /// No description provided for @notesNoneInView.
  ///
  /// In en, this message translates to:
  /// **'No notes here'**
  String get notesNoneInView;

  /// No description provided for @notesRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get notesRetry;

  /// No description provided for @notesGroupPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get notesGroupPinned;

  /// No description provided for @notesGroupToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get notesGroupToday;

  /// No description provided for @notesGroupYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get notesGroupYesterday;

  /// No description provided for @notesGroupThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get notesGroupThisWeek;

  /// No description provided for @notesGroupThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get notesGroupThisMonth;

  /// No description provided for @notesGroupUnflagged.
  ///
  /// In en, this message translates to:
  /// **'Unflagged'**
  String get notesGroupUnflagged;

  /// No description provided for @notesSortDateNewest.
  ///
  /// In en, this message translates to:
  /// **'Date — newest first'**
  String get notesSortDateNewest;

  /// No description provided for @notesSortDateOldest.
  ///
  /// In en, this message translates to:
  /// **'Date — oldest first'**
  String get notesSortDateOldest;

  /// No description provided for @notesSortLastModified.
  ///
  /// In en, this message translates to:
  /// **'Last modified'**
  String get notesSortLastModified;

  /// No description provided for @notesSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title — A → Z'**
  String get notesSortTitle;

  /// No description provided for @notesSortFlag.
  ///
  /// In en, this message translates to:
  /// **'Flag colour'**
  String get notesSortFlag;

  /// No description provided for @notesViewRows.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get notesViewRows;

  /// No description provided for @notesViewSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get notesViewSort;

  /// No description provided for @helpNotesListTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get helpNotesListTitle;

  /// No description provided for @helpNotesListSummary.
  ///
  /// In en, this message translates to:
  /// **'Every note in one list, grouped by date, title or flag. Search, filter and choose how rows look from the top bar. Pull down to sync.'**
  String get helpNotesListSummary;

  /// No description provided for @helpNotesListViewTitle.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get helpNotesListViewTitle;

  /// No description provided for @helpNotesListViewBody.
  ///
  /// In en, this message translates to:
  /// **'Choose how much each row shows (compact, standard or rich) and how the list is sorted: by date, last modified, title or flag colour. Row style is kept on this device.'**
  String get helpNotesListViewBody;

  /// No description provided for @helpNotesListPinnedTitle.
  ///
  /// In en, this message translates to:
  /// **'Pinned section'**
  String get helpNotesListPinnedTitle;

  /// No description provided for @helpNotesListPinnedBody.
  ///
  /// In en, this message translates to:
  /// **'Pinned notes that match the current filter and search sit at the top of every sort, and are not repeated further down. Pin a note from its ⋯ menu.'**
  String get helpNotesListPinnedBody;

  /// No description provided for @helpNotesListDatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Date sections'**
  String get helpNotesListDatesTitle;

  /// No description provided for @helpNotesListDatesBody.
  ///
  /// In en, this message translates to:
  /// **'When sorted by date, notes are grouped into Today, Yesterday, This week, This month and then by month. The section header stays at the top while you scroll through it.'**
  String get helpNotesListDatesBody;

  /// No description provided for @helpNotesListFlagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Flags'**
  String get helpNotesListFlagsTitle;

  /// No description provided for @helpNotesListFlagsBody.
  ///
  /// In en, this message translates to:
  /// **'A flag marks a note with a colour. Sort by flag colour to group flagged notes by colour, with unflagged notes last.'**
  String get helpNotesListFlagsBody;

  /// No description provided for @helpNotesListSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get helpNotesListSearchTitle;

  /// No description provided for @helpNotesListSearchBody.
  ///
  /// In en, this message translates to:
  /// **'Type to search titles, text, tags and what a note is attached to. Matches are highlighted. The search stays applied when you come back; clear it with the × in the box.'**
  String get helpNotesListSearchBody;

  /// No description provided for @helpNotesListFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Side panel'**
  String get helpNotesListFilterTitle;

  /// No description provided for @helpNotesListFilterBody.
  ///
  /// In en, this message translates to:
  /// **'Open the side panel (☰) to filter by Pinned, Flagged (by colour), Today, a domain, a tag or a smart filter; the numbers show how many notes each holds. Long-press one of your saved searches to rename, move or delete it. On a wide screen the panel stays open beside the list, until you hide it with the side-panel button.'**
  String get helpNotesListFilterBody;

  /// No description provided for @helpNotesListSidebarTitle.
  ///
  /// In en, this message translates to:
  /// **'Hide the side panel'**
  String get helpNotesListSidebarTitle;

  /// No description provided for @helpNotesListSidebarBody.
  ///
  /// In en, this message translates to:
  /// **'On a wide screen the side panel stays beside the list. Tap the side-panel button at the top to hide it and give the open note more room; tap it again to bring it back. Each device remembers its own choice.'**
  String get helpNotesListSidebarBody;

  /// No description provided for @notesTokenHasPhoto.
  ///
  /// In en, this message translates to:
  /// **'Has photos'**
  String get notesTokenHasPhoto;

  /// No description provided for @notesTokenHasPlace.
  ///
  /// In en, this message translates to:
  /// **'Has place'**
  String get notesTokenHasPlace;

  /// No description provided for @notesTokenHasAttachment.
  ///
  /// In en, this message translates to:
  /// **'Has attachments'**
  String get notesTokenHasAttachment;

  /// No description provided for @notesTokenPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get notesTokenPinned;

  /// No description provided for @notesTokenLast7d.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get notesTokenLast7d;

  /// No description provided for @notesTokenLast30d.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get notesTokenLast30d;

  /// No description provided for @notesTokenLast90d.
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get notesTokenLast90d;

  /// No description provided for @notesTokenFlag.
  ///
  /// In en, this message translates to:
  /// **'{color} flag'**
  String notesTokenFlag(String color);

  /// No description provided for @notesTokenParent.
  ///
  /// In en, this message translates to:
  /// **'Attached to {subject}'**
  String notesTokenParent(String subject);

  /// No description provided for @notesTokenTag.
  ///
  /// In en, this message translates to:
  /// **'#{name}'**
  String notesTokenTag(String name);

  /// No description provided for @notesTokenDateRange.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String notesTokenDateRange(String from, String to);

  /// No description provided for @notesTokenRemoved.
  ///
  /// In en, this message translates to:
  /// **'{label} (removed)'**
  String notesTokenRemoved(String label);

  /// No description provided for @notesTokenRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove {label}'**
  String notesTokenRemoveTooltip(String label);

  /// No description provided for @notesTokenUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown filter'**
  String get notesTokenUnknown;

  /// No description provided for @notesRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get notesRecentSearches;

  /// No description provided for @notesRecentSearchesClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get notesRecentSearchesClear;

  /// No description provided for @notesScopeAll.
  ///
  /// In en, this message translates to:
  /// **'All notes'**
  String get notesScopeAll;

  /// No description provided for @notesScopeCurrent.
  ///
  /// In en, this message translates to:
  /// **'In {source}'**
  String notesScopeCurrent(String source);

  /// No description provided for @notesSuggestionsHeader.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get notesSuggestionsHeader;

  /// No description provided for @helpNotesListTokensTitle.
  ///
  /// In en, this message translates to:
  /// **'Search tokens'**
  String get helpNotesListTokensTitle;

  /// No description provided for @helpNotesListTokensBody.
  ///
  /// In en, this message translates to:
  /// **'As you type, suggestions appear for tags, domains, kinds of note (such as Gas Log), flags, attached-to notes, photos, places and date ranges. Tap one to add it as a chip; tap a chip\'s ✕ (or press Backspace in an empty box on a keyboard) to remove it. While a filter is active, choose whether the search covers all notes or only that filter. Tap the empty search box to see your recent searches.'**
  String get helpNotesListTokensBody;

  /// No description provided for @notesNoMatchesFilters.
  ///
  /// In en, this message translates to:
  /// **'No notes match this search'**
  String get notesNoMatchesFilters;

  /// No description provided for @notesSaveSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save search'**
  String get notesSaveSearchTooltip;

  /// No description provided for @notesSaveSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Save search'**
  String get notesSaveSearchTitle;

  /// No description provided for @notesSaveSearchNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get notesSaveSearchNameLabel;

  /// No description provided for @notesSaveSearchSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get notesSaveSearchSave;

  /// No description provided for @notesSavedSearchSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{name}\"'**
  String notesSavedSearchSaved(String name);

  /// No description provided for @notesSavedSearchSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the search'**
  String get notesSavedSearchSaveFailed;

  /// No description provided for @notesSavedSearchUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the saved search'**
  String get notesSavedSearchUpdateFailed;

  /// No description provided for @notesSavedSearchesHeader.
  ///
  /// In en, this message translates to:
  /// **'Saved searches'**
  String get notesSavedSearchesHeader;

  /// No description provided for @notesSavedSearchRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get notesSavedSearchRename;

  /// No description provided for @notesSavedSearchRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename saved search'**
  String get notesSavedSearchRenameTitle;

  /// No description provided for @notesSavedSearchMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get notesSavedSearchMoveUp;

  /// No description provided for @notesSavedSearchMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get notesSavedSearchMoveDown;

  /// No description provided for @notesSavedSearchDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get notesSavedSearchDelete;

  /// No description provided for @notesSavedSearchDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\"'**
  String notesSavedSearchDeleted(String name);

  /// No description provided for @notesSavedSearchDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the saved search'**
  String get notesSavedSearchDeleteFailed;

  /// No description provided for @notesSavedSearchRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored \"{name}\"'**
  String notesSavedSearchRestored(String name);

  /// No description provided for @notesSavedSearchRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore the saved search'**
  String get notesSavedSearchRestoreFailed;

  /// No description provided for @notesSavedSearchMissing.
  ///
  /// In en, this message translates to:
  /// **'This saved search was deleted'**
  String get notesSavedSearchMissing;

  /// No description provided for @notesShowAllNotes.
  ///
  /// In en, this message translates to:
  /// **'Show all notes'**
  String get notesShowAllNotes;

  /// No description provided for @helpNotesListSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved searches'**
  String get helpNotesListSavedTitle;

  /// No description provided for @helpNotesListSavedBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the bookmark beside the search box to save the current search, filters and tokens included. Saved searches appear in the side panel; tap one to open it, or long-press it to rename, move or delete it. They sync to your other devices.'**
  String get helpNotesListSavedBody;

  /// No description provided for @notesSmartWithPhotos.
  ///
  /// In en, this message translates to:
  /// **'With photos'**
  String get notesSmartWithPhotos;

  /// No description provided for @notesSmartWithPlace.
  ///
  /// In en, this message translates to:
  /// **'With place'**
  String get notesSmartWithPlace;

  /// No description provided for @notesSmartLast7d.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get notesSmartLast7d;

  /// No description provided for @notesSidebarDomains.
  ///
  /// In en, this message translates to:
  /// **'Domains'**
  String get notesSidebarDomains;

  /// No description provided for @notesSidebarTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get notesSidebarTags;

  /// No description provided for @notesSidebarSmartFilters.
  ///
  /// In en, this message translates to:
  /// **'Smart filters'**
  String get notesSidebarSmartFilters;

  /// No description provided for @notesSidebarFlagged.
  ///
  /// In en, this message translates to:
  /// **'Flagged'**
  String get notesSidebarFlagged;

  /// No description provided for @notesMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filters and lists'**
  String get notesMenuTooltip;

  /// No description provided for @notesHideSidebarTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hide side panel'**
  String get notesHideSidebarTooltip;

  /// No description provided for @notesShowSidebarTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show side panel'**
  String get notesShowSidebarTooltip;

  /// No description provided for @notesChipMoreTooltip.
  ///
  /// In en, this message translates to:
  /// **'More filters'**
  String get notesChipMoreTooltip;

  /// No description provided for @helpNotesListChipsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick filters'**
  String get helpNotesListChipsTitle;

  /// No description provided for @helpNotesListChipsBody.
  ///
  /// In en, this message translates to:
  /// **'The row under the search box switches between All, Pinned, Flagged and the domains and tags you use most; it learns from what you pick. Tap a selected chip again to go back to All, or tap ＋ to open the side panel with every filter.'**
  String get helpNotesListChipsBody;

  /// No description provided for @notesBulkDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Deleted 1 note} other{Deleted {count} notes}}'**
  String notesBulkDeleted(int count);

  /// No description provided for @notesBulkDeletedSkipped.
  ///
  /// In en, this message translates to:
  /// **'Deleted {count} · {skipped} skipped'**
  String notesBulkDeletedSkipped(int count, int skipped);

  /// No description provided for @notesBulkNothingDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This note is managed in its own screen} other{These {count} notes are managed in their own screens}}'**
  String notesBulkNothingDeleted(int count);

  /// No description provided for @notesBulkDeleteSomeFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete some notes. They stay selected.'**
  String get notesBulkDeleteSomeFailed;

  /// No description provided for @notesBulkRestored.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Restored 1 note} other{Restored {count} notes}}'**
  String notesBulkRestored(int count);

  /// No description provided for @notesBulkRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore the notes'**
  String get notesBulkRestoreFailed;

  /// No description provided for @notesBulkPinPartial.
  ///
  /// In en, this message translates to:
  /// **'Pinned {done} of {total} notes'**
  String notesBulkPinPartial(int done, int total);

  /// No description provided for @notesBulkUnpinPartial.
  ///
  /// In en, this message translates to:
  /// **'Unpinned {done} of {total} notes'**
  String notesBulkUnpinPartial(int done, int total);

  /// No description provided for @notesBulkFlagPartial.
  ///
  /// In en, this message translates to:
  /// **'Flagged {done} of {total} notes'**
  String notesBulkFlagPartial(int done, int total);

  /// No description provided for @notesBulkUnflagPartial.
  ///
  /// In en, this message translates to:
  /// **'Unflagged {done} of {total} notes'**
  String notesBulkUnflagPartial(int done, int total);

  /// No description provided for @notesBulkTagPartial.
  ///
  /// In en, this message translates to:
  /// **'Tagged {done} of {total} notes'**
  String notesBulkTagPartial(int done, int total);

  /// No description provided for @notesBulkTagsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get notesBulkTagsTooltip;

  /// No description provided for @notesShareAction.
  ///
  /// In en, this message translates to:
  /// **'Share…'**
  String get notesShareAction;

  /// No description provided for @notesShareFrom.
  ///
  /// In en, this message translates to:
  /// **'Share from {place}'**
  String notesShareFrom(String place);

  /// No description provided for @notesShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share the note'**
  String get notesShareFailed;

  /// No description provided for @notesShareVideoLabel.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get notesShareVideoLabel;

  /// No description provided for @notesAttachToAction.
  ///
  /// In en, this message translates to:
  /// **'Attach to…'**
  String get notesAttachToAction;

  /// No description provided for @notesAttached.
  ///
  /// In en, this message translates to:
  /// **'Attached to \"{title}\"'**
  String notesAttached(String title);

  /// No description provided for @notesAttachFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t attach the note'**
  String get notesAttachFailed;

  /// No description provided for @notesAttachUndone.
  ///
  /// In en, this message translates to:
  /// **'Attachment undone'**
  String get notesAttachUndone;

  /// No description provided for @notesAttachUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo the attachment'**
  String get notesAttachUndoFailed;

  /// No description provided for @notesSelectAction.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get notesSelectAction;

  /// No description provided for @helpNotesListLongPressTitle.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold a note'**
  String get helpNotesListLongPressTitle;

  /// No description provided for @helpNotesListLongPressBody.
  ///
  /// In en, this message translates to:
  /// **'Opens a menu to pin, flag, tag, attach the note to another note, share it as text, select it, or delete it. Notes from Contacts, Cheatsheets or Automobile are shared and deleted from their own screens.'**
  String get helpNotesListLongPressBody;

  /// No description provided for @notesSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Select notes} =1{1 selected} other{{count} selected}}'**
  String notesSelectedCount(int count);

  /// No description provided for @notesSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get notesSelectAll;

  /// No description provided for @notesDoneAction.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get notesDoneAction;

  /// No description provided for @helpNotesListSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'Select several notes'**
  String get helpNotesListSelectTitle;

  /// No description provided for @helpNotesListSelectBody.
  ///
  /// In en, this message translates to:
  /// **'Tap Edit (on Android, touch and hold a note and choose Select), then tap notes to select them. Pin, flag, tag or delete them all at once; Select All picks every note in the current list. One Undo brings back a bulk delete. Notes from Contacts, Cheatsheets or Automobile are skipped when deleting.'**
  String get helpNotesListSelectBody;

  /// No description provided for @notesRecentlyDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Recently Deleted'**
  String get notesRecentlyDeletedTitle;

  /// No description provided for @notesDeletesInDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Deletes in 1 day} other{Deletes in {days} days}}'**
  String notesDeletesInDays(int days);

  /// No description provided for @notesRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get notesRestoreAction;

  /// No description provided for @notesMovedToRecentlyDeletedBanner.
  ///
  /// In en, this message translates to:
  /// **'This note was moved to Recently Deleted'**
  String get notesMovedToRecentlyDeletedBanner;

  /// No description provided for @notesParentDeleted.
  ///
  /// In en, this message translates to:
  /// **'(deleted note)'**
  String get notesParentDeleted;

  /// No description provided for @notesDeleteNow.
  ///
  /// In en, this message translates to:
  /// **'Delete Now'**
  String get notesDeleteNow;

  /// No description provided for @notesDeleteNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this note now?'**
  String get notesDeleteNowTitle;

  /// No description provided for @notesDeleteForGoodBody.
  ///
  /// In en, this message translates to:
  /// **'It will be removed from all your devices. This can\'t be undone.'**
  String get notesDeleteForGoodBody;

  /// No description provided for @notesEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Empty…'**
  String get notesEmptyAction;

  /// No description provided for @notesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 note now?} other{Delete {count} notes now?}}'**
  String notesEmptyTitle(int count);

  /// No description provided for @notesDeletedForGood.
  ///
  /// In en, this message translates to:
  /// **'Note deleted for good'**
  String get notesDeletedForGood;

  /// No description provided for @notesEmptied.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Deleted 1 note for good} other{Deleted {count} notes for good}}'**
  String notesEmptied(int count);

  /// No description provided for @notesEmptyPartial.
  ///
  /// In en, this message translates to:
  /// **'Deleted {done} of {total} notes for good'**
  String notesEmptyPartial(int done, int total);

  /// No description provided for @notesKeptLiveElsewhere.
  ///
  /// In en, this message translates to:
  /// **'This note was restored on another device, so it was kept'**
  String get notesKeptLiveElsewhere;

  /// No description provided for @notesRecentlyDeletedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recently deleted notes'**
  String get notesRecentlyDeletedEmpty;

  /// No description provided for @helpNotesRecentlyDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Recently Deleted'**
  String get helpNotesRecentlyDeletedTitle;

  /// No description provided for @helpNotesRecentlyDeletedSummary.
  ///
  /// In en, this message translates to:
  /// **'Notes you delete stay here for 30 days, then are removed for good.'**
  String get helpNotesRecentlyDeletedSummary;

  /// No description provided for @helpNotesRecentlyDeletedRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get helpNotesRecentlyDeletedRestoreTitle;

  /// No description provided for @helpNotesRecentlyDeletedRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'Swipe a note right and tap Restore to put it back in your notes.'**
  String get helpNotesRecentlyDeletedRestoreBody;

  /// No description provided for @helpNotesRecentlyDeletedDeleteNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Now'**
  String get helpNotesRecentlyDeletedDeleteNowTitle;

  /// No description provided for @helpNotesRecentlyDeletedDeleteNowBody.
  ///
  /// In en, this message translates to:
  /// **'Swipe a note left and tap Delete Now to remove it from all your devices right away. This can\'t be undone.'**
  String get helpNotesRecentlyDeletedDeleteNowBody;

  /// No description provided for @helpNotesRecentlyDeletedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get helpNotesRecentlyDeletedEmptyTitle;

  /// No description provided for @helpNotesRecentlyDeletedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Removes every note listed here from all your devices. This can\'t be undone.'**
  String get helpNotesRecentlyDeletedEmptyBody;

  /// No description provided for @helpNotesListRecentlyDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Recently Deleted'**
  String get helpNotesListRecentlyDeletedTitle;

  /// No description provided for @helpNotesListRecentlyDeletedBody.
  ///
  /// In en, this message translates to:
  /// **'Open the side panel and tap Recently Deleted to restore a deleted note within 30 days.'**
  String get helpNotesListRecentlyDeletedBody;

  /// No description provided for @notesTagsAction.
  ///
  /// In en, this message translates to:
  /// **'Tags…'**
  String get notesTagsAction;

  /// No description provided for @notesTagPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get notesTagPickerTitle;

  /// No description provided for @notesTagPickerHint.
  ///
  /// In en, this message translates to:
  /// **'Find or create a tag'**
  String get notesTagPickerHint;

  /// No description provided for @notesTagCreate.
  ///
  /// In en, this message translates to:
  /// **'Create “{name}”'**
  String notesTagCreate(String name);

  /// No description provided for @notesTagPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Type a name to create one.'**
  String get notesTagPickerEmpty;

  /// No description provided for @notesTagFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change the note\'s tags'**
  String get notesTagFailed;

  /// No description provided for @notesTagCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the tag'**
  String get notesTagCreateFailed;

  /// No description provided for @notesEditorTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get notesEditorTagsLabel;

  /// No description provided for @notesEditorTagsHint.
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get notesEditorTagsHint;

  /// No description provided for @notesEditorRemoveTag.
  ///
  /// In en, this message translates to:
  /// **'Remove tag {name}'**
  String notesEditorRemoveTag(String name);

  /// No description provided for @notesManageTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Tags'**
  String get notesManageTagsTitle;

  /// No description provided for @notesManageTagsRow.
  ///
  /// In en, this message translates to:
  /// **'Manage tags…'**
  String get notesManageTagsRow;

  /// No description provided for @notesManageTagsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No notes} =1{1 note} other{{count} notes}}'**
  String notesManageTagsCount(int count);

  /// No description provided for @notesManageTagsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Add tags in a note\'s editor or from its long-press menu.'**
  String get notesManageTagsEmpty;

  /// No description provided for @notesRenameTag.
  ///
  /// In en, this message translates to:
  /// **'Rename…'**
  String get notesRenameTag;

  /// No description provided for @notesRenameTagTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename Tag'**
  String get notesRenameTagTitle;

  /// No description provided for @notesMergeTag.
  ///
  /// In en, this message translates to:
  /// **'Merge into…'**
  String get notesMergeTag;

  /// No description provided for @notesMergeTagConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move {count, plural, =1{1 note} other{{count} notes}} from “{from}” to “{to}” and delete “{from}”?'**
  String notesMergeTagConfirm(int count, String from, String to);

  /// No description provided for @notesMergeTagAction.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get notesMergeTagAction;

  /// No description provided for @notesTagNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A tag named “{name}” already exists. Merge into it?'**
  String notesTagNameTaken(String name);

  /// No description provided for @notesDeleteTag.
  ///
  /// In en, this message translates to:
  /// **'Delete…'**
  String get notesDeleteTag;

  /// No description provided for @notesDeleteTagConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete the tag “{name}”? It is removed from {count, plural, =1{1 note} other{{count} notes}}. The notes stay.'**
  String notesDeleteTagConfirm(String name, int count);

  /// No description provided for @notesManageTagsFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change the tag'**
  String get notesManageTagsFailed;

  /// No description provided for @helpManageTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Tags'**
  String get helpManageTagsTitle;

  /// No description provided for @helpManageTagsSummary.
  ///
  /// In en, this message translates to:
  /// **'Rename, merge or delete your tags. Changes apply to every note that has the tag.'**
  String get helpManageTagsSummary;

  /// No description provided for @helpManageTagsRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get helpManageTagsRenameTitle;

  /// No description provided for @helpManageTagsRenameBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a tag, then Rename. If the new name is taken, you can merge the two.'**
  String get helpManageTagsRenameBody;

  /// No description provided for @helpManageTagsMergeTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get helpManageTagsMergeTitle;

  /// No description provided for @helpManageTagsMergeBody.
  ///
  /// In en, this message translates to:
  /// **'Moves every note to the tag you pick and deletes the other tag.'**
  String get helpManageTagsMergeBody;

  /// No description provided for @helpManageTagsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get helpManageTagsDeleteTitle;

  /// No description provided for @helpManageTagsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Removes the tag from its notes. The notes themselves are kept.'**
  String get helpManageTagsDeleteBody;

  /// No description provided for @helpNotesListTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get helpNotesListTagsTitle;

  /// No description provided for @helpNotesListTagsBody.
  ///
  /// In en, this message translates to:
  /// **'Add tags in a note\'s editor or with Tags… on its long-press menu. Pick a tag in the side panel to see its notes; Manage tags… renames, merges or deletes them.'**
  String get helpNotesListTagsBody;

  /// No description provided for @notesVideoLinkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'May no longer be available'**
  String get notesVideoLinkUnavailable;

  /// No description provided for @helpNoteDetailVideoLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Video links'**
  String get helpNoteDetailVideoLinkTitle;

  /// No description provided for @helpNoteDetailVideoLinkBody.
  ///
  /// In en, this message translates to:
  /// **'A YouTube or Bilibili link on its own line shows as a card. Tap it to watch in their app; the ◀ Hmm button at the top-left brings you back to this note.'**
  String get helpNoteDetailVideoLinkBody;

  /// No description provided for @notesAddVideoLinkTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add video link'**
  String get notesAddVideoLinkTooltip;

  /// No description provided for @notesAddVideoLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Add video link'**
  String get notesAddVideoLinkTitle;

  /// No description provided for @notesAddVideoLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a YouTube or Bilibili link'**
  String get notesAddVideoLinkHint;

  /// No description provided for @notesAddVideoLinkAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get notesAddVideoLinkAdd;

  /// No description provided for @notesAddVideoLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'That doesn\'t look like a link'**
  String get notesAddVideoLinkInvalid;

  /// No description provided for @notesVideoPlay.
  ///
  /// In en, this message translates to:
  /// **'Play video'**
  String get notesVideoPlay;

  /// No description provided for @notesVideoPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get notesVideoPause;

  /// No description provided for @notesVideoFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get notesVideoFullScreen;

  /// No description provided for @notesVideoNotOnDevice.
  ///
  /// In en, this message translates to:
  /// **'This video is only on the device that added it, for now.'**
  String get notesVideoNotOnDevice;

  /// No description provided for @notesVideoSaveToPhotos.
  ///
  /// In en, this message translates to:
  /// **'Save to Photos'**
  String get notesVideoSaveToPhotos;

  /// No description provided for @notesVideoKeepOffline.
  ///
  /// In en, this message translates to:
  /// **'Keep offline'**
  String get notesVideoKeepOffline;

  /// No description provided for @notesVideoKeepOfflineFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not change Keep offline'**
  String get notesVideoKeepOfflineFailed;

  /// No description provided for @notesVideoKeepOfflineFetchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download this video. It will try again after the next sync.'**
  String get notesVideoKeepOfflineFetchFailed;

  /// No description provided for @notesVideoShare.
  ///
  /// In en, this message translates to:
  /// **'Share…'**
  String get notesVideoShare;

  /// No description provided for @notesVideoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from note'**
  String get notesVideoRemove;

  /// No description provided for @notesVideoSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to Photos'**
  String get notesVideoSaved;

  /// No description provided for @notesVideoPhotosDenied.
  ///
  /// In en, this message translates to:
  /// **'Hmm can\'t add to Photos. Allow it in Settings.'**
  String get notesVideoPhotosDenied;

  /// No description provided for @notesVideoSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the video'**
  String get notesVideoSaveFailed;

  /// No description provided for @notesVideoShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share the video'**
  String get notesVideoShareFailed;

  /// No description provided for @notesVideoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Video removed'**
  String get notesVideoRemoved;

  /// No description provided for @notesVideoRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove the video'**
  String get notesVideoRemoveFailed;

  /// No description provided for @notesVideoRestored.
  ///
  /// In en, this message translates to:
  /// **'Video restored'**
  String get notesVideoRestored;

  /// No description provided for @notesVideoRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore the video'**
  String get notesVideoRestoreFailed;

  /// No description provided for @notesVideoUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading {percent}%'**
  String notesVideoUploading(String percent);

  /// No description provided for @notesVideoWaitingForWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi'**
  String get notesVideoWaitingForWifi;

  /// No description provided for @notesVideoUploadRetry.
  ///
  /// In en, this message translates to:
  /// **'Upload will retry'**
  String get notesVideoUploadRetry;

  /// No description provided for @notesVideoStillUploading.
  ///
  /// In en, this message translates to:
  /// **'Still uploading from another device'**
  String get notesVideoStillUploading;

  /// No description provided for @notesVideoMobileDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload over mobile data?'**
  String get notesVideoMobileDataTitle;

  /// No description provided for @notesVideoMobileDataBody.
  ///
  /// In en, this message translates to:
  /// **'This video is {size}. Uploading it now uses that much mobile data.'**
  String notesVideoMobileDataBody(String size);

  /// No description provided for @notesVideoMobileDataUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload now using mobile data'**
  String get notesVideoMobileDataUpload;

  /// No description provided for @notesVideoMobileDataCancel.
  ///
  /// In en, this message translates to:
  /// **'Wait for Wi-Fi'**
  String get notesVideoMobileDataCancel;

  /// No description provided for @notesVideoDownload.
  ///
  /// In en, this message translates to:
  /// **'Download and play'**
  String get notesVideoDownload;

  /// No description provided for @notesVideoDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {percent}%. Tap to cancel.'**
  String notesVideoDownloading(String percent);

  /// No description provided for @notesVideoDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download the video'**
  String get notesVideoDownloadFailed;

  /// No description provided for @helpNoteDetailVideoTitle.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get helpNoteDetailVideoTitle;

  /// No description provided for @helpNoteDetailVideoBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a video to play it full screen. On iPad it plays in place, with play/pause, a scrub bar and a full-screen button that carries on from the same spot. With OneDrive sync, a video uploads when you\'re on Wi-Fi (tap \"Waiting for Wi-Fi\" to upload now over mobile data), other devices show \"Still uploading\" until it\'s done, then download it when you tap play. Long press it for Keep offline, Save to Photos, Share or Remove. Choose Keep offline to store it on this device for good.'**
  String get helpNoteDetailVideoBody;

  /// No description provided for @notesAddVideoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add video'**
  String get notesAddVideoTooltip;

  /// No description provided for @notesVideoNeedsOneDrive.
  ///
  /// In en, this message translates to:
  /// **'Videos need OneDrive sync for now'**
  String get notesVideoNeedsOneDrive;

  /// No description provided for @notesVideoSensitiveBlocked.
  ///
  /// In en, this message translates to:
  /// **'Videos can\'t be added to notes with sensitive items yet'**
  String get notesVideoSensitiveBlocked;

  /// No description provided for @notesVideoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This video is over 2 GB and can\'t be added'**
  String get notesVideoTooLarge;

  /// No description provided for @notesVideoUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This video format isn\'t supported'**
  String get notesVideoUnsupported;

  /// No description provided for @notesVideoLargeTitle.
  ///
  /// In en, this message translates to:
  /// **'Large video'**
  String get notesVideoLargeTitle;

  /// No description provided for @notesVideoLargeBodyCloud.
  ///
  /// In en, this message translates to:
  /// **'This video is {size}. It uses that much OneDrive space.'**
  String notesVideoLargeBodyCloud(String size);

  /// No description provided for @notesVideoLargeBodyLocal.
  ///
  /// In en, this message translates to:
  /// **'This video is {size}. It uses that much space on this device.'**
  String notesVideoLargeBodyLocal(String size);

  /// No description provided for @notesVideoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get notesVideoAdd;

  /// No description provided for @notesVideoAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Some videos couldn\'t be added and were skipped.'**
  String get notesVideoAddFailed;

  /// No description provided for @notesVideoRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Remove 1 video from this note?} other{Remove {count} videos from this note?}}'**
  String notesVideoRemoveConfirm(int count);

  /// No description provided for @notesVideoRemoveConfirmRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get notesVideoRemoveConfirmRemove;

  /// No description provided for @notesVideoRemoveConfirmKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get notesVideoRemoveConfirmKeep;

  /// No description provided for @settingsVideos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get settingsVideos;

  /// No description provided for @settingsVideosUsage.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit}'**
  String settingsVideosUsage(String used, String limit);

  /// No description provided for @videoStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get videoStorageTitle;

  /// No description provided for @videoStorageDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get videoStorageDownloaded;

  /// No description provided for @videoStorageKeptOffline.
  ///
  /// In en, this message translates to:
  /// **'Kept offline'**
  String get videoStorageKeptOffline;

  /// No description provided for @videoStorageKeptSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 video · {size}} other{{count} videos · {size}}}'**
  String videoStorageKeptSummary(int count, String size);

  /// No description provided for @videoStorageMobileData.
  ///
  /// In en, this message translates to:
  /// **'Upload on mobile data'**
  String get videoStorageMobileData;

  /// No description provided for @videoStorageMobileDataHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise videos wait for Wi-Fi.'**
  String get videoStorageMobileDataHint;

  /// No description provided for @videoStorageClear.
  ///
  /// In en, this message translates to:
  /// **'Clear downloaded videos'**
  String get videoStorageClear;

  /// No description provided for @videoStorageClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {size} of downloaded videos from this device? Kept-offline videos stay. Others download again when you play them.'**
  String videoStorageClearConfirm(String size);

  /// No description provided for @videoStorageCleared.
  ///
  /// In en, this message translates to:
  /// **'Cleared {size}'**
  String videoStorageCleared(String size);

  /// No description provided for @videoStorageClearFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t clear downloaded videos'**
  String get videoStorageClearFailed;

  /// No description provided for @helpVideoStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get helpVideoStorageTitle;

  /// No description provided for @helpVideoStorageSummary.
  ///
  /// In en, this message translates to:
  /// **'See how much space downloaded videos use on this device and control how videos upload.'**
  String get helpVideoStorageSummary;

  /// No description provided for @helpVideoStorageDownloadedTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get helpVideoStorageDownloadedTitle;

  /// No description provided for @helpVideoStorageDownloadedBody.
  ///
  /// In en, this message translates to:
  /// **'Videos fetched to play on this device. The oldest-used are cleared automatically once they pass the limit.'**
  String get helpVideoStorageDownloadedBody;

  /// No description provided for @helpVideoStorageKeptOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Kept offline'**
  String get helpVideoStorageKeptOfflineTitle;

  /// No description provided for @helpVideoStorageKeptOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Videos you chose to keep on this device. They are never cleared and do not count toward the limit.'**
  String get helpVideoStorageKeptOfflineBody;

  /// No description provided for @helpVideoStorageMobileDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload on mobile data'**
  String get helpVideoStorageMobileDataTitle;

  /// No description provided for @helpVideoStorageMobileDataBody.
  ///
  /// In en, this message translates to:
  /// **'When on, videos upload and Keep offline downloads run on mobile data. When off, they wait for Wi-Fi.'**
  String get helpVideoStorageMobileDataBody;

  /// No description provided for @helpVideoStorageClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear downloaded videos'**
  String get helpVideoStorageClearTitle;

  /// No description provided for @helpVideoStorageClearBody.
  ///
  /// In en, this message translates to:
  /// **'Removes downloaded videos from this device. Kept-offline videos stay, and the others download again when you play them.'**
  String get helpVideoStorageClearBody;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarTitle;

  /// No description provided for @dashboardCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get dashboardCalendarTitle;

  /// No description provided for @dashboardCalendarDescription.
  ///
  /// In en, this message translates to:
  /// **'Events and reminders'**
  String get dashboardCalendarDescription;

  /// No description provided for @calendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarToday;

  /// No description provided for @calendarAddEvent.
  ///
  /// In en, this message translates to:
  /// **'Add event'**
  String get calendarAddEvent;

  /// No description provided for @calendarPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get calendarPreviousMonth;

  /// No description provided for @calendarNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get calendarNextMonth;

  /// No description provided for @calendarAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get calendarAllDay;

  /// No description provided for @calendarEmptyDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this day.'**
  String get calendarEmptyDay;

  /// No description provided for @calendarLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the calendar.'**
  String get calendarLoadFailed;

  /// No description provided for @calendarCloudApiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The calendar is available in Local and Cloud storage modes. Switch data mode in Settings to use it.'**
  String get calendarCloudApiUnavailable;

  /// No description provided for @calendarMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get calendarMarkDone;

  /// No description provided for @calendarSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get calendarSkip;

  /// No description provided for @calendarStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get calendarStatusDone;

  /// No description provided for @calendarStatusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get calendarStatusSkipped;

  /// No description provided for @calendarStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get calendarStatusCancelled;

  /// No description provided for @calendarRepeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get calendarRepeats;

  /// No description provided for @calendarOccurrenceDone.
  ///
  /// In en, this message translates to:
  /// **'Marked done'**
  String get calendarOccurrenceDone;

  /// No description provided for @calendarOccurrenceDoneFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not mark it done'**
  String get calendarOccurrenceDoneFailed;

  /// No description provided for @calendarOccurrenceDoneUndone.
  ///
  /// In en, this message translates to:
  /// **'Done mark removed'**
  String get calendarOccurrenceDoneUndone;

  /// No description provided for @calendarOccurrenceSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get calendarOccurrenceSkipped;

  /// No description provided for @calendarOccurrenceSkippedFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not skip it'**
  String get calendarOccurrenceSkippedFailed;

  /// No description provided for @calendarOccurrenceSkippedUndone.
  ///
  /// In en, this message translates to:
  /// **'Skip removed'**
  String get calendarOccurrenceSkippedUndone;

  /// No description provided for @calendarUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not undo'**
  String get calendarUndoFailed;

  /// No description provided for @calendarHolidays.
  ///
  /// In en, this message translates to:
  /// **'Holidays'**
  String get calendarHolidays;

  /// No description provided for @calendarHolidayDayOff.
  ///
  /// In en, this message translates to:
  /// **'Day off'**
  String get calendarHolidayDayOff;

  /// No description provided for @calendarHolidayWorkday.
  ///
  /// In en, this message translates to:
  /// **'Workday'**
  String get calendarHolidayWorkday;

  /// No description provided for @calendarHolidayHide.
  ///
  /// In en, this message translates to:
  /// **'Not a day off for me'**
  String get calendarHolidayHide;

  /// No description provided for @calendarHolidayHidden.
  ///
  /// In en, this message translates to:
  /// **'{name} hidden'**
  String calendarHolidayHidden(String name);

  /// No description provided for @calendarHolidayShown.
  ///
  /// In en, this message translates to:
  /// **'{name} shown again'**
  String calendarHolidayShown(String name);

  /// No description provided for @calendarHolidayHideFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t hide {name}'**
  String calendarHolidayHideFailed(String name);

  /// No description provided for @calendarHolidayShowFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t show {name} again'**
  String calendarHolidayShowFailed(String name);

  /// No description provided for @calendarHolidayUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo'**
  String get calendarHolidayUndoFailed;

  /// No description provided for @calendarEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get calendarEdit;

  /// No description provided for @calendarDeleteThis.
  ///
  /// In en, this message translates to:
  /// **'Delete this one'**
  String get calendarDeleteThis;

  /// No description provided for @calendarDeleteSeries.
  ///
  /// In en, this message translates to:
  /// **'Delete series'**
  String get calendarDeleteSeries;

  /// No description provided for @calendarSeriesDeleted.
  ///
  /// In en, this message translates to:
  /// **'Event deleted'**
  String get calendarSeriesDeleted;

  /// No description provided for @calendarSeriesDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the event'**
  String get calendarSeriesDeleteFailed;

  /// No description provided for @calendarSeriesDeleteUndone.
  ///
  /// In en, this message translates to:
  /// **'Event restored'**
  String get calendarSeriesDeleteUndone;

  /// No description provided for @calendarUnreadableEvent.
  ///
  /// In en, this message translates to:
  /// **'An event could not be read'**
  String get calendarUnreadableEvent;

  /// No description provided for @calendarUnreadableEventHint.
  ///
  /// In en, this message translates to:
  /// **'It may have been written by a newer version of the app.'**
  String get calendarUnreadableEventHint;

  /// No description provided for @calendarPermissionBanner.
  ///
  /// In en, this message translates to:
  /// **'Reminders are off because notification permission was declined. Turn it on in the system settings.'**
  String get calendarPermissionBanner;

  /// No description provided for @calendarNewEvent.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get calendarNewEvent;

  /// No description provided for @calendarEditEvent.
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get calendarEditEvent;

  /// No description provided for @calendarSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get calendarSave;

  /// No description provided for @calendarSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the event'**
  String get calendarSaveFailed;

  /// No description provided for @calendarTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get calendarTitleLabel;

  /// No description provided for @calendarTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a title.'**
  String get calendarTitleRequired;

  /// No description provided for @calendarStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get calendarStartLabel;

  /// No description provided for @calendarEndLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get calendarEndLabel;

  /// No description provided for @calendarPickDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get calendarPickDate;

  /// No description provided for @calendarPickTime.
  ///
  /// In en, this message translates to:
  /// **'Choose time'**
  String get calendarPickTime;

  /// No description provided for @calendarPickerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get calendarPickerDone;

  /// No description provided for @calendarEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The end is before the start.'**
  String get calendarEndBeforeStart;

  /// No description provided for @calendarNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get calendarNotesLabel;

  /// No description provided for @calendarRepeatLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get calendarRepeatLabel;

  /// No description provided for @calendarRepeatNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get calendarRepeatNone;

  /// No description provided for @calendarRepeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get calendarRepeatDaily;

  /// No description provided for @calendarRepeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get calendarRepeatWeekly;

  /// No description provided for @calendarRepeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get calendarRepeatMonthly;

  /// No description provided for @calendarRepeatYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get calendarRepeatYearly;

  /// No description provided for @calendarRepeatEndLabel.
  ///
  /// In en, this message translates to:
  /// **'End repeat'**
  String get calendarRepeatEndLabel;

  /// No description provided for @calendarRepeatEndNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get calendarRepeatEndNever;

  /// No description provided for @calendarRepeatEndOnDate.
  ///
  /// In en, this message translates to:
  /// **'On a date'**
  String get calendarRepeatEndOnDate;

  /// No description provided for @calendarRepeatEndAfter.
  ///
  /// In en, this message translates to:
  /// **'After a number of times'**
  String get calendarRepeatEndAfter;

  /// No description provided for @calendarRepeatCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get calendarRepeatCountLabel;

  /// No description provided for @calendarRepeatFewer.
  ///
  /// In en, this message translates to:
  /// **'Fewer times'**
  String get calendarRepeatFewer;

  /// No description provided for @calendarRepeatMore.
  ///
  /// In en, this message translates to:
  /// **'More times'**
  String get calendarRepeatMore;

  /// No description provided for @calendarRepeatClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get calendarRepeatClear;

  /// No description provided for @calendarRepeatReadOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'This repeat can\'t be changed here. Clear it to choose a new one.'**
  String get calendarRepeatReadOnlyHint;

  /// No description provided for @calendarDoesNotRepeat.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get calendarDoesNotRepeat;

  /// No description provided for @calendarRepeatCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom repeat'**
  String get calendarRepeatCustom;

  /// No description provided for @calendarRepeatLunar.
  ///
  /// In en, this message translates to:
  /// **'Lunar repeat'**
  String get calendarRepeatLunar;

  /// No description provided for @calendarListSeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get calendarListSeparator;

  /// No description provided for @calendarRepeatDailyText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every day} other{Every {n} days}}'**
  String calendarRepeatDailyText(int n);

  /// No description provided for @calendarRepeatWeeklyText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every week} other{Every {n} weeks}}'**
  String calendarRepeatWeeklyText(int n);

  /// No description provided for @calendarRepeatWeeklyOnText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every {days}} other{Every {n} weeks on {days}}}'**
  String calendarRepeatWeeklyOnText(int n, String days);

  /// No description provided for @calendarRepeatMonthlyText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every month} other{Every {n} months}}'**
  String calendarRepeatMonthlyText(int n);

  /// No description provided for @calendarRepeatMonthlyOnText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Monthly on day {days}} other{Every {n} months on day {days}}}'**
  String calendarRepeatMonthlyOnText(int n, String days);

  /// No description provided for @calendarRepeatYearlyText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every year} other{Every {n} years}}'**
  String calendarRepeatYearlyText(int n);

  /// No description provided for @calendarRepeatOnDate.
  ///
  /// In en, this message translates to:
  /// **'On {date}'**
  String calendarRepeatOnDate(String date);

  /// No description provided for @calendarRepeatOnLunarDate.
  ///
  /// In en, this message translates to:
  /// **'On 农历{date}'**
  String calendarRepeatOnLunarDate(String date);

  /// No description provided for @calendarRepeatLunarYearlyText.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Every year on 农历{date}} other{Every {n} years on 农历{date}}}'**
  String calendarRepeatLunarYearlyText(int n, String date);

  /// No description provided for @calendarRepeatTimes.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{once} other{{n} times}}'**
  String calendarRepeatTimes(int n);

  /// No description provided for @calendarRepeatUntil.
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String calendarRepeatUntil(String date);

  /// No description provided for @calendarRepeatWithLimit.
  ///
  /// In en, this message translates to:
  /// **'{rule}, {limit}'**
  String calendarRepeatWithLimit(String rule, String limit);

  /// No description provided for @calendarRemindersLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get calendarRemindersLabel;

  /// No description provided for @calendarNoReminders.
  ///
  /// In en, this message translates to:
  /// **'No reminders'**
  String get calendarNoReminders;

  /// No description provided for @calendarAddReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get calendarAddReminder;

  /// No description provided for @calendarRemoveReminder.
  ///
  /// In en, this message translates to:
  /// **'Remove reminder'**
  String get calendarRemoveReminder;

  /// No description provided for @calendarReminderAtStart.
  ///
  /// In en, this message translates to:
  /// **'At the start'**
  String get calendarReminderAtStart;

  /// No description provided for @calendarReminderMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 minute before} other{{n} minutes before}}'**
  String calendarReminderMinutes(int n);

  /// No description provided for @calendarReminderHours.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 hour before} other{{n} hours before}}'**
  String calendarReminderHours(int n);

  /// No description provided for @calendarReminderDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day before} other{{n} days before}}'**
  String calendarReminderDays(int n);

  /// No description provided for @calendarEditScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change which events?'**
  String get calendarEditScopeTitle;

  /// No description provided for @calendarEditThisOccurrence.
  ///
  /// In en, this message translates to:
  /// **'This occurrence'**
  String get calendarEditThisOccurrence;

  /// No description provided for @calendarEditAllOccurrences.
  ///
  /// In en, this message translates to:
  /// **'All occurrences'**
  String get calendarEditAllOccurrences;

  /// No description provided for @calendarFromSubsystem.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String calendarFromSubsystem(String name);

  /// No description provided for @calendarSubsystemDiabetes.
  ///
  /// In en, this message translates to:
  /// **'Diabetes'**
  String get calendarSubsystemDiabetes;

  /// No description provided for @calendarSubsystemDriverLicence.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence'**
  String get calendarSubsystemDriverLicence;

  /// No description provided for @calendarSubsystemAutomobile.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get calendarSubsystemAutomobile;

  /// No description provided for @calendarSubsystemInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get calendarSubsystemInsurance;

  /// No description provided for @calendarSubsystemScheduledService.
  ///
  /// In en, this message translates to:
  /// **'Car service'**
  String get calendarSubsystemScheduledService;

  /// No description provided for @calendarSubsystemContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get calendarSubsystemContacts;

  /// No description provided for @calendarOpenSource.
  ///
  /// In en, this message translates to:
  /// **'Open {source}'**
  String calendarOpenSource(String source);

  /// No description provided for @calendarLinkedChangeIn.
  ///
  /// In en, this message translates to:
  /// **'Change it in {source}'**
  String calendarLinkedChangeIn(String source);

  /// No description provided for @calendarOpenSourceGone.
  ///
  /// In en, this message translates to:
  /// **'It\'s no longer there'**
  String get calendarOpenSourceGone;

  /// No description provided for @helpCalendarEventLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked events'**
  String get helpCalendarEventLinkedTitle;

  /// No description provided for @helpCalendarEventLinkedBody.
  ///
  /// In en, this message translates to:
  /// **'An event kept on the calendar for a licence, vehicle, policy, service or birthday. Open goes to its source, where you change the title, date or repeat. You can change its reminders, Time Sensitive and notes here, and mark it done or skipped. It has no Delete: switch it off at the source.'**
  String get helpCalendarEventLinkedBody;

  /// No description provided for @helpCalendarEventEditLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked events'**
  String get helpCalendarEventEditLinkedTitle;

  /// No description provided for @helpCalendarEventEditLinkedBody.
  ///
  /// In en, this message translates to:
  /// **'The title, date and repeat of a linked event are set by its source and cannot be changed here. Reminders, Time Sensitive and notes can.'**
  String get helpCalendarEventEditLinkedBody;

  /// No description provided for @calendarDraftBanner.
  ///
  /// In en, this message translates to:
  /// **'Suggested event. Approve it to keep it and get its reminders.'**
  String get calendarDraftBanner;

  /// No description provided for @calendarApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get calendarApprove;

  /// No description provided for @calendarApproveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not approve the event'**
  String get calendarApproveFailed;

  /// No description provided for @calendarEventNotFound.
  ///
  /// In en, this message translates to:
  /// **'This event no longer exists.'**
  String get calendarEventNotFound;

  /// No description provided for @calendarEventNotFoundHint.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted.'**
  String get calendarEventNotFoundHint;

  /// No description provided for @calendarEventLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this event.'**
  String get calendarEventLoadFailed;

  /// No description provided for @calendarMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get calendarMoreActions;

  /// No description provided for @calendarDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get calendarDelete;

  /// No description provided for @calendarDeleteFollowing.
  ///
  /// In en, this message translates to:
  /// **'Delete this and following'**
  String get calendarDeleteFollowing;

  /// No description provided for @calendarOccurrenceDeleted.
  ///
  /// In en, this message translates to:
  /// **'Occurrence deleted'**
  String get calendarOccurrenceDeleted;

  /// No description provided for @calendarOccurrenceDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete this occurrence'**
  String get calendarOccurrenceDeleteFailed;

  /// No description provided for @calendarOccurrenceDeleteUndone.
  ///
  /// In en, this message translates to:
  /// **'Occurrence restored'**
  String get calendarOccurrenceDeleteUndone;

  /// No description provided for @calendarFollowingDeleted.
  ///
  /// In en, this message translates to:
  /// **'This and following deleted'**
  String get calendarFollowingDeleted;

  /// No description provided for @calendarFollowingDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete this and following'**
  String get calendarFollowingDeleteFailed;

  /// No description provided for @calendarFollowingDeleteUndone.
  ///
  /// In en, this message translates to:
  /// **'Following occurrences restored'**
  String get calendarFollowingDeleteUndone;

  /// No description provided for @calendarOccurrenceLabel.
  ///
  /// In en, this message translates to:
  /// **'This occurrence'**
  String get calendarOccurrenceLabel;

  /// No description provided for @helpCalendarEventTitle.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get helpCalendarEventTitle;

  /// No description provided for @helpCalendarEventSummary.
  ///
  /// In en, this message translates to:
  /// **'One event: when it is, how it repeats, its reminders and notes.'**
  String get helpCalendarEventSummary;

  /// No description provided for @helpCalendarEventEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get helpCalendarEventEditTitle;

  /// No description provided for @helpCalendarEventEditBody.
  ///
  /// In en, this message translates to:
  /// **'Opens the editor. For a repeating event you choose to change this occurrence or all of them.'**
  String get helpCalendarEventEditBody;

  /// No description provided for @helpCalendarEventDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Done and Skip'**
  String get helpCalendarEventDoneTitle;

  /// No description provided for @helpCalendarEventDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Mark the occurrence you opened as done or skipped. Its reminder stops. Undo is offered for a few seconds.'**
  String get helpCalendarEventDoneBody;

  /// No description provided for @helpCalendarEventApproveTitle.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get helpCalendarEventApproveTitle;

  /// No description provided for @helpCalendarEventApproveBody.
  ///
  /// In en, this message translates to:
  /// **'A suggested event has no reminders until you approve it.'**
  String get helpCalendarEventApproveBody;

  /// No description provided for @helpCalendarEventDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get helpCalendarEventDeleteTitle;

  /// No description provided for @helpCalendarEventDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete just this occurrence, this one and all after it, or the whole series. Undo is offered for a few seconds.'**
  String get helpCalendarEventDeleteBody;

  /// No description provided for @helpCalendarEventEditScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get helpCalendarEventEditScreenTitle;

  /// No description provided for @helpCalendarEventEditScreenSummary.
  ///
  /// In en, this message translates to:
  /// **'Set the title, time, repeat and reminders, then tap Save.'**
  String get helpCalendarEventEditScreenSummary;

  /// No description provided for @helpCalendarEventEditAllDayTitle.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get helpCalendarEventEditAllDayTitle;

  /// No description provided for @helpCalendarEventEditAllDayBody.
  ///
  /// In en, this message translates to:
  /// **'An all-day event has a date and no time. Its reminders count from 09:00 on the day.'**
  String get helpCalendarEventEditAllDayBody;

  /// No description provided for @helpCalendarEventEditTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Starts and ends'**
  String get helpCalendarEventEditTimeTitle;

  /// No description provided for @helpCalendarEventEditTimeBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the date or the time to change it. The end cannot be before the start. A one-off event stays at its real moment if you travel; a repeating one keeps its clock time.'**
  String get helpCalendarEventEditTimeBody;

  /// No description provided for @helpCalendarEventEditRepeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get helpCalendarEventEditRepeatTitle;

  /// No description provided for @helpCalendarEventEditRepeatBody.
  ///
  /// In en, this message translates to:
  /// **'Choose how often it repeats and when the repeat ends. A yearly repeat can follow the lunar date (农历) of the start day: a leap-month date falls in the normal month in other years, and day 30 falls on day 29 when that month is short. A repeat set elsewhere is shown as Custom or Lunar and can only be cleared.'**
  String get helpCalendarEventEditRepeatBody;

  /// No description provided for @helpCalendarEventEditRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get helpCalendarEventEditRemindersTitle;

  /// No description provided for @helpCalendarEventEditRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'Add or remove reminders. They ring on devices where Remind on this device is on.'**
  String get helpCalendarEventEditRemindersBody;

  /// No description provided for @calendarTimeSensitive.
  ///
  /// In en, this message translates to:
  /// **'Time Sensitive'**
  String get calendarTimeSensitive;

  /// No description provided for @calendarTimeSensitiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Breaks through Focus'**
  String get calendarTimeSensitiveSubtitle;

  /// No description provided for @helpCalendarEventEditTimeSensitiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Time Sensitive'**
  String get helpCalendarEventEditTimeSensitiveTitle;

  /// No description provided for @helpCalendarEventEditTimeSensitiveBody.
  ///
  /// In en, this message translates to:
  /// **'Lets this event\'s reminders break through Focus on iPhone. Off by default. It needs a reminder on this device, and applies to every occurrence.'**
  String get helpCalendarEventEditTimeSensitiveBody;

  /// No description provided for @calendarEventTitle.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get calendarEventTitle;

  /// No description provided for @helpCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get helpCalendarTitle;

  /// No description provided for @helpCalendarSummary.
  ///
  /// In en, this message translates to:
  /// **'Your events by month and by day. Pick a day to see what is planned.'**
  String get helpCalendarSummary;

  /// No description provided for @helpCalendarAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add event'**
  String get helpCalendarAddTitle;

  /// No description provided for @helpCalendarAddBody.
  ///
  /// In en, this message translates to:
  /// **'Creates a new event on the selected day.'**
  String get helpCalendarAddBody;

  /// No description provided for @helpCalendarMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'Month grid'**
  String get helpCalendarMonthTitle;

  /// No description provided for @helpCalendarMonthBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a day to see its events. A dot marks a day with events. Use the arrows to change month. With Show lunar calendar on (Settings), each day also shows its 农历 date, 节气 or festival.'**
  String get helpCalendarMonthBody;

  /// No description provided for @helpCalendarTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get helpCalendarTodayTitle;

  /// No description provided for @helpCalendarTodayBody.
  ///
  /// In en, this message translates to:
  /// **'Jumps back to today.'**
  String get helpCalendarTodayBody;

  /// No description provided for @helpCalendarSwipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Swipe an event'**
  String get helpCalendarSwipeTitle;

  /// No description provided for @helpCalendarSwipeBody.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to mark it done, left to skip it. Undo is offered for a few seconds.'**
  String get helpCalendarSwipeBody;

  /// No description provided for @helpCalendarHoldTitle.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold an event'**
  String get helpCalendarHoldTitle;

  /// No description provided for @helpCalendarHoldBody.
  ///
  /// In en, this message translates to:
  /// **'Opens a menu to edit the event, delete just this one, or delete the whole series.'**
  String get helpCalendarHoldBody;

  /// No description provided for @calendarOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get calendarOpenSettings;

  /// No description provided for @settingsCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get settingsCalendarTitle;

  /// No description provided for @settingsCalendarRemindOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Remind on this device'**
  String get settingsCalendarRemindOnDevice;

  /// No description provided for @settingsCalendarRemindOnDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show calendar reminders as notifications on this device. Set per device; not synced.'**
  String get settingsCalendarRemindOnDeviceSubtitle;

  /// No description provided for @settingsCalendarShowLunar.
  ///
  /// In en, this message translates to:
  /// **'Show lunar calendar'**
  String get settingsCalendarShowLunar;

  /// No description provided for @settingsCalendarShowLunarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'农历 dates, 节气 and festivals on the month grid. Synced across your devices.'**
  String get settingsCalendarShowLunarSubtitle;

  /// No description provided for @calendarRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get calendarRemindersTitle;

  /// No description provided for @calendarRemindersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reminders in the last 7 days'**
  String get calendarRemindersEmpty;

  /// No description provided for @calendarRemindersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load reminders.'**
  String get calendarRemindersLoadFailed;

  /// When a reminder fired; time is a short time, or a date and time when not today.
  ///
  /// In en, this message translates to:
  /// **'Fired {time}'**
  String calendarRemindersFiredAt(String time);

  /// No description provided for @dashboardRemindersTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get dashboardRemindersTooltip;

  /// No description provided for @helpCalendarRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get helpCalendarRemindersTitle;

  /// No description provided for @helpCalendarRemindersSummary.
  ///
  /// In en, this message translates to:
  /// **'Reminders that fired on this device in the last 7 days, newest first.'**
  String get helpCalendarRemindersSummary;

  /// No description provided for @helpCalendarRemindersOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'Open a reminder'**
  String get helpCalendarRemindersOpenTitle;

  /// No description provided for @helpCalendarRemindersOpenBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a row to open that occurrence of the event, where you can mark it done or skip it.'**
  String get helpCalendarRemindersOpenBody;

  /// No description provided for @helpCalendarRemindersBellTitle.
  ///
  /// In en, this message translates to:
  /// **'Bell on the home screen'**
  String get helpCalendarRemindersBellTitle;

  /// No description provided for @helpCalendarRemindersBellBody.
  ///
  /// In en, this message translates to:
  /// **'The bell shows how many reminders fired since you last opened this list, as does the app icon. Opening the list clears both. The bell is hidden when Remind on this device is off.'**
  String get helpCalendarRemindersBellBody;

  /// No description provided for @calendarHolidaysAdd.
  ///
  /// In en, this message translates to:
  /// **'Add country'**
  String get calendarHolidaysAdd;

  /// No description provided for @calendarHolidaysWholeCountry.
  ///
  /// In en, this message translates to:
  /// **'Whole country'**
  String get calendarHolidaysWholeCountry;

  /// No description provided for @calendarHolidaysUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String calendarHolidaysUpdated(String date);

  /// No description provided for @calendarHolidaysNotPublished.
  ///
  /// In en, this message translates to:
  /// **'{year} not published yet'**
  String calendarHolidaysNotPublished(int year);

  /// No description provided for @calendarHolidaysOffline.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load countries. Check your connection.'**
  String get calendarHolidaysOffline;

  /// No description provided for @calendarHolidaysRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String calendarHolidaysRemoved(String name);

  /// No description provided for @calendarHolidaysRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove {name}'**
  String calendarHolidaysRemoveFailed(String name);

  /// No description provided for @calendarHolidaysRestored.
  ///
  /// In en, this message translates to:
  /// **'{name} restored'**
  String calendarHolidaysRestored(String name);

  /// No description provided for @calendarHolidaysMine.
  ///
  /// In en, this message translates to:
  /// **'My holidays'**
  String get calendarHolidaysMine;

  /// No description provided for @calendarHolidaysSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get calendarHolidaysSearch;

  /// No description provided for @helpCalendarHolidaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Holidays'**
  String get helpCalendarHolidaysTitle;

  /// No description provided for @helpCalendarHolidaysSummary.
  ///
  /// In en, this message translates to:
  /// **'Choose which countries\' public holidays appear on the calendar. The list is shared across your devices.'**
  String get helpCalendarHolidaysSummary;

  /// No description provided for @helpCalendarHolidaysAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a country'**
  String get helpCalendarHolidaysAddTitle;

  /// No description provided for @helpCalendarHolidaysAddBody.
  ///
  /// In en, this message translates to:
  /// **'Pick a country, then a state or province if it has its own holidays, or Whole country. Each one gets its own colour on the calendar.'**
  String get helpCalendarHolidaysAddBody;

  /// No description provided for @helpCalendarHolidaysRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove a country'**
  String get helpCalendarHolidaysRemoveTitle;

  /// No description provided for @helpCalendarHolidaysRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Swipe a row sideways to remove it. Tap Undo straight away to bring it back with its colour and place in the list.'**
  String get helpCalendarHolidaysRemoveBody;

  /// No description provided for @helpCalendarHolidaysMineTitle.
  ///
  /// In en, this message translates to:
  /// **'My holidays'**
  String get helpCalendarHolidaysMineTitle;

  /// No description provided for @helpCalendarHolidaysMineBody.
  ///
  /// In en, this message translates to:
  /// **'Add your own days, such as birthdays or a company day off, and bring back holidays you hid.'**
  String get helpCalendarHolidaysMineBody;

  /// No description provided for @calendarMyHolidaysAdd.
  ///
  /// In en, this message translates to:
  /// **'Add holiday'**
  String get calendarMyHolidaysAdd;

  /// No description provided for @calendarMyHolidaysEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit holiday'**
  String get calendarMyHolidaysEdit;

  /// No description provided for @calendarMyHolidaysName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get calendarMyHolidaysName;

  /// No description provided for @calendarMyHolidaysOnce.
  ///
  /// In en, this message translates to:
  /// **'One-time'**
  String get calendarMyHolidaysOnce;

  /// No description provided for @calendarMyHolidaysYearly.
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get calendarMyHolidaysYearly;

  /// No description provided for @calendarMyHolidaysEveryYear.
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get calendarMyHolidaysEveryYear;

  /// No description provided for @calendarMyHolidaysStart.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get calendarMyHolidaysStart;

  /// No description provided for @calendarMyHolidaysEnd.
  ///
  /// In en, this message translates to:
  /// **'End date (optional)'**
  String get calendarMyHolidaysEnd;

  /// No description provided for @calendarMyHolidaysDayOff.
  ///
  /// In en, this message translates to:
  /// **'Day off'**
  String get calendarMyHolidaysDayOff;

  /// No description provided for @calendarMyHolidaysDeleted.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted'**
  String calendarMyHolidaysDeleted(String name);

  /// No description provided for @calendarMyHolidaysDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete {name}'**
  String calendarMyHolidaysDeleteFailed(String name);

  /// No description provided for @calendarMyHolidaysRestored.
  ///
  /// In en, this message translates to:
  /// **'{name} restored'**
  String calendarMyHolidaysRestored(String name);

  /// No description provided for @calendarMyHolidaysHiddenSection.
  ///
  /// In en, this message translates to:
  /// **'Hidden holidays'**
  String get calendarMyHolidaysHiddenSection;

  /// No description provided for @calendarMyHolidaysShowAgain.
  ///
  /// In en, this message translates to:
  /// **'Show again'**
  String get calendarMyHolidaysShowAgain;

  /// No description provided for @helpCalendarMyHolidaysTitle.
  ///
  /// In en, this message translates to:
  /// **'My holidays'**
  String get helpCalendarMyHolidaysTitle;

  /// No description provided for @helpCalendarMyHolidaysSummary.
  ///
  /// In en, this message translates to:
  /// **'Your own special days, and the downloaded holidays you chose to hide. Both are shared across your devices.'**
  String get helpCalendarMyHolidaysSummary;

  /// No description provided for @helpCalendarMyHolidaysAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a holiday'**
  String get helpCalendarMyHolidaysAddTitle;

  /// No description provided for @helpCalendarMyHolidaysAddBody.
  ///
  /// In en, this message translates to:
  /// **'Add a single day, a range of days, or a day that repeats every year. Choose whether it is a day off. Tap an entry to edit it, or swipe it sideways to delete it; Undo brings it back.'**
  String get helpCalendarMyHolidaysAddBody;

  /// No description provided for @helpCalendarMyHolidaysHiddenTitle.
  ///
  /// In en, this message translates to:
  /// **'Hidden holidays'**
  String get helpCalendarMyHolidaysHiddenTitle;

  /// No description provided for @helpCalendarMyHolidaysHiddenBody.
  ///
  /// In en, this message translates to:
  /// **'Holidays you hid from a day\'s details are listed here. Tap Show again to bring one back on the calendar.'**
  String get helpCalendarMyHolidaysHiddenBody;

  /// No description provided for @helpCalendarHolidaysMarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Holidays on the calendar'**
  String get helpCalendarHolidaysMarksTitle;

  /// No description provided for @helpCalendarHolidaysMarksBody.
  ///
  /// In en, this message translates to:
  /// **'An umbrella or sun mark is a day off and a briefcase mark is a make-up workday, in the country\'s colour. Several countries show as coloured dots. Open a day to see each holiday, and tap Hide on one that is wrong for you. The Holidays button chooses the countries.'**
  String get helpCalendarHolidaysMarksBody;

  /// No description provided for @calendarMyHolidaysSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the holiday'**
  String get calendarMyHolidaysSaveFailed;

  /// No description provided for @calendarLinkedLicenceExpiry.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence expires'**
  String get calendarLinkedLicenceExpiry;

  /// No description provided for @calendarLinkedRegistrationExpiry.
  ///
  /// In en, this message translates to:
  /// **'{vehicle} registration expires'**
  String calendarLinkedRegistrationExpiry(String vehicle);

  /// No description provided for @calendarLinkedInsuranceExpiry.
  ///
  /// In en, this message translates to:
  /// **'{vehicle} insurance expires'**
  String calendarLinkedInsuranceExpiry(String vehicle);

  /// No description provided for @calendarLinkedServiceDue.
  ///
  /// In en, this message translates to:
  /// **'{vehicle}: {service} due'**
  String calendarLinkedServiceDue(String vehicle, String service);

  /// No description provided for @calendarLinkedBirthday.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s birthday'**
  String calendarLinkedBirthday(String name);

  /// No description provided for @calendarLinkedTurnsAge.
  ///
  /// In en, this message translates to:
  /// **'turns {age}'**
  String calendarLinkedTurnsAge(int age);

  /// No description provided for @activityKindWalk.
  ///
  /// In en, this message translates to:
  /// **'Walk'**
  String get activityKindWalk;

  /// No description provided for @activityKindRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get activityKindRun;

  /// No description provided for @activityKindCycling.
  ///
  /// In en, this message translates to:
  /// **'Cycling'**
  String get activityKindCycling;

  /// No description provided for @activityKindSwim.
  ///
  /// In en, this message translates to:
  /// **'Swim'**
  String get activityKindSwim;

  /// No description provided for @activityKindGym.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get activityKindGym;

  /// No description provided for @activityKindYoga.
  ///
  /// In en, this message translates to:
  /// **'Yoga'**
  String get activityKindYoga;

  /// No description provided for @activityKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get activityKindOther;

  /// No description provided for @activityKindReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get activityKindReading;

  /// No description provided for @activityKindCoding.
  ///
  /// In en, this message translates to:
  /// **'Coding'**
  String get activityKindCoding;

  /// No description provided for @activityAreaHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get activityAreaHealth;

  /// No description provided for @activityAreaReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get activityAreaReading;

  /// No description provided for @activityAreaDevelopment.
  ///
  /// In en, this message translates to:
  /// **'Development'**
  String get activityAreaDevelopment;

  /// No description provided for @activityIntensityLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get activityIntensityLight;

  /// No description provided for @activityIntensityModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get activityIntensityModerate;

  /// No description provided for @activityIntensityVigorous.
  ///
  /// In en, this message translates to:
  /// **'Vigorous'**
  String get activityIntensityVigorous;

  /// No description provided for @activityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTitle;

  /// No description provided for @activityLogAction.
  ///
  /// In en, this message translates to:
  /// **'Log activity'**
  String get activityLogAction;

  /// No description provided for @activityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activities in this period.'**
  String get activityEmpty;

  /// No description provided for @activityFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get activityFilterAll;

  /// No description provided for @activityToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get activityToday;

  /// No description provided for @activityYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get activityYesterday;

  /// No description provided for @activityLoadEarlier.
  ///
  /// In en, this message translates to:
  /// **'Load earlier'**
  String get activityLoadEarlier;

  /// No description provided for @activityDeleted.
  ///
  /// In en, this message translates to:
  /// **'Activity deleted'**
  String get activityDeleted;

  /// No description provided for @activityDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the activity'**
  String get activityDeleteFailed;

  /// No description provided for @activityDeleteUndone.
  ///
  /// In en, this message translates to:
  /// **'Activity restored'**
  String get activityDeleteUndone;

  /// No description provided for @activityUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo'**
  String get activityUndoFailed;

  /// No description provided for @activityDraftLabel.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get activityDraftLabel;

  /// No description provided for @activityCloudApiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The activity log isn\'t available in Cloud API mode yet. Switch to Local or Cloud Storage in Settings to use it.'**
  String get activityCloudApiUnavailable;

  /// No description provided for @activityNotAvailableShort.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get activityNotAvailableShort;

  /// No description provided for @activityLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load activities.'**
  String get activityLoadFailed;

  /// No description provided for @activityMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String activityMinutes(int minutes);

  /// No description provided for @activityHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String activityHours(int hours);

  /// No description provided for @activityHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String activityHoursMinutes(int hours, int minutes);

  /// No description provided for @dashboardActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get dashboardActivityTitle;

  /// No description provided for @activityActiveToday.
  ///
  /// In en, this message translates to:
  /// **'Active today: {duration}'**
  String activityActiveToday(String duration);

  /// No description provided for @activityNoneToday.
  ///
  /// In en, this message translates to:
  /// **'No activity yet today'**
  String get activityNoneToday;

  /// No description provided for @helpActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get helpActivityTitle;

  /// No description provided for @helpActivitySummary.
  ///
  /// In en, this message translates to:
  /// **'A log of what you did: walks, workouts, reading and coding sessions, grouped by the day each one happened.'**
  String get helpActivitySummary;

  /// No description provided for @helpActivityAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Log an activity'**
  String get helpActivityAddTitle;

  /// No description provided for @helpActivityAddBody.
  ///
  /// In en, this message translates to:
  /// **'Adds a new entry: pick what you did, how long it took and when it ended. Tap an entry to change it.'**
  String get helpActivityAddBody;

  /// No description provided for @helpActivityFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter by area'**
  String get helpActivityFilterTitle;

  /// No description provided for @helpActivityFilterBody.
  ///
  /// In en, this message translates to:
  /// **'The chips at the top show only Health, Reading or Development entries. All shows everything.'**
  String get helpActivityFilterBody;

  /// No description provided for @helpActivityDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete an entry'**
  String get helpActivityDeleteTitle;

  /// No description provided for @helpActivityDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold an entry, or swipe it left, to delete it. Tap Undo in the message to bring it back.'**
  String get helpActivityDeleteBody;

  /// No description provided for @helpActivityEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Log activity'**
  String get helpActivityEditTitle;

  /// No description provided for @helpActivityEditSummary.
  ///
  /// In en, this message translates to:
  /// **'Record one activity: what you did, for how long and when.'**
  String get helpActivityEditSummary;

  /// No description provided for @helpActivityEditKindTitle.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get helpActivityEditKindTitle;

  /// No description provided for @helpActivityEditKindBody.
  ///
  /// In en, this message translates to:
  /// **'Choose what you did, such as Walk, Gym or Reading. The kind decides which other fields are offered.'**
  String get helpActivityEditKindBody;

  /// No description provided for @activityNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Log activity'**
  String get activityNewTitle;

  /// No description provided for @activityEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit activity'**
  String get activityEditTitle;

  /// No description provided for @activityKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get activityKindLabel;

  /// No description provided for @activityDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get activityDurationLabel;

  /// No description provided for @activityDurationCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get activityDurationCustom;

  /// No description provided for @activityEndedLabel.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get activityEndedLabel;

  /// No description provided for @activityEndedInFuture.
  ///
  /// In en, this message translates to:
  /// **'The end time can\'t be in the future.'**
  String get activityEndedInFuture;

  /// No description provided for @activityIntensityLabel.
  ///
  /// In en, this message translates to:
  /// **'Intensity'**
  String get activityIntensityLabel;

  /// No description provided for @activityDistanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get activityDistanceLabel;

  /// No description provided for @activityLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Linked note'**
  String get activityLinkLabel;

  /// No description provided for @activityLinkNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get activityLinkNone;

  /// No description provided for @activityLinkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Note removed'**
  String get activityLinkRemoved;

  /// No description provided for @activityLinkClear.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get activityLinkClear;

  /// No description provided for @activityNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get activityNotesLabel;

  /// No description provided for @activitySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get activitySave;

  /// No description provided for @activityDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete activity'**
  String get activityDelete;

  /// No description provided for @activityUnknownKind.
  ///
  /// In en, this message translates to:
  /// **'Unknown kind'**
  String get activityUnknownKind;

  /// No description provided for @helpActivityEditDurationTitle.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get helpActivityEditDurationTitle;

  /// No description provided for @helpActivityEditDurationBody.
  ///
  /// In en, this message translates to:
  /// **'Tap 15, 30, 45 or 60 minutes, or Custom to type any length up to 24 hours. Save is available once a kind and a duration are set.'**
  String get helpActivityEditDurationBody;

  /// No description provided for @helpActivityEditEndedTitle.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get helpActivityEditEndedTitle;

  /// No description provided for @helpActivityEditEndedBody.
  ///
  /// In en, this message translates to:
  /// **'When you finished. It starts at now; the start time is worked out as the end time minus the duration. It can\'t be in the future.'**
  String get helpActivityEditEndedBody;

  /// No description provided for @helpActivityEditLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked note'**
  String get helpActivityEditLinkTitle;

  /// No description provided for @helpActivityEditLinkBody.
  ///
  /// In en, this message translates to:
  /// **'Link a note, such as the book you read or the project you worked on. If that note is deleted later, the entry shows Note removed and keeps the link.'**
  String get helpActivityEditLinkBody;

  /// No description provided for @activityDurationMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get activityDurationMinutes;

  /// No description provided for @activitySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the activity'**
  String get activitySaveFailed;

  /// No description provided for @activityPlannedLabel.
  ///
  /// In en, this message translates to:
  /// **'Planned session'**
  String get activityPlannedLabel;

  /// No description provided for @activityPlannedNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get activityPlannedNone;

  /// No description provided for @activityPlannedMarkFailed.
  ///
  /// In en, this message translates to:
  /// **'Saved, but the calendar session couldn\'t be marked done'**
  String get activityPlannedMarkFailed;

  /// No description provided for @activityLoggedLine.
  ///
  /// In en, this message translates to:
  /// **'Logged: {summary}'**
  String activityLoggedLine(String summary);

  /// No description provided for @helpActivityEditPlannedTitle.
  ///
  /// In en, this message translates to:
  /// **'Planned session'**
  String get helpActivityEditPlannedTitle;

  /// No description provided for @helpActivityEditPlannedBody.
  ///
  /// In en, this message translates to:
  /// **'Pick the calendar session this was, from yesterday until 12 hours from now. The start moves to the session\'s time and saving marks the session done. Removing the link later doesn\'t undo that.'**
  String get helpActivityEditPlannedBody;

  /// No description provided for @helpCalendarEventLoggedTitle.
  ///
  /// In en, this message translates to:
  /// **'Logged'**
  String get helpCalendarEventLoggedTitle;

  /// No description provided for @helpCalendarEventLoggedBody.
  ///
  /// In en, this message translates to:
  /// **'Shows the activity logged for this session. Tap it to open the activity.'**
  String get helpCalendarEventLoggedBody;

  /// No description provided for @glucoseTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose'**
  String get glucoseTitle;

  /// No description provided for @glucoseLogAction.
  ///
  /// In en, this message translates to:
  /// **'Log a reading'**
  String get glucoseLogAction;

  /// No description provided for @glucoseImportNow.
  ///
  /// In en, this message translates to:
  /// **'Import now'**
  String get glucoseImportNow;

  /// No description provided for @glucoseImportFromHealth.
  ///
  /// In en, this message translates to:
  /// **'Import from Apple Health'**
  String get glucoseImportFromHealth;

  /// No description provided for @glucoseEmpty.
  ///
  /// In en, this message translates to:
  /// **'No readings in the last 90 days.'**
  String get glucoseEmpty;

  /// No description provided for @glucoseToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get glucoseToday;

  /// No description provided for @glucoseYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get glucoseYesterday;

  /// No description provided for @glucoseDeleted.
  ///
  /// In en, this message translates to:
  /// **'Reading deleted'**
  String get glucoseDeleted;

  /// No description provided for @glucoseDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the reading'**
  String get glucoseDeleteFailed;

  /// No description provided for @glucoseDeleteUndone.
  ///
  /// In en, this message translates to:
  /// **'Reading restored'**
  String get glucoseDeleteUndone;

  /// No description provided for @glucoseUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo'**
  String get glucoseUndoFailed;

  /// No description provided for @glucoseCloudApiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The glucose log isn\'t available in Cloud API mode yet. Switch to Local or Cloud Storage in Settings to use it.'**
  String get glucoseCloudApiUnavailable;

  /// No description provided for @glucoseLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load readings.'**
  String get glucoseLoadFailed;

  /// No description provided for @glucoseSetRange.
  ///
  /// In en, this message translates to:
  /// **'Set your target range'**
  String get glucoseSetRange;

  /// No description provided for @glucoseTargetRange.
  ///
  /// In en, this message translates to:
  /// **'Target {low}–{high} {unit}'**
  String glucoseTargetRange(String low, String high, String unit);

  /// No description provided for @glucoseNothingFound.
  ///
  /// In en, this message translates to:
  /// **'No readings found. If you use a meter app, check Health → Sharing → Apps → Hmm.'**
  String get glucoseNothingFound;

  /// No description provided for @glucoseImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 reading} other{Imported {count} readings}}'**
  String glucoseImported(int count);

  /// No description provided for @glucoseImportBusy.
  ///
  /// In en, this message translates to:
  /// **'Sync in progress. Try again in a moment.'**
  String get glucoseImportBusy;

  /// No description provided for @glucoseImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t import readings.'**
  String get glucoseImportFailed;

  /// No description provided for @glucoseImportWaitingForSync.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the first sync. Try again in a moment.'**
  String get glucoseImportWaitingForSync;

  /// No description provided for @glucoseContextFasting.
  ///
  /// In en, this message translates to:
  /// **'Fasting'**
  String get glucoseContextFasting;

  /// No description provided for @glucoseContextBeforeMeal.
  ///
  /// In en, this message translates to:
  /// **'Before meal'**
  String get glucoseContextBeforeMeal;

  /// No description provided for @glucoseContextAfterMeal.
  ///
  /// In en, this message translates to:
  /// **'After meal'**
  String get glucoseContextAfterMeal;

  /// No description provided for @glucoseContextBedtime.
  ///
  /// In en, this message translates to:
  /// **'Bedtime'**
  String get glucoseContextBedtime;

  /// No description provided for @glucoseContextOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get glucoseContextOther;

  /// No description provided for @glucoseBandBelow.
  ///
  /// In en, this message translates to:
  /// **'Below'**
  String get glucoseBandBelow;

  /// No description provided for @glucoseBandIn.
  ///
  /// In en, this message translates to:
  /// **'In range'**
  String get glucoseBandIn;

  /// No description provided for @glucoseBandAbove.
  ///
  /// In en, this message translates to:
  /// **'Above'**
  String get glucoseBandAbove;

  /// No description provided for @glucoseFromHealth.
  ///
  /// In en, this message translates to:
  /// **'From Apple Health'**
  String get glucoseFromHealth;

  /// No description provided for @glucoseTyped.
  ///
  /// In en, this message translates to:
  /// **'Typed'**
  String get glucoseTyped;

  /// No description provided for @glucoseNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose {value}'**
  String glucoseNoteTitle(String value);

  /// No description provided for @helpGlucoseTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose'**
  String get helpGlucoseTitle;

  /// No description provided for @helpGlucoseSummary.
  ///
  /// In en, this message translates to:
  /// **'Your blood glucose readings, grouped by the day each was taken. Readings can be typed in or imported from Apple Health.'**
  String get helpGlucoseSummary;

  /// No description provided for @helpGlucoseAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Log a reading'**
  String get helpGlucoseAddTitle;

  /// No description provided for @helpGlucoseAddBody.
  ///
  /// In en, this message translates to:
  /// **'Adds a reading by hand: the value, the time and an optional tag. Tap a reading to change it.'**
  String get helpGlucoseAddBody;

  /// No description provided for @helpGlucoseImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import now'**
  String get helpGlucoseImportTitle;

  /// No description provided for @helpGlucoseImportBody.
  ///
  /// In en, this message translates to:
  /// **'On iPhone, copies new blood glucose readings from Apple Health. Readings you deleted stay deleted. A reading you already typed in here (same value within 5 minutes) isn\'t added again. Sync your meter\'s app regularly: readings that reach Apple Health more than 30 days late aren\'t imported.'**
  String get helpGlucoseImportBody;

  /// No description provided for @helpGlucoseRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Target range'**
  String get helpGlucoseRangeTitle;

  /// No description provided for @helpGlucoseRangeBody.
  ///
  /// In en, this message translates to:
  /// **'Set your own low and high so each reading shows whether it is below, in or above your range. Hmm suggests no range.'**
  String get helpGlucoseRangeBody;

  /// No description provided for @helpGlucoseDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete a reading'**
  String get helpGlucoseDeleteTitle;

  /// No description provided for @helpGlucoseDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold a reading, or swipe it left, to delete it. Tap Undo in the message to bring it back.'**
  String get helpGlucoseDeleteBody;

  /// No description provided for @glucoseNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Log a reading'**
  String get glucoseNewTitle;

  /// No description provided for @glucoseEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get glucoseEditTitle;

  /// No description provided for @glucoseSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get glucoseSave;

  /// No description provided for @glucoseSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the reading.'**
  String get glucoseSaveFailed;

  /// No description provided for @glucoseValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Glucose'**
  String get glucoseValueLabel;

  /// No description provided for @glucoseValueOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a value from {min} to {max} {unit}.'**
  String glucoseValueOutOfRange(String min, String max, String unit);

  /// No description provided for @glucoseTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get glucoseTimeLabel;

  /// No description provided for @glucoseTagLabel.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get glucoseTagLabel;

  /// No description provided for @glucoseTagClear.
  ///
  /// In en, this message translates to:
  /// **'Clear tag'**
  String get glucoseTagClear;

  /// No description provided for @glucoseNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get glucoseNotesLabel;

  /// No description provided for @glucoseFromHealthSource.
  ///
  /// In en, this message translates to:
  /// **'From Apple Health · {source}'**
  String glucoseFromHealthSource(String source);

  /// No description provided for @glucoseRangeLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get glucoseRangeLow;

  /// No description provided for @glucoseRangeHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get glucoseRangeHigh;

  /// No description provided for @glucoseRangeSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get glucoseRangeSave;

  /// No description provided for @glucoseRangeSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the target range.'**
  String get glucoseRangeSaveFailed;

  /// No description provided for @glucoseRangeOrderError.
  ///
  /// In en, this message translates to:
  /// **'Low must be below high.'**
  String get glucoseRangeOrderError;

  /// No description provided for @glucoseRangeClear.
  ///
  /// In en, this message translates to:
  /// **'Clear target range'**
  String get glucoseRangeClear;

  /// No description provided for @glucoseDisplayUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Display unit'**
  String get glucoseDisplayUnitLabel;

  /// No description provided for @glucoseImportOnDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Import from Apple Health on this device'**
  String get glucoseImportOnDeviceLabel;

  /// No description provided for @glucoseSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Target range and units'**
  String get glucoseSettingsSubtitle;

  /// No description provided for @helpGlucoseEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose reading'**
  String get helpGlucoseEditTitle;

  /// No description provided for @helpGlucoseEditSummary.
  ///
  /// In en, this message translates to:
  /// **'Type a reading, or change the tag and notes of one you already have. A reading imported from Apple Health keeps its value and time.'**
  String get helpGlucoseEditSummary;

  /// No description provided for @helpGlucoseEditValueTitle.
  ///
  /// In en, this message translates to:
  /// **'Value and unit'**
  String get helpGlucoseEditValueTitle;

  /// No description provided for @helpGlucoseEditValueBody.
  ///
  /// In en, this message translates to:
  /// **'The reading is stored in the unit you type it in. Values from 20 to 600 mg/dL (1.1 to 33.3 mmol/L) are accepted.'**
  String get helpGlucoseEditValueBody;

  /// No description provided for @helpGlucoseEditTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get helpGlucoseEditTimeTitle;

  /// No description provided for @helpGlucoseEditTimeBody.
  ///
  /// In en, this message translates to:
  /// **'When the reading was taken. It starts at the current time.'**
  String get helpGlucoseEditTimeBody;

  /// No description provided for @helpGlucoseEditTagTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get helpGlucoseEditTagTitle;

  /// No description provided for @helpGlucoseEditTagBody.
  ///
  /// In en, this message translates to:
  /// **'Optionally say when you measured: fasting, before or after a meal, bedtime or other. Tap the chosen tag again to clear it. Each tag has its own colour, shown as a strip beside the reading in the list.'**
  String get helpGlucoseEditTagBody;

  /// No description provided for @helpGlucoseRangeSummary.
  ///
  /// In en, this message translates to:
  /// **'Your own target range, the unit readings are shown in, and, on iPhone, whether this device imports from Apple Health.'**
  String get helpGlucoseRangeSummary;

  /// No description provided for @helpGlucoseRangeLowHighTitle.
  ///
  /// In en, this message translates to:
  /// **'Low and high'**
  String get helpGlucoseRangeLowHighTitle;

  /// No description provided for @helpGlucoseRangeLowHighBody.
  ///
  /// In en, this message translates to:
  /// **'Both ends count as in range. Low must be below high. The unit under the fields is the one they are read in. Hmm suggests no range.'**
  String get helpGlucoseRangeLowHighBody;

  /// No description provided for @helpGlucoseRangeUnitTitle.
  ///
  /// In en, this message translates to:
  /// **'Display unit'**
  String get helpGlucoseRangeUnitTitle;

  /// No description provided for @helpGlucoseRangeUnitBody.
  ///
  /// In en, this message translates to:
  /// **'mg/dL or mmol/L. Readings are shown in this unit. The choice syncs to your other devices.'**
  String get helpGlucoseRangeUnitBody;

  /// No description provided for @helpGlucoseRangeImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import on this device'**
  String get helpGlucoseRangeImportTitle;

  /// No description provided for @helpGlucoseRangeImportBody.
  ///
  /// In en, this message translates to:
  /// **'Turns the automatic Apple Health import on or off for this device only.'**
  String get helpGlucoseRangeImportBody;

  /// No description provided for @glucoseTileLast.
  ///
  /// In en, this message translates to:
  /// **'Last: {value} · {when}'**
  String glucoseTileLast(String value, String when);

  /// No description provided for @glucoseTileNone.
  ///
  /// In en, this message translates to:
  /// **'No readings yet'**
  String get glucoseTileNone;

  /// No description provided for @settingsHomeScreen.
  ///
  /// In en, this message translates to:
  /// **'Home screen'**
  String get settingsHomeScreen;

  /// No description provided for @settingsHomeScreenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose which tiles show on the home screen'**
  String get settingsHomeScreenSubtitle;

  /// No description provided for @homeScreenSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Hidden features stay reachable by typing / in the home search. These choices are the same on all your devices.'**
  String get homeScreenSettingsHint;

  /// No description provided for @homeScreenSettingsLastVisible.
  ///
  /// In en, this message translates to:
  /// **'At least one tile must stay visible.'**
  String get homeScreenSettingsLastVisible;

  /// No description provided for @helpHomeScreenSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Home screen'**
  String get helpHomeScreenSettingsTitle;

  /// No description provided for @helpHomeScreenSettingsSummary.
  ///
  /// In en, this message translates to:
  /// **'Choose which tiles appear on the home screen. The choice is shared across your devices.'**
  String get helpHomeScreenSettingsSummary;

  /// No description provided for @helpHomeScreenSettingsSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Tile switch'**
  String get helpHomeScreenSettingsSwitchTitle;

  /// No description provided for @helpHomeScreenSettingsSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'Turn a tile off to hide it from the home screen, or on to show it again. Hidden features can still be opened from the home search by typing /.'**
  String get helpHomeScreenSettingsSwitchBody;

  /// No description provided for @helpHomeScreenSettingsLastTitle.
  ///
  /// In en, this message translates to:
  /// **'The last tile'**
  String get helpHomeScreenSettingsLastTitle;

  /// No description provided for @helpHomeScreenSettingsLastBody.
  ///
  /// In en, this message translates to:
  /// **'The only visible tile cannot be turned off, so the home screen is never empty.'**
  String get helpHomeScreenSettingsLastBody;

  /// No description provided for @hmmSignInSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Hmm to use {feature}'**
  String hmmSignInSheetTitle(String feature);

  /// No description provided for @hmmSignInSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Your data stays on this device. Signing in only unlocks this feature.'**
  String get hmmSignInSheetBody;

  /// No description provided for @hmmSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get hmmSignInAction;

  /// No description provided for @hmmFeatureReceiptScan.
  ///
  /// In en, this message translates to:
  /// **'Cloud AI receipt scan'**
  String get hmmFeatureReceiptScan;

  /// No description provided for @hmmFeatureAddressLookup.
  ///
  /// In en, this message translates to:
  /// **'address lookup'**
  String get hmmFeatureAddressLookup;

  /// No description provided for @hmmFeatureExchangeRates.
  ///
  /// In en, this message translates to:
  /// **'exchange rates'**
  String get hmmFeatureExchangeRates;

  /// No description provided for @hmmFeatureCloud.
  ///
  /// In en, this message translates to:
  /// **'Hmm cloud'**
  String get hmmFeatureCloud;

  /// No description provided for @gasLogRatesNeedSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Hmm to convert currencies'**
  String get gasLogRatesNeedSignIn;

  /// No description provided for @settingsHmmAccount.
  ///
  /// In en, this message translates to:
  /// **'Hmm account'**
  String get settingsHmmAccount;

  /// No description provided for @settingsHmmSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String settingsHmmSignedInAs(String email);

  /// No description provided for @settingsHmmNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not signed in. Only needed for Hmm cloud and server features.'**
  String get settingsHmmNotSignedIn;

  /// No description provided for @settingsHmmSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsHmmSignOut;

  /// No description provided for @settingsHmmSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out of Hmm. Your data stays on this device.'**
  String get settingsHmmSignedOut;

  /// No description provided for @settingsHmmSignOutFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign out. Try again.'**
  String get settingsHmmSignOutFailed;

  /// No description provided for @settingsHmmSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session for {email} expired. Sign in again to keep using your Hmm account.'**
  String settingsHmmSessionExpired(String email);

  /// No description provided for @hmmSessionExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Hmm session expired'**
  String get hmmSessionExpiredTitle;

  /// No description provided for @hmmSessionExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to keep using your Hmm account. Your data on this device is safe.'**
  String get hmmSessionExpiredBody;

  /// No description provided for @hmmSessionExpiredDismiss.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get hmmSessionExpiredDismiss;

  /// No description provided for @onboardingHmmCloudFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t finish setting up. Try again.'**
  String get onboardingHmmCloudFailed;

  /// No description provided for @loginOtherAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Different Hmm account'**
  String get loginOtherAccountTitle;

  /// No description provided for @loginOtherAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This device\'s data belongs to {account}. Sign in as that account, or keep this device\'s data local.'**
  String loginOtherAccountBody(String account);

  /// No description provided for @loginOtherAccountSignInAs.
  ///
  /// In en, this message translates to:
  /// **'Sign in as that account'**
  String get loginOtherAccountSignInAs;

  /// No description provided for @loginOtherAccountKeepLocal.
  ///
  /// In en, this message translates to:
  /// **'Keep data local'**
  String get loginOtherAccountKeepLocal;

  /// No description provided for @settingsProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get settingsProfile;

  /// No description provided for @settingsProfileCreate.
  ///
  /// In en, this message translates to:
  /// **'Create my card'**
  String get settingsProfileCreate;

  /// No description provided for @settingsAiProviders.
  ///
  /// In en, this message translates to:
  /// **'AI providers'**
  String get settingsAiProviders;

  /// No description provided for @settingsAiProvidersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your own AI account'**
  String get settingsAiProvidersSubtitle;

  /// No description provided for @aiProvidersTitle.
  ///
  /// In en, this message translates to:
  /// **'AI providers'**
  String get aiProvidersTitle;

  /// No description provided for @aiProvidersDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get aiProvidersDefault;

  /// No description provided for @aiProvidersKeySaved.
  ///
  /// In en, this message translates to:
  /// **'Key ✓'**
  String get aiProvidersKeySaved;

  /// No description provided for @aiProvidersKeyNeeded.
  ///
  /// In en, this message translates to:
  /// **'Key needed on this device'**
  String get aiProvidersKeyNeeded;

  /// No description provided for @aiProvidersNoKeyNeeded.
  ///
  /// In en, this message translates to:
  /// **'No key needed'**
  String get aiProvidersNoKeyNeeded;

  /// No description provided for @aiProvidersAdd.
  ///
  /// In en, this message translates to:
  /// **'Add provider'**
  String get aiProvidersAdd;

  /// No description provided for @aiProvidersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No AI providers yet. Add one to use your own AI account.'**
  String get aiProvidersEmpty;

  /// No description provided for @aiProvidersUseForReceipts.
  ///
  /// In en, this message translates to:
  /// **'Provider for receipts'**
  String get aiProvidersUseForReceipts;

  /// No description provided for @aiProvidersRouteDefault.
  ///
  /// In en, this message translates to:
  /// **'Default provider'**
  String get aiProvidersRouteDefault;

  /// No description provided for @aiEditTitleNew.
  ///
  /// In en, this message translates to:
  /// **'Add provider'**
  String get aiEditTitleNew;

  /// No description provided for @aiEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit provider'**
  String get aiEditTitle;

  /// No description provided for @aiEditKind.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get aiEditKind;

  /// No description provided for @aiKindCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom (OpenAI-compatible)'**
  String get aiKindCustom;

  /// No description provided for @aiEditLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get aiEditLabel;

  /// No description provided for @aiEditBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'Base URL'**
  String get aiEditBaseUrl;

  /// No description provided for @aiEditModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get aiEditModel;

  /// No description provided for @aiEditFetchModels.
  ///
  /// In en, this message translates to:
  /// **'Fetch models'**
  String get aiEditFetchModels;

  /// No description provided for @aiEditFetchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the model list. Type the model name instead.'**
  String get aiEditFetchFailed;

  /// No description provided for @aiEditKey.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get aiEditKey;

  /// No description provided for @aiEditKeySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get aiEditKeySaved;

  /// No description provided for @aiEditKeyPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get aiEditKeyPaste;

  /// No description provided for @aiEditRemoveKey.
  ///
  /// In en, this message translates to:
  /// **'Remove key'**
  String get aiEditRemoveKey;

  /// No description provided for @aiEditVision.
  ///
  /// In en, this message translates to:
  /// **'Reads images'**
  String get aiEditVision;

  /// No description provided for @aiEditStructured.
  ///
  /// In en, this message translates to:
  /// **'Structured replies'**
  String get aiEditStructured;

  /// No description provided for @aiEditStructNative.
  ///
  /// In en, this message translates to:
  /// **'Native (JSON schema)'**
  String get aiEditStructNative;

  /// No description provided for @aiEditStructJsonMode.
  ///
  /// In en, this message translates to:
  /// **'JSON mode'**
  String get aiEditStructJsonMode;

  /// No description provided for @aiEditStructNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get aiEditStructNone;

  /// No description provided for @aiEditStreaming.
  ///
  /// In en, this message translates to:
  /// **'Streams replies'**
  String get aiEditStreaming;

  /// No description provided for @aiEditRemoveKeyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove the saved key for {label} from this device?'**
  String aiEditRemoveKeyConfirm(Object label);

  /// No description provided for @aiEditPdf.
  ///
  /// In en, this message translates to:
  /// **'Reads PDF files'**
  String get aiEditPdf;

  /// No description provided for @aiEditMakeDefault.
  ///
  /// In en, this message translates to:
  /// **'Use as default'**
  String get aiEditMakeDefault;

  /// No description provided for @aiEditTest.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get aiEditTest;

  /// No description provided for @aiEditTestOk.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get aiEditTestOk;

  /// No description provided for @aiEditDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {label}? Its key on this device is removed too.'**
  String aiEditDeleteConfirm(String label);

  /// No description provided for @llmProviderGeneric.
  ///
  /// In en, this message translates to:
  /// **'AI provider'**
  String get llmProviderGeneric;

  /// No description provided for @llmCapVision.
  ///
  /// In en, this message translates to:
  /// **'images'**
  String get llmCapVision;

  /// No description provided for @llmCapPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF files'**
  String get llmCapPdf;

  /// No description provided for @llmCapStreaming.
  ///
  /// In en, this message translates to:
  /// **'streaming replies'**
  String get llmCapStreaming;

  /// No description provided for @llmCapStructured.
  ///
  /// In en, this message translates to:
  /// **'structured replies'**
  String get llmCapStructured;

  /// No description provided for @llmCapTools.
  ///
  /// In en, this message translates to:
  /// **'tools'**
  String get llmCapTools;

  /// No description provided for @llmConsentMessage.
  ///
  /// In en, this message translates to:
  /// **'Content you send goes to {label} at {host}. Sensitive notes are never sent. Continue?'**
  String llmConsentMessage(String label, String host);

  /// No description provided for @llmConsentContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get llmConsentContinue;

  /// No description provided for @llmErrKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'{label}: no key on this device — add it in Settings → AI providers.'**
  String llmErrKeyMissing(Object label);

  /// No description provided for @llmErrInvalidKey.
  ///
  /// In en, this message translates to:
  /// **'{label}: the key was rejected — check it in Settings → AI providers.'**
  String llmErrInvalidKey(Object label);

  /// No description provided for @llmErrRateLimited.
  ///
  /// In en, this message translates to:
  /// **'{label}: too many requests right now. Try again in a moment.'**
  String llmErrRateLimited(Object label);

  /// No description provided for @llmErrQuota.
  ///
  /// In en, this message translates to:
  /// **'{label}: the account is out of credit or over its limit.'**
  String llmErrQuota(Object label);

  /// No description provided for @llmErrUnreachable.
  ///
  /// In en, this message translates to:
  /// **'{label}: couldn\'t reach the provider. Check the address and your connection.'**
  String llmErrUnreachable(Object label);

  /// No description provided for @llmErrTimeout.
  ///
  /// In en, this message translates to:
  /// **'{label}: the provider took too long to answer.'**
  String llmErrTimeout(Object label);

  /// No description provided for @llmErrRefused.
  ///
  /// In en, this message translates to:
  /// **'{label}: the provider declined this request.'**
  String llmErrRefused(Object label);

  /// No description provided for @llmErrUnsupported.
  ///
  /// In en, this message translates to:
  /// **'{label}: this provider can\'t handle {capability}.'**
  String llmErrUnsupported(Object capability, Object label);

  /// No description provided for @llmErrBadResponse.
  ///
  /// In en, this message translates to:
  /// **'{label}: the provider\'s reply couldn\'t be understood.'**
  String llmErrBadResponse(Object label);

  /// No description provided for @llmErrSensitive.
  ///
  /// In en, this message translates to:
  /// **'{label}: sensitive notes are never sent to an AI provider.'**
  String llmErrSensitive(Object label);

  /// No description provided for @llmErrConsent.
  ///
  /// In en, this message translates to:
  /// **'{label}: sending to this provider hasn\'t been approved on this device.'**
  String llmErrConsent(Object label);

  /// No description provided for @llmErrCancelled.
  ///
  /// In en, this message translates to:
  /// **'{label}: cancelled.'**
  String llmErrCancelled(Object label);

  /// No description provided for @llmErrNotFound.
  ///
  /// In en, this message translates to:
  /// **'{label}: not found — check the address or model.'**
  String llmErrNotFound(Object label);

  /// No description provided for @llmErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'{label}: the file is too large for this provider.'**
  String llmErrTooLarge(Object label);

  /// No description provided for @helpAiProvidersTitle.
  ///
  /// In en, this message translates to:
  /// **'AI providers'**
  String get helpAiProvidersTitle;

  /// No description provided for @helpAiProvidersSummary.
  ///
  /// In en, this message translates to:
  /// **'Connect your own AI account. Keys stay on this device and are never synced.'**
  String get helpAiProvidersSummary;

  /// No description provided for @helpAiProvidersAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add provider'**
  String get helpAiProvidersAddTitle;

  /// No description provided for @helpAiProvidersAddBody.
  ///
  /// In en, this message translates to:
  /// **'Pick a provider, give it a name, choose a model and paste your API key. Use Custom for a model you host yourself.'**
  String get helpAiProvidersAddBody;

  /// No description provided for @helpAiProvidersKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get helpAiProvidersKeyTitle;

  /// No description provided for @helpAiProvidersKeyBody.
  ///
  /// In en, this message translates to:
  /// **'Saved only on this device. Each device needs its own key. Leave the field empty to keep the saved key.'**
  String get helpAiProvidersKeyBody;

  /// No description provided for @helpAiProvidersTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get helpAiProvidersTestTitle;

  /// No description provided for @helpAiProvidersTestBody.
  ///
  /// In en, this message translates to:
  /// **'Sends one short fixed message to check the address, model and key.'**
  String get helpAiProvidersTestBody;

  /// No description provided for @helpAiProvidersDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get helpAiProvidersDefaultTitle;

  /// No description provided for @helpAiProvidersDefaultBody.
  ///
  /// In en, this message translates to:
  /// **'The provider used when nothing more specific is chosen.'**
  String get helpAiProvidersDefaultBody;

  /// No description provided for @helpAiProvidersReceiptsTitle.
  ///
  /// In en, this message translates to:
  /// **'Use for receipts'**
  String get helpAiProvidersReceiptsTitle;

  /// No description provided for @helpAiProvidersReceiptsBody.
  ///
  /// In en, this message translates to:
  /// **'Which of your providers reads receipts. Used only when Settings → Receipt scanning is set to My AI provider. Sensitive notes are never sent.'**
  String get helpAiProvidersReceiptsBody;

  /// No description provided for @gasLogReceiptNumber.
  ///
  /// In en, this message translates to:
  /// **'Receipt #'**
  String get gasLogReceiptNumber;

  /// No description provided for @docScanFilledFields.
  ///
  /// In en, this message translates to:
  /// **'Filled {n} fields — review before saving'**
  String docScanFilledFields(int n);

  /// No description provided for @docScanUnchecked.
  ///
  /// In en, this message translates to:
  /// **'Values didn\'t add up — check them'**
  String get docScanUnchecked;

  /// No description provided for @docScanNewProfile.
  ///
  /// In en, this message translates to:
  /// **'From a new store profile — check'**
  String get docScanNewProfile;

  /// No description provided for @docScanStationUnmatched.
  ///
  /// In en, this message translates to:
  /// **'Station not found: {name}'**
  String docScanStationUnmatched(String name);

  /// No description provided for @docScanCurrencyMismatch.
  ///
  /// In en, this message translates to:
  /// **'Receipt is in {code}; amounts not converted'**
  String docScanCurrencyMismatch(String code);

  /// No description provided for @docScanNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read this receipt.'**
  String get docScanNothingFound;

  /// No description provided for @docScanKeepReceipt.
  ///
  /// In en, this message translates to:
  /// **'Keep receipt'**
  String get docScanKeepReceipt;

  /// No description provided for @docScanProfilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan profiles'**
  String get docScanProfilesTitle;

  /// No description provided for @docScanProfileTrusted.
  ///
  /// In en, this message translates to:
  /// **'Trusted'**
  String get docScanProfileTrusted;

  /// No description provided for @docScanProfileDraft.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get docScanProfileDraft;

  /// No description provided for @docScanProfileScans.
  ///
  /// In en, this message translates to:
  /// **'{n} scans'**
  String docScanProfileScans(int n);

  /// No description provided for @docScanProfileLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used {date}'**
  String docScanProfileLastUsed(String date);

  /// No description provided for @docScanProfileNeverUsed.
  ///
  /// In en, this message translates to:
  /// **'Never used'**
  String get docScanProfileNeverUsed;

  /// No description provided for @docScanProfilesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No store profiles yet. Scan a fuel receipt to start one.'**
  String get docScanProfilesEmpty;

  /// No description provided for @docScanProfileDeleted.
  ///
  /// In en, this message translates to:
  /// **'Profile deleted'**
  String get docScanProfileDeleted;

  /// No description provided for @docScanProfileDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the profile'**
  String get docScanProfileDeleteFailed;

  /// No description provided for @docScanProfileRestored.
  ///
  /// In en, this message translates to:
  /// **'Profile restored'**
  String get docScanProfileRestored;

  /// No description provided for @docScanProfileRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore the profile'**
  String get docScanProfileRestoreFailed;

  /// No description provided for @helpScanProfilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan profiles'**
  String get helpScanProfilesTitle;

  /// No description provided for @helpScanProfilesSummary.
  ///
  /// In en, this message translates to:
  /// **'Store layouts the app has learned from your fuel receipts, so later scans from the same store fill in faster.'**
  String get helpScanProfilesSummary;

  /// No description provided for @helpScanProfilesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete a profile'**
  String get helpScanProfilesDeleteTitle;

  /// No description provided for @helpScanProfilesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Swipe a profile left, or touch and hold it on iPhone, to delete it. The next scan from that store learns it again. Undo is offered right after.'**
  String get helpScanProfilesDeleteBody;

  /// No description provided for @calendarKindGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get calendarKindGeneral;

  /// No description provided for @calendarKindAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get calendarKindAppointment;

  /// No description provided for @calendarLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get calendarLocationLabel;

  /// No description provided for @calendarContactLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get calendarContactLabel;

  /// No description provided for @calendarContactNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get calendarContactNameLabel;

  /// No description provided for @calendarContactPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get calendarContactPhoneLabel;

  /// No description provided for @calendarChooseContact.
  ///
  /// In en, this message translates to:
  /// **'Choose from Contacts'**
  String get calendarChooseContact;

  /// No description provided for @calendarUseContactAddress.
  ///
  /// In en, this message translates to:
  /// **'Use contact\'s address'**
  String get calendarUseContactAddress;

  /// No description provided for @calendarClearContact.
  ///
  /// In en, this message translates to:
  /// **'Remove contact'**
  String get calendarClearContact;

  /// No description provided for @calendarSearchContacts.
  ///
  /// In en, this message translates to:
  /// **'Search contacts'**
  String get calendarSearchContacts;

  /// No description provided for @helpCalendarEventEditKindTitle.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get helpCalendarEventEditKindTitle;

  /// No description provided for @helpCalendarEventEditKindBody.
  ///
  /// In en, this message translates to:
  /// **'General is a plain reminder. Appointment adds a place and a contact you can open from the event.'**
  String get helpCalendarEventEditKindBody;

  /// No description provided for @helpCalendarEventEditLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get helpCalendarEventEditLocationTitle;

  /// No description provided for @helpCalendarEventEditLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Where the appointment is. It opens in Maps from the event and appears in the reminder.'**
  String get helpCalendarEventEditLocationBody;

  /// No description provided for @helpCalendarEventEditContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get helpCalendarEventEditContactTitle;

  /// No description provided for @helpCalendarEventEditContactBody.
  ///
  /// In en, this message translates to:
  /// **'Choose someone from Contacts or type a name and phone number. Typing changes it to your own text.'**
  String get helpCalendarEventEditContactBody;

  /// No description provided for @calendarCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get calendarCall;

  /// No description provided for @calendarMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get calendarMessage;

  /// No description provided for @calendarLaunchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open that on this device'**
  String get calendarLaunchFailed;

  /// No description provided for @helpCalendarEventPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get helpCalendarEventPlaceTitle;

  /// No description provided for @helpCalendarEventPlaceBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the place to open it in Maps.'**
  String get helpCalendarEventPlaceBody;

  /// No description provided for @helpCalendarEventContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get helpCalendarEventContactTitle;

  /// No description provided for @helpCalendarEventContactBody.
  ///
  /// In en, this message translates to:
  /// **'Call or message the contact. Tap the name to open their contact card.'**
  String get helpCalendarEventContactBody;

  /// No description provided for @contactCompanyLabel.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get contactCompanyLabel;

  /// No description provided for @contactJobTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Job title'**
  String get contactJobTitleLabel;

  /// No description provided for @contactDepartmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Department'**
  String get contactDepartmentLabel;

  /// No description provided for @contactWebsiteLabel.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get contactWebsiteLabel;

  /// No description provided for @helpContactEditWorkTitle.
  ///
  /// In en, this message translates to:
  /// **'Company, job title, department, website'**
  String get helpContactEditWorkTitle;

  /// No description provided for @helpContactEditWorkBody.
  ///
  /// In en, this message translates to:
  /// **'Optional work details, often filled by scanning a business card. An organization has only a website here; its name is the organization name.'**
  String get helpContactEditWorkBody;

  /// No description provided for @helpContactWebsiteTitle.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get helpContactWebsiteTitle;

  /// No description provided for @helpContactWebsiteBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the website to open it in the browser.'**
  String get helpContactWebsiteBody;

  /// No description provided for @contactScanCard.
  ///
  /// In en, this message translates to:
  /// **'Scan business card'**
  String get contactScanCard;

  /// No description provided for @contactScanBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan the back?'**
  String get contactScanBackTitle;

  /// No description provided for @contactScanBackBody.
  ///
  /// In en, this message translates to:
  /// **'Two-sided cards: the back often has the other language or more numbers.'**
  String get contactScanBackBody;

  /// No description provided for @contactScanBackSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get contactScanBackSkip;

  /// No description provided for @contactScanBackScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get contactScanBackScan;

  /// No description provided for @contactScanFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled {count} fields from the card'**
  String contactScanFilled(int count);

  /// No description provided for @contactScanNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing readable on this card'**
  String get contactScanNothing;

  /// No description provided for @helpContactEditScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan business card'**
  String get helpContactEditScanTitle;

  /// No description provided for @helpContactEditScanBody.
  ///
  /// In en, this message translates to:
  /// **'Fills empty fields from a card\'s QR code and text. In \"My AI provider\" mode your AI provider may read it, after you agree once.'**
  String get helpContactEditScanBody;

  /// No description provided for @insuranceRenew.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get insuranceRenew;

  /// No description provided for @insuranceRenewed.
  ///
  /// In en, this message translates to:
  /// **'Renewed'**
  String get insuranceRenewed;

  /// No description provided for @insuranceRenewTitle.
  ///
  /// In en, this message translates to:
  /// **'Renew policy'**
  String get insuranceRenewTitle;

  /// No description provided for @insuranceRenewingLine.
  ///
  /// In en, this message translates to:
  /// **'Renewing {provider} {from} – {to}'**
  String insuranceRenewingLine(String provider, String from, String to);

  /// No description provided for @insuranceStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String insuranceStarts(String date);

  /// No description provided for @insurancePreviousTerms.
  ///
  /// In en, this message translates to:
  /// **'Previous terms ({count})'**
  String insurancePreviousTerms(int count);

  /// No description provided for @insuranceRenewDone.
  ///
  /// In en, this message translates to:
  /// **'Policy renewed'**
  String get insuranceRenewDone;

  /// No description provided for @insuranceRenewFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t renew the policy'**
  String get insuranceRenewFailed;

  /// No description provided for @insuranceRenewUndone.
  ///
  /// In en, this message translates to:
  /// **'Renewal undone'**
  String get insuranceRenewUndone;

  /// No description provided for @insuranceRenewUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo the renewal'**
  String get insuranceRenewUndoFailed;

  /// No description provided for @helpInsurancePoliciesTitle.
  ///
  /// In en, this message translates to:
  /// **'Insurance policies'**
  String get helpInsurancePoliciesTitle;

  /// No description provided for @helpInsurancePoliciesSummary.
  ///
  /// In en, this message translates to:
  /// **'This car\'s insurance policies. Each renewal is a new term; older terms are kept with their dates and premium.'**
  String get helpInsurancePoliciesSummary;

  /// No description provided for @helpInsurancePoliciesRenewTitle.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get helpInsurancePoliciesRenewTitle;

  /// No description provided for @helpInsurancePoliciesRenewBody.
  ///
  /// In en, this message translates to:
  /// **'Starts the next term from this policy: same insurer, number, coverage and agent, dates moved on. The old term\'s reminder moves to the new one, keeping your reminder times.'**
  String get helpInsurancePoliciesRenewBody;

  /// No description provided for @helpInsurancePoliciesPreviousTitle.
  ///
  /// In en, this message translates to:
  /// **'Previous terms'**
  String get helpInsurancePoliciesPreviousTitle;

  /// No description provided for @helpInsurancePoliciesPreviousBody.
  ///
  /// In en, this message translates to:
  /// **'Terms a later policy renewed. A term renewed early stays in force until its own expiry date.'**
  String get helpInsurancePoliciesPreviousBody;

  /// No description provided for @helpInsurancePolicyFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Insurance policy'**
  String get helpInsurancePolicyFormTitle;

  /// No description provided for @helpInsurancePolicyFormSummary.
  ///
  /// In en, this message translates to:
  /// **'The insurer, number, dates, premium, agent and documents of one policy term.'**
  String get helpInsurancePolicyFormSummary;

  /// No description provided for @helpInsurancePolicyFormRenewTitle.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get helpInsurancePolicyFormRenewTitle;

  /// No description provided for @helpInsurancePolicyFormRenewBody.
  ///
  /// In en, this message translates to:
  /// **'Opens a new term filled in from this policy. Check the premium and dates, then save. Undo removes the new term.'**
  String get helpInsurancePolicyFormRenewBody;

  /// No description provided for @insuranceScanCard.
  ///
  /// In en, this message translates to:
  /// **'Scan pink slip'**
  String get insuranceScanCard;

  /// No description provided for @insuranceKeepCard.
  ///
  /// In en, this message translates to:
  /// **'Keep card'**
  String get insuranceKeepCard;

  /// No description provided for @insuranceScanFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled {count} fields from the card'**
  String insuranceScanFilled(int count);

  /// No description provided for @insuranceScanNothing.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the card'**
  String get insuranceScanNothing;

  /// No description provided for @insuranceVinWarning.
  ///
  /// In en, this message translates to:
  /// **'This card is for VIN {vin}, not this car'**
  String insuranceVinWarning(String vin);

  /// No description provided for @helpInsurancePolicyFormScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan pink slip'**
  String get helpInsurancePolicyFormScanTitle;

  /// No description provided for @helpInsurancePolicyFormScanBody.
  ///
  /// In en, this message translates to:
  /// **'Fills the insurer, policy number and dates from your proof-of-insurance card. Only empty fields are filled; when renewing, the dates and number copied from the old policy are replaced. On iPhone and iPad, Take a photo opens the document scanner, which crops and straightens the card. In \"My AI provider\" mode your AI provider may read it, after you agree once.'**
  String get helpInsurancePolicyFormScanBody;

  /// No description provided for @helpInsurancePolicyFormKeepTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep card'**
  String get helpInsurancePolicyFormKeepTitle;

  /// No description provided for @helpInsurancePolicyFormKeepBody.
  ///
  /// In en, this message translates to:
  /// **'Attaches the scanned card photo to the policy when you save. Remembered on this device.'**
  String get helpInsurancePolicyFormKeepBody;

  /// No description provided for @helpInsurancePolicyFormVinTitle.
  ///
  /// In en, this message translates to:
  /// **'Wrong car warning'**
  String get helpInsurancePolicyFormVinTitle;

  /// No description provided for @helpInsurancePolicyFormVinBody.
  ///
  /// In en, this message translates to:
  /// **'Shown when the card\'s VIN differs from this car\'s VIN. You can still save.'**
  String get helpInsurancePolicyFormVinBody;

  /// No description provided for @insuranceScanMatches.
  ///
  /// In en, this message translates to:
  /// **'Read the card: {number}, expires {date}. The form already matches.'**
  String insuranceScanMatches(String number, String date);

  /// No description provided for @insuranceScanMatchesPlain.
  ///
  /// In en, this message translates to:
  /// **'Read the card. The form already matches.'**
  String get insuranceScanMatchesPlain;

  /// No description provided for @insuranceExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get insuranceExpired;

  /// No description provided for @syncAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'Already syncing'**
  String get syncAlreadyRunning;

  /// No description provided for @vaultBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock your protected photos'**
  String get vaultBiometricReason;

  /// No description provided for @calendarLinkedHealthCardExpiry.
  ///
  /// In en, this message translates to:
  /// **'Health card expires'**
  String get calendarLinkedHealthCardExpiry;

  /// No description provided for @healthCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Health card'**
  String get healthCardTitle;

  /// No description provided for @healthCardAdd.
  ///
  /// In en, this message translates to:
  /// **'Add health card'**
  String get healthCardAdd;

  /// No description provided for @healthCardProvince.
  ///
  /// In en, this message translates to:
  /// **'Province'**
  String get healthCardProvince;

  /// No description provided for @healthCardNumber.
  ///
  /// In en, this message translates to:
  /// **'Health number'**
  String get healthCardNumber;

  /// No description provided for @healthCardVersion.
  ///
  /// In en, this message translates to:
  /// **'Version code'**
  String get healthCardVersion;

  /// No description provided for @healthCardIssued.
  ///
  /// In en, this message translates to:
  /// **'Issued'**
  String get healthCardIssued;

  /// No description provided for @healthCardExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get healthCardExpiry;

  /// No description provided for @healthCardExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String healthCardExpires(String date);

  /// No description provided for @healthCardExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get healthCardExpired;

  /// No description provided for @healthCardScan.
  ///
  /// In en, this message translates to:
  /// **'Scan card'**
  String get healthCardScan;

  /// No description provided for @healthCardRenew.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get healthCardRenew;

  /// No description provided for @healthCardEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get healthCardEdit;

  /// No description provided for @healthCardFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get healthCardFront;

  /// No description provided for @healthCardBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get healthCardBack;

  /// No description provided for @healthCardNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo'**
  String get healthCardNoPhoto;

  /// No description provided for @healthCardNotRead.
  ///
  /// In en, this message translates to:
  /// **'Not read from the card, check this'**
  String get healthCardNotRead;

  /// No description provided for @healthCardExpiryUnchanged.
  ///
  /// In en, this message translates to:
  /// **'The expiry date is still the old card\'s'**
  String get healthCardExpiryUnchanged;

  /// No description provided for @healthCardScanFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled {count} fields from the card'**
  String healthCardScanFilled(int count);

  /// No description provided for @healthCardScanMatches.
  ///
  /// In en, this message translates to:
  /// **'Read the card. The form already matches.'**
  String get healthCardScanMatches;

  /// No description provided for @healthCardScanNothing.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the card'**
  String get healthCardScanNothing;

  /// No description provided for @healthCardNumberCopied.
  ///
  /// In en, this message translates to:
  /// **'Number copied'**
  String get healthCardNumberCopied;

  /// No description provided for @healthCardCopyNumber.
  ///
  /// In en, this message translates to:
  /// **'Copy number'**
  String get healthCardCopyNumber;

  /// No description provided for @healthCardSaved.
  ///
  /// In en, this message translates to:
  /// **'Health card saved'**
  String get healthCardSaved;

  /// No description provided for @healthCardNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get healthCardNotSet;

  /// No description provided for @helpHealthCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Health card'**
  String get helpHealthCardTitle;

  /// No description provided for @helpHealthCardSummary.
  ///
  /// In en, this message translates to:
  /// **'Your health card: number, version code, dates and photos. Photos are protected and open with Face ID, fingerprint or your PIN. The expiry date is on your calendar with a reminder.'**
  String get helpHealthCardSummary;

  /// No description provided for @helpHealthCardRenewTitle.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get helpHealthCardRenewTitle;

  /// No description provided for @helpHealthCardRenewBody.
  ///
  /// In en, this message translates to:
  /// **'Tap Front, then Back, to scan your new card. Its version code, dates and photos replace the old card\'s; anything the scan couldn\'t read is marked for you to check. The old card isn\'t kept.'**
  String get helpHealthCardRenewBody;

  /// No description provided for @helpHealthCardCopyTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy number'**
  String get helpHealthCardCopyTitle;

  /// No description provided for @helpHealthCardCopyBody.
  ///
  /// In en, this message translates to:
  /// **'Copies the full health number, for forms and appointments.'**
  String get helpHealthCardCopyBody;

  /// No description provided for @helpHealthCardEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit health card'**
  String get helpHealthCardEditTitle;

  /// No description provided for @helpHealthCardEditSummary.
  ///
  /// In en, this message translates to:
  /// **'Type or scan your health card\'s details and photos.'**
  String get helpHealthCardEditSummary;

  /// No description provided for @helpHealthCardEditScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan front and back'**
  String get helpHealthCardEditScanTitle;

  /// No description provided for @helpHealthCardEditScanBody.
  ///
  /// In en, this message translates to:
  /// **'Tap Front to scan the front of the card, then Back for the back. Each scan becomes that side\'s photo and fills empty fields. The card is read on this device only, never by AI.'**
  String get helpHealthCardEditScanBody;

  /// No description provided for @helpHealthCardEditPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get helpHealthCardEditPhotosTitle;

  /// No description provided for @helpHealthCardEditPhotosBody.
  ///
  /// In en, this message translates to:
  /// **'Photos are stored protected, like your driver\'s licence. The bin button removes a side\'s photo.'**
  String get helpHealthCardEditPhotosBody;

  /// No description provided for @healthTitle.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get healthTitle;

  /// No description provided for @healthHubCardUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available in Cloud API mode'**
  String get healthHubCardUnavailable;

  /// No description provided for @helpHealthHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get helpHealthHubTitle;

  /// No description provided for @helpHealthHubSummary.
  ///
  /// In en, this message translates to:
  /// **'Everything about your health in one place.'**
  String get helpHealthHubSummary;

  /// No description provided for @helpHealthHubCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Health card'**
  String get helpHealthHubCardTitle;

  /// No description provided for @helpHealthHubCardBody.
  ///
  /// In en, this message translates to:
  /// **'Your health card\'s number, expiry and photos. Add, scan or renew it here.'**
  String get helpHealthHubCardBody;

  /// No description provided for @helpHealthHubGlucoseTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose'**
  String get helpHealthHubGlucoseTitle;

  /// No description provided for @helpHealthHubGlucoseBody.
  ///
  /// In en, this message translates to:
  /// **'Your blood sugar readings.'**
  String get helpHealthHubGlucoseBody;

  /// No description provided for @helpHealthHubActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get helpHealthHubActivityTitle;

  /// No description provided for @helpHealthHubActivityBody.
  ///
  /// In en, this message translates to:
  /// **'Your health activity, such as walks and exercise.'**
  String get helpHealthHubActivityBody;

  /// No description provided for @healthCardSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the health card'**
  String get healthCardSaveFailed;

  /// No description provided for @healthCardLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the health card'**
  String get healthCardLoadFailed;

  /// No description provided for @healthCardReplacePhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace the saved photos?'**
  String get healthCardReplacePhotosTitle;

  /// No description provided for @healthCardReplacePhotosBody.
  ///
  /// In en, this message translates to:
  /// **'The scan also took new photos of the card.'**
  String get healthCardReplacePhotosBody;

  /// No description provided for @healthCardKeepPhotos.
  ///
  /// In en, this message translates to:
  /// **'Keep saved photos'**
  String get healthCardKeepPhotos;

  /// No description provided for @healthCardUseScanned.
  ///
  /// In en, this message translates to:
  /// **'Use scanned photos'**
  String get healthCardUseScanned;

  /// No description provided for @healthCardRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get healthCardRemovePhoto;

  /// No description provided for @helpHealthCardPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get helpHealthCardPhotosTitle;

  /// No description provided for @helpHealthCardPhotosBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the front or back photo to see it full screen. Protected photos open with Face ID, fingerprint or your PIN.'**
  String get helpHealthCardPhotosBody;

  /// No description provided for @helpHealthCardShowTitle.
  ///
  /// In en, this message translates to:
  /// **'Health card photo'**
  String get helpHealthCardShowTitle;

  /// No description provided for @helpHealthCardShowSummary.
  ///
  /// In en, this message translates to:
  /// **'Your health card full screen, for reading the small print or showing it at a clinic.'**
  String get helpHealthCardShowSummary;

  /// No description provided for @helpHealthCardShowZoomTitle.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get helpHealthCardShowZoomTitle;

  /// No description provided for @helpHealthCardShowZoomBody.
  ///
  /// In en, this message translates to:
  /// **'Pinch to enlarge the photo; drag to move around it.'**
  String get helpHealthCardShowZoomBody;

  /// No description provided for @helpHealthCardShowFlipTitle.
  ///
  /// In en, this message translates to:
  /// **'Flip'**
  String get helpHealthCardShowFlipTitle;

  /// No description provided for @helpHealthCardShowFlipBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the photo to switch between the front and the back, when both are saved.'**
  String get helpHealthCardShowFlipBody;

  /// No description provided for @licenceRenew.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get licenceRenew;

  /// No description provided for @licenceCopyNumber.
  ///
  /// In en, this message translates to:
  /// **'Copy number'**
  String get licenceCopyNumber;

  /// No description provided for @licenceNumberCopied.
  ///
  /// In en, this message translates to:
  /// **'Number copied'**
  String get licenceNumberCopied;

  /// No description provided for @licenceExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get licenceExpired;

  /// No description provided for @licenceProvince.
  ///
  /// In en, this message translates to:
  /// **'Province'**
  String get licenceProvince;

  /// No description provided for @licenceLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your licence'**
  String get licenceLoadFailed;

  /// No description provided for @helpLicenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence'**
  String get helpLicenceTitle;

  /// No description provided for @helpLicenceSummary.
  ///
  /// In en, this message translates to:
  /// **'Your licence: number, class, dates and photos. Photos are protected and open with Face ID, fingerprint or your PIN. The expiry date is on your calendar with a reminder.'**
  String get helpLicenceSummary;

  /// No description provided for @helpLicenceRenewTitle.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get helpLicenceRenewTitle;

  /// No description provided for @helpLicenceRenewBody.
  ///
  /// In en, this message translates to:
  /// **'Tap Front, then Back, to scan your new licence. Its number, class, dates and photos replace the old ones; anything the scan couldn\'t read is marked for you to check.'**
  String get helpLicenceRenewBody;

  /// No description provided for @helpLicenceCopyTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy number'**
  String get helpLicenceCopyTitle;

  /// No description provided for @helpLicenceCopyBody.
  ///
  /// In en, this message translates to:
  /// **'Copies the full licence number.'**
  String get helpLicenceCopyBody;

  /// No description provided for @helpLicencePhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get helpLicencePhotosTitle;

  /// No description provided for @helpLicencePhotosBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the front or back photo to see it full screen.'**
  String get helpLicencePhotosBody;

  /// No description provided for @helpLicenceShowTitle.
  ///
  /// In en, this message translates to:
  /// **'Licence photo'**
  String get helpLicenceShowTitle;

  /// No description provided for @helpLicenceShowSummary.
  ///
  /// In en, this message translates to:
  /// **'Your licence full screen, for reading the small print or showing it.'**
  String get helpLicenceShowSummary;

  /// No description provided for @helpLicenceShowZoomTitle.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get helpLicenceShowZoomTitle;

  /// No description provided for @helpLicenceShowZoomBody.
  ///
  /// In en, this message translates to:
  /// **'Pinch to enlarge the photo; drag to move around it.'**
  String get helpLicenceShowZoomBody;

  /// No description provided for @helpLicenceShowFlipTitle.
  ///
  /// In en, this message translates to:
  /// **'Flip'**
  String get helpLicenceShowFlipTitle;

  /// No description provided for @helpLicenceShowFlipBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the photo to switch between the front and the back, when both are saved.'**
  String get helpLicenceShowFlipBody;

  /// No description provided for @licenceScanFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled {count} fields from the licence'**
  String licenceScanFilled(int count);

  /// No description provided for @licenceScanMatches.
  ///
  /// In en, this message translates to:
  /// **'Read the licence. The form already matches.'**
  String get licenceScanMatches;

  /// No description provided for @licenceScanNothing.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the licence'**
  String get licenceScanNothing;

  /// No description provided for @licenceNotRead.
  ///
  /// In en, this message translates to:
  /// **'Not read — check this'**
  String get licenceNotRead;

  /// No description provided for @licenceNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get licenceNotSet;

  /// No description provided for @licenceExpiryUnchanged.
  ///
  /// In en, this message translates to:
  /// **'The expiry date is the same as the old licence\'s. Check it.'**
  String get licenceExpiryUnchanged;

  /// No description provided for @licenceSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the licence'**
  String get licenceSaveFailed;

  /// No description provided for @licenceRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get licenceRemovePhoto;

  /// No description provided for @helpLicenceEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit licence'**
  String get helpLicenceEditTitle;

  /// No description provided for @helpLicenceEditSummary.
  ///
  /// In en, this message translates to:
  /// **'Type or scan your licence\'s details and photos.'**
  String get helpLicenceEditSummary;

  /// No description provided for @helpLicenceEditScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan front and back'**
  String get helpLicenceEditScanTitle;

  /// No description provided for @helpLicenceEditScanBody.
  ///
  /// In en, this message translates to:
  /// **'Tap Front to scan the front, then Back for the back. The back\'s barcode gives the number; the front gives the dates, class and province. Read on this device only, never by AI.'**
  String get helpLicenceEditScanBody;

  /// No description provided for @helpLicenceEditPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get helpLicenceEditPhotosTitle;

  /// No description provided for @helpLicenceEditPhotosBody.
  ///
  /// In en, this message translates to:
  /// **'Photos are stored protected. The bin button removes a side\'s photo.'**
  String get helpLicenceEditPhotosBody;

  /// No description provided for @healthNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Health notes'**
  String get healthNotesTitle;

  /// No description provided for @healthNotesSection.
  ///
  /// In en, this message translates to:
  /// **'Notes & cases'**
  String get healthNotesSection;

  /// No description provided for @healthNotesNew.
  ///
  /// In en, this message translates to:
  /// **'New health note'**
  String get healthNotesNew;

  /// No description provided for @healthCaseNew.
  ///
  /// In en, this message translates to:
  /// **'New case'**
  String get healthCaseNew;

  /// No description provided for @healthCasesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Cases are not available in Cloud API mode'**
  String get healthCasesUnavailable;

  /// No description provided for @notesSubsystemHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get notesSubsystemHealth;

  /// No description provided for @healthCaseTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get healthCaseTitleLabel;

  /// No description provided for @healthCaseDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get healthCaseDateLabel;

  /// No description provided for @healthCaseNewNote.
  ///
  /// In en, this message translates to:
  /// **'New note for this case'**
  String get healthCaseNewNote;

  /// No description provided for @healthCaseEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit case'**
  String get healthCaseEdit;

  /// No description provided for @healthCaseDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete case'**
  String get healthCaseDelete;

  /// No description provided for @healthCaseDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete this case? {count, plural, =0{It has no notes.} =1{Its note stays, under Health.} other{Its {count} notes stay, under Health.}}'**
  String healthCaseDeleteBody(int count);

  /// No description provided for @healthCaseTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title'**
  String get healthCaseTitleRequired;

  /// No description provided for @healthCaseNotFound.
  ///
  /// In en, this message translates to:
  /// **'This case no longer exists'**
  String get healthCaseNotFound;

  /// No description provided for @healthCaseLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the cases'**
  String get healthCaseLoadFailed;

  /// No description provided for @notesAttachToSubsystem.
  ///
  /// In en, this message translates to:
  /// **'Attach to subsystem'**
  String get notesAttachToSubsystem;

  /// No description provided for @helpHealthHubCasesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes & cases'**
  String get helpHealthHubCasesTitle;

  /// No description provided for @helpHealthHubCasesBody.
  ///
  /// In en, this message translates to:
  /// **'Health notes holds general notes, such as a change of family doctor. A case groups everything about one health matter, such as \"Annual exam 2026\": tap New case, then add notes to it.'**
  String get helpHealthHubCasesBody;

  /// No description provided for @helpHealthNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Health notes'**
  String get helpHealthNotesTitle;

  /// No description provided for @helpHealthNotesSummary.
  ///
  /// In en, this message translates to:
  /// **'Notes about your health in general. Notes for one check-up or illness belong in a case instead.'**
  String get helpHealthNotesSummary;

  /// No description provided for @helpHealthNotesNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New health note'**
  String get helpHealthNotesNewTitle;

  /// No description provided for @helpHealthNotesNewBody.
  ///
  /// In en, this message translates to:
  /// **'Writes an ordinary note filed under Health. It can hold photos, PDFs and protected items.'**
  String get helpHealthNotesNewBody;

  /// No description provided for @helpHealthCaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Case'**
  String get helpHealthCaseTitle;

  /// No description provided for @helpHealthCaseSummary.
  ///
  /// In en, this message translates to:
  /// **'Everything about one health matter. In Notes, search \"Attached to\" this case to find its notes.'**
  String get helpHealthCaseSummary;

  /// No description provided for @helpHealthCaseNewNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'New note for this case'**
  String get helpHealthCaseNewNoteTitle;

  /// No description provided for @helpHealthCaseNewNoteBody.
  ///
  /// In en, this message translates to:
  /// **'Writes a note attached to this case. You can move it to Health or another case from the note editor.'**
  String get helpHealthCaseNewNoteBody;

  /// No description provided for @helpHealthCaseEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get helpHealthCaseEditTitle;

  /// No description provided for @helpHealthCaseEditBody.
  ///
  /// In en, this message translates to:
  /// **'Change the case\'s title or date.'**
  String get helpHealthCaseEditBody;

  /// No description provided for @helpHealthCaseDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get helpHealthCaseDeleteTitle;

  /// No description provided for @helpHealthCaseDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Deletes the case. Its notes are kept and move to Health notes.'**
  String get helpHealthCaseDeleteBody;

  /// No description provided for @helpHealthCaseFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Case details'**
  String get helpHealthCaseFormTitle;

  /// No description provided for @helpHealthCaseFormSummary.
  ///
  /// In en, this message translates to:
  /// **'A case needs a title. The date is when it started, such as the exam day.'**
  String get helpHealthCaseFormSummary;

  /// No description provided for @helpHealthCaseFormDateTitle.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get helpHealthCaseFormDateTitle;

  /// No description provided for @helpHealthCaseFormDateBody.
  ///
  /// In en, this message translates to:
  /// **'Cases are listed newest date first.'**
  String get helpHealthCaseFormDateBody;

  /// No description provided for @relationshipDentist.
  ///
  /// In en, this message translates to:
  /// **'Dentist'**
  String get relationshipDentist;

  /// No description provided for @relationshipSpecialist.
  ///
  /// In en, this message translates to:
  /// **'Specialist'**
  String get relationshipSpecialist;

  /// No description provided for @relationshipHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital'**
  String get relationshipHospital;

  /// No description provided for @relationshipPhysio.
  ///
  /// In en, this message translates to:
  /// **'Physio'**
  String get relationshipPhysio;

  /// No description provided for @contactGroupHealth.
  ///
  /// In en, this message translates to:
  /// **'Health providers'**
  String get contactGroupHealth;

  /// No description provided for @contactGroupInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get contactGroupInsurance;

  /// No description provided for @contactGroupFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get contactGroupFriends;

  /// No description provided for @contactHealthTitle.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get contactHealthTitle;

  /// No description provided for @contactHealthRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get contactHealthRole;

  /// No description provided for @contactHealthStatusCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get contactHealthStatusCurrent;

  /// No description provided for @contactHealthStatusFormer.
  ///
  /// In en, this message translates to:
  /// **'Former'**
  String get contactHealthStatusFormer;

  /// No description provided for @contactHealthSince.
  ///
  /// In en, this message translates to:
  /// **'since {date}'**
  String contactHealthSince(String date);

  /// No description provided for @contactHealthUntil.
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String contactHealthUntil(String date);

  /// No description provided for @contactHealthShowOnHub.
  ///
  /// In en, this message translates to:
  /// **'Show on Health hub'**
  String get contactHealthShowOnHub;

  /// No description provided for @contactHealthMarkFormer.
  ///
  /// In en, this message translates to:
  /// **'Mark as former'**
  String get contactHealthMarkFormer;

  /// No description provided for @contactHealthMakeCurrent.
  ///
  /// In en, this message translates to:
  /// **'Make current {role}'**
  String contactHealthMakeCurrent(String role);

  /// No description provided for @contactHealthChanged.
  ///
  /// In en, this message translates to:
  /// **'Provider updated'**
  String get contactHealthChanged;

  /// No description provided for @contactHealthChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the provider'**
  String get contactHealthChangeFailed;

  /// No description provided for @contactHealthChangeUndone.
  ///
  /// In en, this message translates to:
  /// **'Change undone'**
  String get contactHealthChangeUndone;

  /// No description provided for @contactHealthChangeUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo the change'**
  String get contactHealthChangeUndoFailed;

  /// No description provided for @helpContactDetailHealthTitle.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get helpContactDetailHealthTitle;

  /// No description provided for @helpContactDetailHealthBody.
  ///
  /// In en, this message translates to:
  /// **'For a health provider: whether they are your current one, whether they show on the Health hub, and Mark as former or Make current. Making a new family doctor or dentist current moves the old one to Former; their contact is kept.'**
  String get helpContactDetailHealthBody;

  /// No description provided for @contactTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get contactTagsTitle;

  /// No description provided for @contactTagsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the tags'**
  String get contactTagsSaveFailed;

  /// No description provided for @helpContactEditTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get helpContactEditTagsTitle;

  /// No description provided for @helpContactEditTagsBody.
  ///
  /// In en, this message translates to:
  /// **'Group contacts your own way, such as Co-worker or Business partner. Tags are shared with Notes, and the Contacts sidebar filters by them.'**
  String get helpContactEditTagsBody;

  /// No description provided for @contactsAll.
  ///
  /// In en, this message translates to:
  /// **'All contacts'**
  String get contactsAll;

  /// No description provided for @contactsGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get contactsGroups;

  /// No description provided for @contactsTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get contactsTags;

  /// No description provided for @contactsShowFormer.
  ///
  /// In en, this message translates to:
  /// **'Show former'**
  String get contactsShowFormer;

  /// No description provided for @contactsManageTags.
  ///
  /// In en, this message translates to:
  /// **'Manage tags…'**
  String get contactsManageTags;

  /// No description provided for @contactsShowing.
  ///
  /// In en, this message translates to:
  /// **'Showing {name}'**
  String contactsShowing(String name);

  /// No description provided for @contactsClearFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get contactsClearFilter;

  /// No description provided for @contactsFilterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get contactsFilterTooltip;

  /// No description provided for @helpContactsSidebarTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get helpContactsSidebarTitle;

  /// No description provided for @helpContactsSidebarBody.
  ///
  /// In en, this message translates to:
  /// **'Show everyone, one group (Family, Health providers and its roles, Insurance, Friends, Other) or one tag. Show former brings former health providers back into the list.'**
  String get helpContactsSidebarBody;

  /// No description provided for @healthLogsTitle.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get healthLogsTitle;

  /// No description provided for @healthLogsEditButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get healthLogsEditButton;

  /// No description provided for @healthLogsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit logs'**
  String get healthLogsEdit;

  /// No description provided for @healthLogsOnHub.
  ///
  /// In en, this message translates to:
  /// **'On the hub'**
  String get healthLogsOnHub;

  /// No description provided for @healthLogsMore.
  ///
  /// In en, this message translates to:
  /// **'More logs'**
  String get healthLogsMore;

  /// No description provided for @healthLogsHiddenKeepData.
  ///
  /// In en, this message translates to:
  /// **'Hidden logs keep their data.'**
  String get healthLogsHiddenKeepData;

  /// No description provided for @healthLogsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a log'**
  String get healthLogsAdd;

  /// No description provided for @healthLogsNoEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries'**
  String get healthLogsNoEntries;

  /// No description provided for @healthLogsAddEntry.
  ///
  /// In en, this message translates to:
  /// **'Add to {log}'**
  String healthLogsAddEntry(String log);

  /// No description provided for @healthLogsMinutes.
  ///
  /// In en, this message translates to:
  /// **'min · {kind}'**
  String healthLogsMinutes(String kind);

  /// No description provided for @helpHealthLogsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit logs'**
  String get helpHealthLogsEditTitle;

  /// No description provided for @helpHealthLogsEditSummary.
  ///
  /// In en, this message translates to:
  /// **'Choose which logs show on the Health hub and in what order. This is saved on this device.'**
  String get helpHealthLogsEditSummary;

  /// No description provided for @helpHealthLogsEditSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Show or hide'**
  String get helpHealthLogsEditSwitchTitle;

  /// No description provided for @helpHealthLogsEditSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'A hidden log keeps all its entries; switch it back on to see it again.'**
  String get helpHealthLogsEditSwitchBody;

  /// No description provided for @helpHealthLogsEditOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get helpHealthLogsEditOrderTitle;

  /// No description provided for @helpHealthLogsEditOrderBody.
  ///
  /// In en, this message translates to:
  /// **'Drag a log by its handle to change the order of the tiles.'**
  String get helpHealthLogsEditOrderBody;

  /// No description provided for @helpHealthHubLogsTitle.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get helpHealthHubLogsTitle;

  /// No description provided for @helpHealthHubLogsBody.
  ///
  /// In en, this message translates to:
  /// **'Each tile shows the latest entry. Tap it to open the log, or + to add an entry. Edit chooses which logs show.'**
  String get helpHealthHubLogsBody;

  /// No description provided for @healthProvidersTitle.
  ///
  /// In en, this message translates to:
  /// **'Providers'**
  String get healthProvidersTitle;

  /// No description provided for @healthProvidersAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get healthProvidersAll;

  /// No description provided for @healthProvidersEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add providers to the hub'**
  String get healthProvidersEmpty;

  /// No description provided for @healthProvidersUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Providers are not available in Cloud API mode'**
  String get healthProvidersUnavailable;

  /// No description provided for @healthProvidersHoldHint.
  ///
  /// In en, this message translates to:
  /// **'Press and hold to see all providers'**
  String get healthProvidersHoldHint;

  /// No description provided for @healthProvidersCall.
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String healthProvidersCall(String name);

  /// No description provided for @healthProvidersDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions to {name}'**
  String healthProvidersDirections(String name);

  /// No description provided for @helpHealthHubProvidersTitle.
  ///
  /// In en, this message translates to:
  /// **'Providers'**
  String get helpHealthHubProvidersTitle;

  /// No description provided for @helpHealthHubProvidersBody.
  ///
  /// In en, this message translates to:
  /// **'Your current health providers from Contacts, with Call and Directions. Press and hold, or tap All, to see every provider in Contacts. Add anyone with + Add, or with the On hubs switch on their contact page.'**
  String get helpHealthHubProvidersBody;

  /// No description provided for @healthCasesTitle.
  ///
  /// In en, this message translates to:
  /// **'Cases'**
  String get healthCasesTitle;

  /// No description provided for @healthCasesAll.
  ///
  /// In en, this message translates to:
  /// **'All cases ({count})'**
  String healthCasesAll(int count);

  /// No description provided for @healthCasesSearch.
  ///
  /// In en, this message translates to:
  /// **'Search cases'**
  String get healthCasesSearch;

  /// No description provided for @healthCasesAllYears.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get healthCasesAllYears;

  /// No description provided for @healthCasesNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get healthCasesNoDate;

  /// No description provided for @healthCasesNone.
  ///
  /// In en, this message translates to:
  /// **'No cases match'**
  String get healthCasesNone;

  /// No description provided for @helpHealthCasesTitle.
  ///
  /// In en, this message translates to:
  /// **'Cases'**
  String get helpHealthCasesTitle;

  /// No description provided for @helpHealthCasesSummary.
  ///
  /// In en, this message translates to:
  /// **'Every health case, newest first, grouped by year.'**
  String get helpHealthCasesSummary;

  /// No description provided for @helpHealthCasesFindTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a case'**
  String get helpHealthCasesFindTitle;

  /// No description provided for @helpHealthCasesFindBody.
  ///
  /// In en, this message translates to:
  /// **'Search by title, or tap a year to see only that year\'s cases.'**
  String get helpHealthCasesFindBody;

  /// No description provided for @helpHealthCasesNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New case'**
  String get helpHealthCasesNewTitle;

  /// No description provided for @helpHealthCasesNewBody.
  ///
  /// In en, this message translates to:
  /// **'Starts a case, such as an exam or an illness, to group its notes.'**
  String get helpHealthCasesNewBody;

  /// No description provided for @contactTagsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the tags'**
  String get contactTagsLoadFailed;

  /// No description provided for @contactHubsTitle.
  ///
  /// In en, this message translates to:
  /// **'On hubs'**
  String get contactHubsTitle;

  /// No description provided for @contactHubHealth.
  ///
  /// In en, this message translates to:
  /// **'Health hub'**
  String get contactHubHealth;

  /// No description provided for @contactHubSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the hub'**
  String get contactHubSaveFailed;

  /// No description provided for @helpContactDetailHubsTitle.
  ///
  /// In en, this message translates to:
  /// **'On hubs'**
  String get helpContactDetailHubsTitle;

  /// No description provided for @helpContactDetailHubsBody.
  ///
  /// In en, this message translates to:
  /// **'Choose which hubs show this contact, such as the Health hub. Any contact can be added; taking it off a hub keeps it in Contacts.'**
  String get helpContactDetailHubsBody;

  /// No description provided for @healthProvidersAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get healthProvidersAdd;

  /// No description provided for @hubPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to Health hub'**
  String get hubPickerTitle;

  /// No description provided for @hubPickerProviders.
  ///
  /// In en, this message translates to:
  /// **'Health providers'**
  String get hubPickerProviders;

  /// No description provided for @hubPickerOthers.
  ///
  /// In en, this message translates to:
  /// **'Other contacts'**
  String get hubPickerOthers;

  /// No description provided for @hubPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'Everyone is already on the hub'**
  String get hubPickerEmpty;

  /// No description provided for @eventCaseLabel.
  ///
  /// In en, this message translates to:
  /// **'Case'**
  String get eventCaseLabel;

  /// No description provided for @eventCaseNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get eventCaseNone;

  /// No description provided for @helpEventEditCaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Case'**
  String get helpEventEditCaseTitle;

  /// No description provided for @helpEventEditCaseBody.
  ///
  /// In en, this message translates to:
  /// **'For an appointment: link it to a health case, such as an annual exam, so it shows with that case\'s notes. Choose None to unlink.'**
  String get helpEventEditCaseBody;

  /// No description provided for @healthAppointmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get healthAppointmentsTitle;

  /// No description provided for @healthAppointmentsNew.
  ///
  /// In en, this message translates to:
  /// **'New appointment'**
  String get healthAppointmentsNew;

  /// No description provided for @healthAppointmentsNone.
  ///
  /// In en, this message translates to:
  /// **'No upcoming appointments'**
  String get healthAppointmentsNone;

  /// No description provided for @healthAppointmentsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Appointments are not available in Cloud API mode'**
  String get healthAppointmentsUnavailable;

  /// No description provided for @healthAppointmentsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the appointments'**
  String get healthAppointmentsLoadFailed;

  /// No description provided for @healthAppointmentsToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get healthAppointmentsToday;

  /// No description provided for @healthAppointmentsUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get healthAppointmentsUpcoming;

  /// No description provided for @healthAppointmentsPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get healthAppointmentsPast;

  /// No description provided for @helpHealthAppointmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get helpHealthAppointmentsTitle;

  /// No description provided for @helpHealthAppointmentsSummary.
  ///
  /// In en, this message translates to:
  /// **'Your health appointments: upcoming first, then the past year. They are calendar appointments, so reminders work as usual.'**
  String get helpHealthAppointmentsSummary;

  /// No description provided for @helpHealthAppointmentsWhichTitle.
  ///
  /// In en, this message translates to:
  /// **'Which appointments'**
  String get helpHealthAppointmentsWhichTitle;

  /// No description provided for @helpHealthAppointmentsWhichBody.
  ///
  /// In en, this message translates to:
  /// **'An appointment shows here when it is linked to a case, or its contact is a health provider or on the Health hub.'**
  String get helpHealthAppointmentsWhichBody;

  /// No description provided for @helpHealthAppointmentsNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New appointment'**
  String get helpHealthAppointmentsNewTitle;

  /// No description provided for @helpHealthAppointmentsNewBody.
  ///
  /// In en, this message translates to:
  /// **'Opens a calendar appointment. Pick the contact and, if you like, the case it belongs to.'**
  String get helpHealthAppointmentsNewBody;

  /// No description provided for @helpHealthHubAppointmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get helpHealthHubAppointmentsTitle;

  /// No description provided for @helpHealthHubAppointmentsBody.
  ///
  /// In en, this message translates to:
  /// **'Your next health appointments. + New makes one; All shows every appointment, past and upcoming.'**
  String get helpHealthHubAppointmentsBody;

  /// No description provided for @contactNewAppointment.
  ///
  /// In en, this message translates to:
  /// **'New appointment'**
  String get contactNewAppointment;

  /// No description provided for @helpContactDetailAppointmentTitle.
  ///
  /// In en, this message translates to:
  /// **'New appointment'**
  String get helpContactDetailAppointmentTitle;

  /// No description provided for @helpContactDetailAppointmentBody.
  ///
  /// In en, this message translates to:
  /// **'For a health provider or someone on the Health hub: opens a calendar appointment with their name, phone and address filled in.'**
  String get helpContactDetailAppointmentBody;

  /// No description provided for @calendarModeInPerson.
  ///
  /// In en, this message translates to:
  /// **'In person'**
  String get calendarModeInPerson;

  /// No description provided for @calendarModePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get calendarModePhone;

  /// No description provided for @calendarModeVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get calendarModeVideo;

  /// No description provided for @calendarWhereInside.
  ///
  /// In en, this message translates to:
  /// **'Where inside'**
  String get calendarWhereInside;

  /// No description provided for @calendarArriveEarlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Arrive early'**
  String get calendarArriveEarlyLabel;

  /// No description provided for @calendarArriveEarlyNone.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get calendarArriveEarlyNone;

  /// No description provided for @calendarArriveEarlyMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String calendarArriveEarlyMinutes(int minutes);

  /// No description provided for @calendarArriveEarlyShown.
  ///
  /// In en, this message translates to:
  /// **'Arrive {minutes} min early'**
  String calendarArriveEarlyShown(int minutes);

  /// No description provided for @calendarMeetingLink.
  ///
  /// In en, this message translates to:
  /// **'Meeting link'**
  String get calendarMeetingLink;

  /// No description provided for @calendarMeetingNote.
  ///
  /// In en, this message translates to:
  /// **'Meeting note (ID, passcode, dial-in)'**
  String get calendarMeetingNote;

  /// No description provided for @calendarJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get calendarJoin;

  /// No description provided for @helpCalendarEventEditModeTitle.
  ///
  /// In en, this message translates to:
  /// **'In person, phone or video'**
  String get helpCalendarEventEditModeTitle;

  /// No description provided for @helpCalendarEventEditModeBody.
  ///
  /// In en, this message translates to:
  /// **'Choose how the appointment happens. In person keeps the address, where inside and arrive early; Phone uses the contact\'s number; Video keeps a meeting link and note.'**
  String get helpCalendarEventEditModeBody;

  /// No description provided for @helpCalendarEventJoinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get helpCalendarEventJoinTitle;

  /// No description provided for @helpCalendarEventJoinBody.
  ///
  /// In en, this message translates to:
  /// **'For a video appointment: opens the meeting link.'**
  String get helpCalendarEventJoinBody;

  /// No description provided for @calendarScanSheet.
  ///
  /// In en, this message translates to:
  /// **'Scan sheet'**
  String get calendarScanSheet;

  /// No description provided for @calendarScanNothing.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the sheet'**
  String get calendarScanNothing;

  /// No description provided for @calendarScanMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing new on the sheet'**
  String get calendarScanMatches;

  /// No description provided for @calendarScanFilled.
  ///
  /// In en, this message translates to:
  /// **'Filled {count} fields from the sheet — check them'**
  String calendarScanFilled(int count);

  /// No description provided for @helpCalendarEventEditScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan sheet'**
  String get helpCalendarEventEditScanTitle;

  /// No description provided for @helpCalendarEventEditScanBody.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of an appointment letter or sheet. It is read on this phone first and fills date, time, clinic, doctor, phone, address, where inside, arrive early and instructions that are still empty. Check them before saving. If the phone misses something, tap Read with AI: the letter is sent to your own AI provider only then, after you agree once.'**
  String get helpCalendarEventEditScanBody;

  /// No description provided for @calendarSheetFromScanner.
  ///
  /// In en, this message translates to:
  /// **'Scan with the document scanner'**
  String get calendarSheetFromScanner;

  /// No description provided for @calendarSheetFromCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get calendarSheetFromCamera;

  /// No description provided for @calendarSheetFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Choose from photos'**
  String get calendarSheetFromLibrary;

  /// No description provided for @calendarScanWithAi.
  ///
  /// In en, this message translates to:
  /// **'Read with AI'**
  String get calendarScanWithAi;

  /// No description provided for @calendarScanAiNoProvider.
  ///
  /// In en, this message translates to:
  /// **'No AI provider is set up. Add one in Settings → AI providers.'**
  String get calendarScanAiNoProvider;

  /// No description provided for @contactsDupBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 possible duplicate} other{{count} possible duplicates}} · Review'**
  String contactsDupBanner(int count);

  /// No description provided for @contactDupTitle.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicates'**
  String get contactDupTitle;

  /// No description provided for @contactDupEmpty.
  ///
  /// In en, this message translates to:
  /// **'No duplicate contacts.'**
  String get contactDupEmpty;

  /// No description provided for @contactDupReasonMe.
  ///
  /// In en, this message translates to:
  /// **'Both marked as you'**
  String get contactDupReasonMe;

  /// No description provided for @contactDupReasonPhone.
  ///
  /// In en, this message translates to:
  /// **'Same phone'**
  String get contactDupReasonPhone;

  /// No description provided for @contactDupReasonEmail.
  ///
  /// In en, this message translates to:
  /// **'Same email'**
  String get contactDupReasonEmail;

  /// No description provided for @contactDupReasonName.
  ///
  /// In en, this message translates to:
  /// **'Same name'**
  String get contactDupReasonName;

  /// No description provided for @contactMergeTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge contacts'**
  String get contactMergeTitle;

  /// No description provided for @contactMergeKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get contactMergeKeep;

  /// No description provided for @contactMergeKeepHint.
  ///
  /// In en, this message translates to:
  /// **'The contact you keep stays; the other is merged into it and removed.'**
  String get contactMergeKeepHint;

  /// No description provided for @contactMergePick.
  ///
  /// In en, this message translates to:
  /// **'Different values — pick one'**
  String get contactMergePick;

  /// No description provided for @contactMergeItems.
  ///
  /// In en, this message translates to:
  /// **'Phones, emails and addresses'**
  String get contactMergeItems;

  /// No description provided for @contactMergePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get contactMergePhoto;

  /// No description provided for @contactMergeDo.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get contactMergeDo;

  /// No description provided for @contactMergeNotSame.
  ///
  /// In en, this message translates to:
  /// **'Not the same person'**
  String get contactMergeNotSame;

  /// No description provided for @contactMergeDone.
  ///
  /// In en, this message translates to:
  /// **'Contacts merged'**
  String get contactMergeDone;

  /// No description provided for @contactMergeFailed.
  ///
  /// In en, this message translates to:
  /// **'Merge partly done — try again'**
  String get contactMergeFailed;

  /// No description provided for @contactMergeNotSameDone.
  ///
  /// In en, this message translates to:
  /// **'Kept as two people'**
  String get contactMergeNotSameDone;

  /// No description provided for @settingsProfileTwoMe.
  ///
  /// In en, this message translates to:
  /// **'Two contacts are marked as you · Review'**
  String get settingsProfileTwoMe;

  /// No description provided for @helpContactsDuplicatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicates'**
  String get helpContactsDuplicatesTitle;

  /// No description provided for @helpContactsDuplicatesBody.
  ///
  /// In en, this message translates to:
  /// **'When two contacts share a phone, an email or a name, or both are marked as you, a banner at the top offers to review them.'**
  String get helpContactsDuplicatesBody;

  /// No description provided for @helpContactDuplicatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicates'**
  String get helpContactDuplicatesTitle;

  /// No description provided for @helpContactDuplicatesSummary.
  ///
  /// In en, this message translates to:
  /// **'Contacts that may be the same person. Tap a pair to merge them, or to say they are different people.'**
  String get helpContactDuplicatesSummary;

  /// No description provided for @helpContactDuplicatesReasonTitle.
  ///
  /// In en, this message translates to:
  /// **'Why they match'**
  String get helpContactDuplicatesReasonTitle;

  /// No description provided for @helpContactDuplicatesReasonBody.
  ///
  /// In en, this message translates to:
  /// **'Each pair says why it was found: same phone, same email, same name, or both marked as you.'**
  String get helpContactDuplicatesReasonBody;

  /// No description provided for @helpContactMergeTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge contacts'**
  String get helpContactMergeTitle;

  /// No description provided for @helpContactMergeSummary.
  ///
  /// In en, this message translates to:
  /// **'Combine two copies of one person into one contact, choosing what to keep.'**
  String get helpContactMergeSummary;

  /// No description provided for @helpContactMergeKeepTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get helpContactMergeKeepTitle;

  /// No description provided for @helpContactMergeKeepBody.
  ///
  /// In en, this message translates to:
  /// **'Choose which contact stays. The other is merged into it and removed; appointments and tags move to the one you keep.'**
  String get helpContactMergeKeepBody;

  /// No description provided for @helpContactMergePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Different values'**
  String get helpContactMergePickTitle;

  /// No description provided for @helpContactMergePickBody.
  ///
  /// In en, this message translates to:
  /// **'Where the two differ, pick the value to keep. Anything only one of them has is kept.'**
  String get helpContactMergePickBody;

  /// No description provided for @helpContactMergeItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Phones, emails and addresses'**
  String get helpContactMergeItemsTitle;

  /// No description provided for @helpContactMergeItemsBody.
  ///
  /// In en, this message translates to:
  /// **'Both contacts\' entries are combined without repeats. Untick any you don\'t want.'**
  String get helpContactMergeItemsBody;

  /// No description provided for @helpContactMergeNotSameTitle.
  ///
  /// In en, this message translates to:
  /// **'Not the same person'**
  String get helpContactMergeNotSameTitle;

  /// No description provided for @helpContactMergeNotSameBody.
  ///
  /// In en, this message translates to:
  /// **'Keeps both contacts and stops suggesting this pair, on every device.'**
  String get helpContactMergeNotSameBody;

  /// No description provided for @contactDupReasonUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Merge not finished'**
  String get contactDupReasonUnfinished;

  /// No description provided for @contactMergeType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get contactMergeType;

  /// No description provided for @glucoseTrendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose trends'**
  String get glucoseTrendsTitle;

  /// No description provided for @glucoseTrendsOpen.
  ///
  /// In en, this message translates to:
  /// **'Trends'**
  String get glucoseTrendsOpen;

  /// No description provided for @glucoseTrendsPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'1W'**
  String get glucoseTrendsPeriodWeek;

  /// No description provided for @glucoseTrendsPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'1M'**
  String get glucoseTrendsPeriodMonth;

  /// No description provided for @glucoseTrendsPeriodQuarter.
  ///
  /// In en, this message translates to:
  /// **'3M'**
  String get glucoseTrendsPeriodQuarter;

  /// No description provided for @glucoseTrendsPeriodYear.
  ///
  /// In en, this message translates to:
  /// **'1Y'**
  String get glucoseTrendsPeriodYear;

  /// No description provided for @glucoseTrendsPeriodAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get glucoseTrendsPeriodAll;

  /// No description provided for @glucoseTrendsLastDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String glucoseTrendsLastDays(int days);

  /// No description provided for @glucoseTrendsVsPrevious.
  ///
  /// In en, this message translates to:
  /// **'vs previous {days}'**
  String glucoseTrendsVsPrevious(int days);

  /// No description provided for @glucoseTrendsAllSince.
  ///
  /// In en, this message translates to:
  /// **'All readings · since {date}'**
  String glucoseTrendsAllSince(String date);

  /// No description provided for @glucoseTrendsAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get glucoseTrendsAverage;

  /// No description provided for @glucoseTrendsInRange.
  ///
  /// In en, this message translates to:
  /// **'In range'**
  String get glucoseTrendsInRange;

  /// No description provided for @glucoseTrendsTagAverage.
  ///
  /// In en, this message translates to:
  /// **'{tag} avg'**
  String glucoseTrendsTagAverage(String tag);

  /// No description provided for @glucoseTrendsReadings.
  ///
  /// In en, this message translates to:
  /// **'Readings'**
  String get glucoseTrendsReadings;

  /// No description provided for @glucoseTrendsNoChange.
  ///
  /// In en, this message translates to:
  /// **'no change'**
  String get glucoseTrendsNoChange;

  /// No description provided for @glucoseTrendsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No readings in this period'**
  String get glucoseTrendsEmpty;

  /// No description provided for @glucoseTrendsSetRange.
  ///
  /// In en, this message translates to:
  /// **'Set a target range'**
  String get glucoseTrendsSetRange;

  /// No description provided for @glucoseTrendsDayTip.
  ///
  /// In en, this message translates to:
  /// **'Average {average}\n{low}–{high} · {count} readings'**
  String glucoseTrendsDayTip(
    String average,
    String low,
    String high,
    int count,
  );

  /// No description provided for @glucoseTrendsChartLabel.
  ///
  /// In en, this message translates to:
  /// **'{period}: {count} readings, average {average}'**
  String glucoseTrendsChartLabel(String period, int count, String average);

  /// No description provided for @helpGlucoseTrendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose trends'**
  String get helpGlucoseTrendsTitle;

  /// No description provided for @helpGlucoseTrendsSummary.
  ///
  /// In en, this message translates to:
  /// **'How your glucose moves over a period, and how it compares with the period before. Handy to show your doctor.'**
  String get helpGlucoseTrendsSummary;

  /// No description provided for @helpGlucoseTrendsPeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Periods'**
  String get helpGlucoseTrendsPeriodTitle;

  /// No description provided for @helpGlucoseTrendsPeriodBody.
  ///
  /// In en, this message translates to:
  /// **'Pick 1 week, 1 month, 3 months, 1 year or all readings. Each period ends today.'**
  String get helpGlucoseTrendsPeriodBody;

  /// No description provided for @helpGlucoseTrendsChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get helpGlucoseTrendsChartTitle;

  /// No description provided for @helpGlucoseTrendsChartBody.
  ///
  /// In en, this message translates to:
  /// **'Up to a month, each reading is a dot in its tag colour. Longer periods show one point per day (or week) with a strip from the lowest to the highest reading. Your target range is shaded. Tap a point to see it.'**
  String get helpGlucoseTrendsChartBody;

  /// No description provided for @helpGlucoseTrendsStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get helpGlucoseTrendsStatsTitle;

  /// No description provided for @helpGlucoseTrendsStatsBody.
  ///
  /// In en, this message translates to:
  /// **'Average, share of readings in your target range and the average for each tag, compared with the same number of days before. Arrows show the direction, not whether it is good or bad.'**
  String get helpGlucoseTrendsStatsBody;

  /// No description provided for @helpGlucoseTrendsOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'Trends'**
  String get helpGlucoseTrendsOpenTitle;

  /// No description provided for @helpGlucoseTrendsOpenBody.
  ///
  /// In en, this message translates to:
  /// **'Opens a chart of your readings over time, with a summary to see whether things are improving.'**
  String get helpGlucoseTrendsOpenBody;

  /// No description provided for @glucoseTableTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get glucoseTableTime;

  /// No description provided for @glucoseTableReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get glucoseTableReading;

  /// No description provided for @glucoseTableTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get glucoseTableTag;

  /// No description provided for @glucoseTableRange.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get glucoseTableRange;

  /// No description provided for @glucoseSummaryAverage.
  ///
  /// In en, this message translates to:
  /// **'{days}-day average'**
  String glucoseSummaryAverage(int days);

  /// No description provided for @helpGlucoseSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Summary (wide screens)'**
  String get helpGlucoseSummaryTitle;

  /// No description provided for @helpGlucoseSummaryBody.
  ///
  /// In en, this message translates to:
  /// **'On an iPad the log shows recent average and time in range beside the readings. Tap Trends for the full chart.'**
  String get helpGlucoseSummaryBody;

  /// No description provided for @healthCaseSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the case'**
  String get healthCaseSaveFailed;

  /// No description provided for @healthCaseDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the case'**
  String get healthCaseDeleteFailed;

  /// No description provided for @healthProvidersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load providers'**
  String get healthProvidersLoadFailed;

  /// No description provided for @healthTapToRetry.
  ///
  /// In en, this message translates to:
  /// **'Tap to try again'**
  String get healthTapToRetry;

  /// No description provided for @glucoseReportOpen.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get glucoseReportOpen;

  /// No description provided for @glucoseReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Blood glucose report'**
  String get glucoseReportTitle;

  /// No description provided for @glucoseReportPeriodTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'2 weeks'**
  String get glucoseReportPeriodTwoWeeks;

  /// No description provided for @glucoseReportPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'1 month'**
  String get glucoseReportPeriodMonth;

  /// No description provided for @glucoseReportPeriodQuarter.
  ///
  /// In en, this message translates to:
  /// **'3 months'**
  String get glucoseReportPeriodQuarter;

  /// No description provided for @glucoseReportPeriodCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get glucoseReportPeriodCustom;

  /// No description provided for @glucoseReportPeriodRange.
  ///
  /// In en, this message translates to:
  /// **'{first} – {last} ({days} days)'**
  String glucoseReportPeriodRange(String first, String last, int days);

  /// No description provided for @glucoseReportPrepared.
  ///
  /// In en, this message translates to:
  /// **'Prepared {date}'**
  String glucoseReportPrepared(String date);

  /// No description provided for @glucoseReportUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit: {unit}'**
  String glucoseReportUnit(String unit);

  /// No description provided for @glucoseReportTarget.
  ///
  /// In en, this message translates to:
  /// **'Target range: {low}–{high} {unit}'**
  String glucoseReportTarget(String low, String high, String unit);

  /// No description provided for @glucoseReportNoTarget.
  ///
  /// In en, this message translates to:
  /// **'No target range set'**
  String get glucoseReportNoTarget;

  /// No description provided for @glucoseReportSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get glucoseReportSummary;

  /// No description provided for @glucoseReportCount.
  ///
  /// In en, this message translates to:
  /// **'Readings'**
  String get glucoseReportCount;

  /// No description provided for @glucoseReportAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get glucoseReportAverage;

  /// No description provided for @glucoseReportInRange.
  ///
  /// In en, this message translates to:
  /// **'In range'**
  String get glucoseReportInRange;

  /// No description provided for @glucoseReportLowest.
  ///
  /// In en, this message translates to:
  /// **'Lowest'**
  String get glucoseReportLowest;

  /// No description provided for @glucoseReportHighest.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get glucoseReportHighest;

  /// No description provided for @glucoseReportBands.
  ///
  /// In en, this message translates to:
  /// **'Below {below} · In range {inRange} · Above {above}'**
  String glucoseReportBands(int below, int inRange, int above);

  /// No description provided for @glucoseReportByTag.
  ///
  /// In en, this message translates to:
  /// **'By tag'**
  String get glucoseReportByTag;

  /// No description provided for @glucoseReportTagLine.
  ///
  /// In en, this message translates to:
  /// **'{tag}: average {average} ({count})'**
  String glucoseReportTagLine(String tag, String average, int count);

  /// No description provided for @glucoseReportReadings.
  ///
  /// In en, this message translates to:
  /// **'Readings'**
  String get glucoseReportReadings;

  /// No description provided for @glucoseReportDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get glucoseReportDate;

  /// No description provided for @glucoseReportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No readings in this period'**
  String get glucoseReportEmpty;

  /// No description provided for @helpGlucoseReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose report'**
  String get helpGlucoseReportTitle;

  /// No description provided for @helpGlucoseReportSummary.
  ///
  /// In en, this message translates to:
  /// **'A read-only summary of your readings to show your doctor. It is made on this device and is never sent anywhere.'**
  String get helpGlucoseReportSummary;

  /// No description provided for @helpGlucoseReportPeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get helpGlucoseReportPeriodTitle;

  /// No description provided for @helpGlucoseReportPeriodBody.
  ///
  /// In en, this message translates to:
  /// **'Choose 2 weeks, 1 month or 3 months ending today, or Custom for any dates up to a year. The numbers match Trends for the same days.'**
  String get helpGlucoseReportPeriodBody;

  /// No description provided for @helpGlucoseReportDocumentTitle.
  ///
  /// In en, this message translates to:
  /// **'The report'**
  String get helpGlucoseReportDocumentTitle;

  /// No description provided for @helpGlucoseReportDocumentBody.
  ///
  /// In en, this message translates to:
  /// **'Your name, the period, unit and target range, a summary, a chart and every reading, newest first. Nothing in it can be tapped or changed, so you can hand the screen to your doctor.'**
  String get helpGlucoseReportDocumentBody;

  /// No description provided for @helpGlucoseReportOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get helpGlucoseReportOpenTitle;

  /// No description provided for @helpGlucoseReportOpenBody.
  ///
  /// In en, this message translates to:
  /// **'Opens a read-only report of your readings for a period you choose, laid out to show your doctor.'**
  String get helpGlucoseReportOpenBody;

  /// No description provided for @glucoseReportLanguage.
  ///
  /// In en, this message translates to:
  /// **'Report language'**
  String get glucoseReportLanguage;

  /// No description provided for @helpGlucoseReportLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Report language'**
  String get helpGlucoseReportLanguageTitle;

  /// No description provided for @helpGlucoseReportLanguageBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the language the report is written in, for example English for an English-speaking doctor. The app itself stays in its own language. In English the report shows your English name from your contact card; in other languages it shows your name as written. This device remembers your choice.'**
  String get helpGlucoseReportLanguageBody;

  /// No description provided for @healthCaseSummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'What it\'s about'**
  String get healthCaseSummaryLabel;

  /// No description provided for @healthCaseDoctorLabel.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get healthCaseDoctorLabel;

  /// No description provided for @healthCaseDoctorNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get healthCaseDoctorNone;

  /// No description provided for @healthCaseDoctorPick.
  ///
  /// In en, this message translates to:
  /// **'Choose the doctor'**
  String get healthCaseDoctorPick;

  /// No description provided for @healthCaseDoctorEmpty.
  ///
  /// In en, this message translates to:
  /// **'No one is on the Health hub yet. Add your doctor to the Health hub first.'**
  String get healthCaseDoctorEmpty;

  /// No description provided for @healthCaseReadingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Glucose readings period'**
  String get healthCaseReadingsLabel;

  /// No description provided for @healthCaseReadingsNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get healthCaseReadingsNone;

  /// No description provided for @healthCaseReadingsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear the period'**
  String get healthCaseReadingsClear;

  /// No description provided for @healthCaseClosedLabel.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get healthCaseClosedLabel;

  /// No description provided for @healthCaseClosedHint.
  ///
  /// In en, this message translates to:
  /// **'Finished cases are listed after open ones'**
  String get healthCaseClosedHint;

  /// No description provided for @helpHealthCaseFormSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'What it\'s about'**
  String get helpHealthCaseFormSummaryTitle;

  /// No description provided for @helpHealthCaseFormSummaryBody.
  ///
  /// In en, this message translates to:
  /// **'A few words on the matter, such as the symptoms or why you were referred. It shows at the top of the case.'**
  String get helpHealthCaseFormSummaryBody;

  /// No description provided for @helpHealthCaseFormDoctorTitle.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get helpHealthCaseFormDoctorTitle;

  /// No description provided for @helpHealthCaseFormDoctorBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the doctor for this case from the people on the Health hub. The case links to their contact card. Choose None to remove it.'**
  String get helpHealthCaseFormDoctorBody;

  /// No description provided for @helpHealthCaseFormPeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose readings period'**
  String get helpHealthCaseFormPeriodTitle;

  /// No description provided for @helpHealthCaseFormPeriodBody.
  ///
  /// In en, this message translates to:
  /// **'The days whose glucose readings belong to this case, up to a year. The case shows their summary and opens the doctor report for exactly these days.'**
  String get helpHealthCaseFormPeriodBody;

  /// No description provided for @helpHealthCaseFormClosedTitle.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get helpHealthCaseFormClosedTitle;

  /// No description provided for @helpHealthCaseFormClosedBody.
  ///
  /// In en, this message translates to:
  /// **'Turn on when the matter is finished. Closed cases move below open ones and leave the Health hub. Turn it off to reopen.'**
  String get helpHealthCaseFormClosedBody;

  /// No description provided for @healthCaseReadingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose readings'**
  String get healthCaseReadingsTitle;

  /// No description provided for @healthCaseReadingsSet.
  ///
  /// In en, this message translates to:
  /// **'Set readings period'**
  String get healthCaseReadingsSet;

  /// No description provided for @healthCaseReadingsOpenReport.
  ///
  /// In en, this message translates to:
  /// **'Open report'**
  String get healthCaseReadingsOpenReport;

  /// No description provided for @healthCaseDocumentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get healthCaseDocumentsTitle;

  /// No description provided for @healthCaseDocumentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Photos and PDFs you add to this case\'s notes appear here.'**
  String get healthCaseDocumentsEmpty;

  /// No description provided for @healthCaseDocumentLocked.
  ///
  /// In en, this message translates to:
  /// **'Protected'**
  String get healthCaseDocumentLocked;

  /// No description provided for @healthCaseDoctorOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the doctor\'s contact'**
  String get healthCaseDoctorOpen;

  /// No description provided for @helpHealthCaseReadingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Glucose readings'**
  String get helpHealthCaseReadingsTitle;

  /// No description provided for @helpHealthCaseReadingsBody.
  ///
  /// In en, this message translates to:
  /// **'Shows the readings in the case\'s period: how many, the average and the share in range. Open report shows the doctor report for exactly these days. Set the period with Edit.'**
  String get helpHealthCaseReadingsBody;

  /// No description provided for @helpHealthCaseDocumentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get helpHealthCaseDocumentsTitle;

  /// No description provided for @helpHealthCaseDocumentsBody.
  ///
  /// In en, this message translates to:
  /// **'Every photo and PDF on this case\'s notes, newest note first. Tap one to open its note. Protected items show a lock and open only after Face ID or your PIN.'**
  String get helpHealthCaseDocumentsBody;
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
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
