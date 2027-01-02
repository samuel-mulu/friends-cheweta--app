import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_am.dart';
import 'app_localizations_en.dart';
import 'app_localizations_om.dart';
import 'app_localizations_ti.dart';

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
    Locale('am'),
    Locale('en'),
    Locale('om'),
    Locale('ti')
  ];

  /// App name in the phone's task switcher.
  ///
  /// In en, this message translates to:
  /// **'Friends Chewata'**
  String get appTitle;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonTryAgain;

  /// No description provided for @commonDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get commonDefault;

  /// Fallback name of a player.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get commonPlayer;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the language of the app. It changes right away.'**
  String get languageSubtitle;

  /// Sidebar/profile group heading.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get navPlay;

  /// No description provided for @navGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get navGames;

  /// No description provided for @navMatchHistory.
  ///
  /// In en, this message translates to:
  /// **'Match history'**
  String get navMatchHistory;

  /// No description provided for @navInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get navInbox;

  /// No description provided for @navAlerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get navAlerts;

  /// No description provided for @navMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get navMessages;

  /// No description provided for @navAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccount;

  /// No description provided for @navWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get navWallet;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile and settings'**
  String get navProfile;

  /// No description provided for @navLobby.
  ///
  /// In en, this message translates to:
  /// **'Lobby'**
  String get navLobby;

  /// No description provided for @walletBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get walletBalance;

  /// Money held while a match is played.
  ///
  /// In en, this message translates to:
  /// **'{amount} in a match'**
  String walletLockedInMatch(String amount);

  /// No description provided for @walletDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get walletDeposit;

  /// No description provided for @walletWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get walletWithdraw;

  /// No description provided for @autoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-match'**
  String get autoMatchTitle;

  /// No description provided for @autoMatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start with the next player ready'**
  String get autoMatchSubtitle;

  /// No description provided for @profileAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get profileAppearance;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @soundTitle.
  ///
  /// In en, this message translates to:
  /// **'Game sounds'**
  String get soundTitle;

  /// No description provided for @soundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Dice, moves and wins.'**
  String get soundSubtitle;

  /// No description provided for @hapticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Haptics'**
  String get hapticsTitle;

  /// No description provided for @fastAnimationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Fast animations'**
  String get fastAnimationsTitle;

  /// No description provided for @fastAnimationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Quicker dice and token moves for experienced players.'**
  String get fastAnimationsSubtitle;

  /// No description provided for @tableBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Table background'**
  String get tableBackgroundTitle;

  /// No description provided for @tableBackgroundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shown around the board in Ludo, Dama and Karta.'**
  String get tableBackgroundSubtitle;

  /// No description provided for @tableBackgroundNote.
  ///
  /// In en, this message translates to:
  /// **'Buna, Mesob and Tilet are drawn here. The others are pictures saved in the app.'**
  String get tableBackgroundNote;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @accountStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get accountStatusActive;

  /// No description provided for @accountStatusBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get accountStatusBlocked;

  /// No description provided for @accountStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get accountStatusSuspended;

  /// Table scene: the Ethiopian coffee ceremony (jebena, sini cups).
  ///
  /// In en, this message translates to:
  /// **'Coffee ceremony'**
  String get sceneBuna;

  /// Table scene: the woven mesob basket.
  ///
  /// In en, this message translates to:
  /// **'Mesob basket'**
  String get sceneMesob;

  /// Table scene: the woven tilet border of Ethiopian cloth.
  ///
  /// In en, this message translates to:
  /// **'Woven border'**
  String get sceneTilet;

  /// Table scene: Fasil Ghebbi castle at night.
  ///
  /// In en, this message translates to:
  /// **'Gondar'**
  String get sceneGondar;

  /// Table scene: a ringed planet over a lake.
  ///
  /// In en, this message translates to:
  /// **'Orbit'**
  String get sceneOrbit;

  /// Table scene: Bete Giyorgis rock church.
  ///
  /// In en, this message translates to:
  /// **'Lalibela'**
  String get sceneLalibela;

  /// Table scene: the Axum stelae at night.
  ///
  /// In en, this message translates to:
  /// **'Axum'**
  String get sceneAxum;

  /// Table scene: northern lights over a frozen lake.
  ///
  /// In en, this message translates to:
  /// **'Aurora'**
  String get sceneAurora;

  /// Table scene: a glowing sea under a quiet sky.
  ///
  /// In en, this message translates to:
  /// **'Reef'**
  String get sceneReef;

  /// Table scene: a wet street under a razor of neon light.
  ///
  /// In en, this message translates to:
  /// **'Neon'**
  String get sceneNeon;

  /// Table scene: a glowing prize on a dark altar.
  ///
  /// In en, this message translates to:
  /// **'Relic'**
  String get sceneRelic;

  /// Table scene: a faint dice pattern.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get sceneClassic;

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get authWelcomeBack;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to play your friends.'**
  String get authSignInSubtitle;

  /// No description provided for @authNewHere.
  ///
  /// In en, this message translates to:
  /// **'New here?'**
  String get authNewHere;

  /// No description provided for @authCreateAnAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get authCreateAnAccount;

  /// No description provided for @authPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get authPhoneNumber;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignIn;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccount;

  /// No description provided for @authCreateAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your phone, then choose a password.'**
  String get authCreateAccountSubtitle;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get authHaveAccount;

  /// No description provided for @authFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get authFullName;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get authConfirmPassword;

  /// No description provided for @authPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get authPasswordsDoNotMatch;

  /// No description provided for @authCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get authCurrentPassword;

  /// No description provided for @authNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get authNewPassword;

  /// No description provided for @authConfirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get authConfirmNewPassword;

  /// No description provided for @authResetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get authResetPassword;

  /// No description provided for @authResetDone.
  ///
  /// In en, this message translates to:
  /// **'Password reset. Sign in with your new password.'**
  String get authResetDone;

  /// No description provided for @authResetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We send a code to your phone, then you choose a new password.'**
  String get authResetSubtitle;

  /// No description provided for @authPasswordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Sign in with your new password.'**
  String get authPasswordChanged;

  /// No description provided for @authSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Please sign in again.'**
  String get authSessionEnded;

  /// No description provided for @authOffline.
  ///
  /// In en, this message translates to:
  /// **'We can\'t reach Friends right now. Check your connection and try again.'**
  String get authOffline;

  /// No description provided for @smsResetHint.
  ///
  /// In en, this message translates to:
  /// **'If this number is eligible, a reset code will arrive by SMS.'**
  String get smsResetHint;

  /// No description provided for @smsEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code sent by SMS.'**
  String get smsEnterCode;

  /// No description provided for @smsCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'SMS code'**
  String get smsCodeLabel;

  /// No description provided for @smsCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the four-digit code.'**
  String get smsCodeInvalid;

  /// No description provided for @smsChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get smsChangeNumber;

  /// No description provided for @smsSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get smsSending;

  /// No description provided for @smsResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String smsResendIn(int seconds);

  /// No description provided for @smsResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get smsResend;

  /// No description provided for @smsSend.
  ///
  /// In en, this message translates to:
  /// **'Send SMS code'**
  String get smsSend;

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'Ludo, Dama and Karta with friends'**
  String get splashTagline;

  /// No description provided for @splashConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get splashConnecting;

  /// No description provided for @splashWaking.
  ///
  /// In en, this message translates to:
  /// **'Waking up the server, almost there…'**
  String get splashWaking;

  /// No description provided for @validatorRequired.
  ///
  /// In en, this message translates to:
  /// **'{field} is required.'**
  String validatorRequired(String field);

  /// No description provided for @validatorThisField.
  ///
  /// In en, this message translates to:
  /// **'This field'**
  String get validatorThisField;

  /// No description provided for @validatorPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number.'**
  String get validatorPhone;

  /// No description provided for @validatorPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get validatorPasswordShort;

  /// No description provided for @validatorAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount greater than zero.'**
  String get validatorAmount;

  /// No description provided for @fieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get fieldAmount;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Unable to reach the server. Check your connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'Please check the information and try again.'**
  String get errorValidation;

  /// No description provided for @errorSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired.'**
  String get errorSessionExpired;

  /// No description provided for @errorAccountBlocked.
  ///
  /// In en, this message translates to:
  /// **'Your account is currently unavailable. Please contact support.'**
  String get errorAccountBlocked;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to perform this action.'**
  String get errorForbidden;

  /// No description provided for @errorConflict.
  ///
  /// In en, this message translates to:
  /// **'This action conflicts with the current state.'**
  String get errorConflict;

  /// No description provided for @errorServerDown.
  ///
  /// In en, this message translates to:
  /// **'The service is temporarily unavailable. Please try again.'**
  String get errorServerDown;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnknown;

  /// No description provided for @socketTimeout.
  ///
  /// In en, this message translates to:
  /// **'The connection timed out.'**
  String get socketTimeout;

  /// No description provided for @socketReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get socketReconnecting;

  /// No description provided for @socketBadAck.
  ///
  /// In en, this message translates to:
  /// **'The server sent an unexpected answer.'**
  String get socketBadAck;

  /// No description provided for @socketAckTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server did not answer in time.'**
  String get socketAckTimeout;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @gameLudo.
  ///
  /// In en, this message translates to:
  /// **'Ludo'**
  String get gameLudo;

  /// No description provided for @gameDama.
  ///
  /// In en, this message translates to:
  /// **'Dama'**
  String get gameDama;

  /// No description provided for @gameKarta.
  ///
  /// In en, this message translates to:
  /// **'Karta'**
  String get gameKarta;

  /// Full name of the Karta game.
  ///
  /// In en, this message translates to:
  /// **'Karta Lat Lat'**
  String get gameKartaLatLat;

  /// No description provided for @authGamesLine.
  ///
  /// In en, this message translates to:
  /// **'Ludo, Dama and Karta'**
  String get authGamesLine;

  /// No description provided for @authPlayResponsibly.
  ///
  /// In en, this message translates to:
  /// **'Play responsibly'**
  String get authPlayResponsibly;

  /// Dama type: men capture forward only (Amharic name እግረኛ).
  ///
  /// In en, this message translates to:
  /// **'Forward captures'**
  String get variantDamaForwardName;

  /// No description provided for @variantDamaForwardHint.
  ///
  /// In en, this message translates to:
  /// **'Men capture forward only'**
  String get variantDamaForwardHint;

  /// No description provided for @variantDamaForwardRule.
  ///
  /// In en, this message translates to:
  /// **'Men capture forward only.'**
  String get variantDamaForwardRule;

  /// Dama type: men capture forward and backward (Amharic name ታንከኛ).
  ///
  /// In en, this message translates to:
  /// **'All-way captures'**
  String get variantDamaClassicName;

  /// No description provided for @variantDamaClassicHint.
  ///
  /// In en, this message translates to:
  /// **'Men capture forward and back'**
  String get variantDamaClassicHint;

  /// No description provided for @variantDamaClassicRule.
  ///
  /// In en, this message translates to:
  /// **'Men capture forward and backward.'**
  String get variantDamaClassicRule;

  /// Ludo type: landing on an opponent sends it home.
  ///
  /// In en, this message translates to:
  /// **'Send home'**
  String get variantLudoClassicName;

  /// No description provided for @variantLudoClassicHint.
  ///
  /// In en, this message translates to:
  /// **'A hit token goes back home'**
  String get variantLudoClassicHint;

  /// No description provided for @variantLudoClassicRule.
  ///
  /// In en, this message translates to:
  /// **'Landing on an opponent sends it back home.'**
  String get variantLudoClassicRule;

  /// Ludo type: no captures.
  ///
  /// In en, this message translates to:
  /// **'No send home'**
  String get variantLudoNoCaptureName;

  /// No description provided for @variantLudoNoCaptureHint.
  ///
  /// In en, this message translates to:
  /// **'Nobody is sent home'**
  String get variantLudoNoCaptureHint;

  /// No description provided for @variantLudoNoCaptureRule.
  ///
  /// In en, this message translates to:
  /// **'Nobody is sent home: tokens can share a square.'**
  String get variantLudoNoCaptureRule;

  /// Ludo type: skipping a possible capture loses the match.
  ///
  /// In en, this message translates to:
  /// **'Miss a hit, lose'**
  String get variantLudoMissedName;

  /// No description provided for @variantLudoMissedHint.
  ///
  /// In en, this message translates to:
  /// **'Skip a send-home and you lose'**
  String get variantLudoMissedHint;

  /// No description provided for @variantLudoMissedRule.
  ///
  /// In en, this message translates to:
  /// **'If you can send an opponent\'s token home, do it or bring one of your own to the finish. Any other move loses the match.'**
  String get variantLudoMissedRule;

  /// Karta type: 1v1, first to 3 rounds.
  ///
  /// In en, this message translates to:
  /// **'One on one'**
  String get variantKartaClassicName;

  /// No description provided for @variantKartaClassicHint.
  ///
  /// In en, this message translates to:
  /// **'First to win 3 rounds'**
  String get variantKartaClassicHint;

  /// No description provided for @variantKartaClassicRule.
  ///
  /// In en, this message translates to:
  /// **'One opponent: the first to win 3 rounds takes the pot.'**
  String get variantKartaClassicRule;

  /// Karta type: a room of up to 4, rounds pay at once.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get variantKartaTableName;

  /// No description provided for @variantKartaTableHint.
  ///
  /// In en, this message translates to:
  /// **'Winner deals, each round pays'**
  String get variantKartaTableHint;

  /// No description provided for @variantKartaTableRule.
  ///
  /// In en, this message translates to:
  /// **'Up to 4 at a table. Each round is 1v1 and pays at once; the winner keeps dealing and the next in line plays.'**
  String get variantKartaTableRule;

  /// No description provided for @gameLudoTagline.
  ///
  /// In en, this message translates to:
  /// **'Race home · 1v1 to 4 players'**
  String get gameLudoTagline;

  /// No description provided for @gameDamaTagline.
  ///
  /// In en, this message translates to:
  /// **'Ethiopian draughts'**
  String get gameDamaTagline;

  /// No description provided for @gameKartaTagline.
  ///
  /// In en, this message translates to:
  /// **'Call the card, catch it first'**
  String get gameKartaTagline;

  /// No description provided for @gameBingo.
  ///
  /// In en, this message translates to:
  /// **'Bingo'**
  String get gameBingo;

  /// No description provided for @gameChess.
  ///
  /// In en, this message translates to:
  /// **'Chess'**
  String get gameChess;

  /// No description provided for @gameCards.
  ///
  /// In en, this message translates to:
  /// **'Card Games'**
  String get gameCards;

  /// No description provided for @gameTicTacToe.
  ///
  /// In en, this message translates to:
  /// **'Tic-Tac-Toe'**
  String get gameTicTacToe;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @gamePlay.
  ///
  /// In en, this message translates to:
  /// **'Play {game}'**
  String gamePlay(String game);

  /// No description provided for @gameLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get gameLive;

  /// No description provided for @gameComingSoonLabel.
  ///
  /// In en, this message translates to:
  /// **'{game}, coming soon'**
  String gameComingSoonLabel(String game);

  /// No description provided for @gameComingSoonSnack.
  ///
  /// In en, this message translates to:
  /// **'{game} is coming soon.'**
  String gameComingSoonSnack(String game);

  /// No description provided for @allGames.
  ///
  /// In en, this message translates to:
  /// **'All games'**
  String get allGames;

  /// No description provided for @pickerGameType.
  ///
  /// In en, this message translates to:
  /// **'Game type'**
  String get pickerGameType;

  /// No description provided for @pickerVariantLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, {rule}'**
  String pickerVariantLabel(String name, String rule);

  /// No description provided for @pickerReadyCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ready'**
  String pickerReadyCount(int count);

  /// No description provided for @goalAllHome.
  ///
  /// In en, this message translates to:
  /// **'All 4 home'**
  String get goalAllHome;

  /// No description provided for @goalFirstTo.
  ///
  /// In en, this message translates to:
  /// **'First to {goal} home'**
  String goalFirstTo(int goal);

  /// No description provided for @goalTokensToWin.
  ///
  /// In en, this message translates to:
  /// **'Tokens to win'**
  String get goalTokensToWin;

  /// No description provided for @seatsUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} at the table'**
  String seatsUpTo(int count);

  /// No description provided for @players1v1.
  ///
  /// In en, this message translates to:
  /// **'1 v 1'**
  String get players1v1;

  /// No description provided for @playersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} players'**
  String playersCount(int count);

  /// No description provided for @seatsAtTable.
  ///
  /// In en, this message translates to:
  /// **'Seats at the table'**
  String get seatsAtTable;

  /// No description provided for @playersLabel.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get playersLabel;

  /// No description provided for @tableOf.
  ///
  /// In en, this message translates to:
  /// **'Table of {count}'**
  String tableOf(int count);

  /// No description provided for @ludoTogetherTitle.
  ///
  /// In en, this message translates to:
  /// **'Two together are safe'**
  String get ludoTogetherTitle;

  /// No description provided for @ludoTogetherText.
  ///
  /// In en, this message translates to:
  /// **'Balls on the same square never block the way: pass them, or stop there too. Two or more of one player together can\'t be sent home; one alone can. If all the balls you can move are on the same square, one moves by itself.'**
  String get ludoTogetherText;

  /// No description provided for @ludoTogetherShort.
  ///
  /// In en, this message translates to:
  /// **'Balls together never block the way. Two of one player together can\'t be sent home; one alone can.'**
  String get ludoTogetherShort;

  /// No description provided for @ludoTogetherNoHome.
  ///
  /// In en, this message translates to:
  /// **'Balls together never block the way: pass them, or stop there too.'**
  String get ludoTogetherNoHome;

  /// No description provided for @chatEmojis.
  ///
  /// In en, this message translates to:
  /// **'Emojis'**
  String get chatEmojis;

  /// No description provided for @emojiCredit.
  ///
  /// In en, this message translates to:
  /// **'Animated emojis: Noto Emoji by Google, CC BY 4.0, made smaller'**
  String get emojiCredit;

  /// No description provided for @gameInfo.
  ///
  /// In en, this message translates to:
  /// **'Game info'**
  String get gameInfo;

  /// No description provided for @gameInfoClock.
  ///
  /// In en, this message translates to:
  /// **'The game goes on while you read.'**
  String get gameInfoClock;

  /// No description provided for @gameInfoToWin.
  ///
  /// In en, this message translates to:
  /// **'To win'**
  String get gameInfoToWin;

  /// No description provided for @gameInfoStakeEach.
  ///
  /// In en, this message translates to:
  /// **'Each player\'s stake'**
  String get gameInfoStakeEach;

  /// No description provided for @gameInfoTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get gameInfoTotal;

  /// No description provided for @gameInfoFree.
  ///
  /// In en, this message translates to:
  /// **'Free practice'**
  String get gameInfoFree;

  /// No description provided for @gameInfoTurnTime.
  ///
  /// In en, this message translates to:
  /// **'Time per turn'**
  String get gameInfoTurnTime;

  /// No description provided for @gameInfoSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds'**
  String gameInfoSeconds(int seconds);

  /// No description provided for @gameInfoMissedTurns.
  ///
  /// In en, this message translates to:
  /// **'Missed turns'**
  String get gameInfoMissedTurns;

  /// No description provided for @gameInfoMissedLose.
  ///
  /// In en, this message translates to:
  /// **'{count} in a row lose the game'**
  String gameInfoMissedLose(int count);

  /// No description provided for @gameInfoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the money details.'**
  String get gameInfoFailed;

  /// No description provided for @gameTypesTitle.
  ///
  /// In en, this message translates to:
  /// **'Game types'**
  String get gameTypesTitle;

  /// No description provided for @gameTypesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Each stake is one type. Only what is listed differs.'**
  String get gameTypesSubtitle;

  /// No description provided for @ludoSixToStartTitle.
  ///
  /// In en, this message translates to:
  /// **'A six to start'**
  String get ludoSixToStartTitle;

  /// No description provided for @ludoSixToStartText.
  ///
  /// In en, this message translates to:
  /// **'Only a six brings a token out. One roll per turn; a six, a capture or a token home gives another roll. Three sixes in a row end the turn.'**
  String get ludoSixToStartText;

  /// No description provided for @ludoEntryHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'More sixes for everyone'**
  String get ludoEntryHelpTitle;

  /// No description provided for @ludoEntryHelpText.
  ///
  /// In en, this message translates to:
  /// **'The first roll of every turn is a six 60% of the time, all through the game. It is never certain. Extra rolls and the roll for who starts are always 1 in 6. The same for every player.'**
  String get ludoEntryHelpText;

  /// No description provided for @lobbyRequestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Your game request will be cancelled.'**
  String get lobbyRequestCancelled;

  /// No description provided for @lobbyLeaveRoomOf.
  ///
  /// In en, this message translates to:
  /// **'You will leave your {count}-player room.'**
  String lobbyLeaveRoomOf(int count);

  /// No description provided for @lobbyReadyAtStops.
  ///
  /// In en, this message translates to:
  /// **'You\'re ready at {amount}; that will stop.'**
  String lobbyReadyAtStops(String amount);

  /// No description provided for @lobbyReadyStops.
  ///
  /// In en, this message translates to:
  /// **'You\'re ready; that will stop.'**
  String get lobbyReadyStops;

  /// No description provided for @lobbyLeaveGame.
  ///
  /// In en, this message translates to:
  /// **'Leave {game}?'**
  String lobbyLeaveGame(String game);

  /// No description provided for @lobbyThenOpens.
  ///
  /// In en, this message translates to:
  /// **'{what} Then {game} opens.'**
  String lobbyThenOpens(String what, String game);

  /// No description provided for @commonStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get commonStay;

  /// No description provided for @lobbyLeaveAndPlay.
  ///
  /// In en, this message translates to:
  /// **'Leave and play {game}'**
  String lobbyLeaveAndPlay(String game);

  /// No description provided for @lobbyServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the server. Check your internet and try again.'**
  String get lobbyServerUnreachable;

  /// No description provided for @lobbyNoStakes.
  ///
  /// In en, this message translates to:
  /// **'No stakes are available for {game} right now.'**
  String lobbyNoStakes(String game);

  /// No description provided for @lobbyAnswerFirst.
  ///
  /// In en, this message translates to:
  /// **'Answer the request first.'**
  String get lobbyAnswerFirst;

  /// No description provided for @commonMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get commonMenu;

  /// No description provided for @lobbySwitchGameLabel.
  ///
  /// In en, this message translates to:
  /// **'{game}, switch game'**
  String lobbySwitchGameLabel(String game);

  /// No description provided for @lobbyPracticeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Practice with a bot (free)'**
  String get lobbyPracticeTooltip;

  /// No description provided for @commonMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get commonMore;

  /// No description provided for @lobbyJoinWithCode.
  ///
  /// In en, this message translates to:
  /// **'Join with a code'**
  String get lobbyJoinWithCode;

  /// No description provided for @lobbyInviteFriend.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend'**
  String get lobbyInviteFriend;

  /// No description provided for @lobbyHowToPlay.
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get lobbyHowToPlay;

  /// No description provided for @lobbyNeedToPlay.
  ///
  /// In en, this message translates to:
  /// **'You need {amount} to play {name}.'**
  String lobbyNeedToPlay(String amount, String name);

  /// No description provided for @addFunds.
  ///
  /// In en, this message translates to:
  /// **'Add funds'**
  String get addFunds;

  /// No description provided for @fundsShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Not enough balance'**
  String get fundsShortTitle;

  /// No description provided for @fundsShortText.
  ///
  /// In en, this message translates to:
  /// **'You need {need} more to play for {stake}. Your balance is {balance}.'**
  String fundsShortText(String need, String stake, String balance);

  /// No description provided for @fundsDepositAmount.
  ///
  /// In en, this message translates to:
  /// **'Deposit {amount}'**
  String fundsDepositAmount(String amount);

  /// No description provided for @depositToPlay.
  ///
  /// In en, this message translates to:
  /// **'Add at least {amount} to play. You\'ll go back to the game as soon as it\'s in your balance.'**
  String depositToPlay(String amount);

  /// No description provided for @lobbyNeedForRound.
  ///
  /// In en, this message translates to:
  /// **'You need {amount} for a round at this table.'**
  String lobbyNeedForRound(String amount);

  /// No description provided for @lobbyNeedToJoinRoom.
  ///
  /// In en, this message translates to:
  /// **'You need {amount} to join this room.'**
  String lobbyNeedToJoinRoom(String amount);

  /// No description provided for @reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get reconnecting;

  /// No description provided for @lobbySwitchGame.
  ///
  /// In en, this message translates to:
  /// **'Switch game'**
  String get lobbySwitchGame;

  /// No description provided for @lobbyHere.
  ///
  /// In en, this message translates to:
  /// **'Here'**
  String get lobbyHere;

  /// No description provided for @lobbyReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get lobbyReconnect;

  /// No description provided for @lobbyRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get lobbyRefresh;

  /// No description provided for @lobbyChatUnread.
  ///
  /// In en, this message translates to:
  /// **'Lobby chat, {count} unread'**
  String lobbyChatUnread(int count);

  /// No description provided for @lobbyChat.
  ///
  /// In en, this message translates to:
  /// **'Lobby chat'**
  String get lobbyChat;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @lobbyChatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Say hello to the lobby.'**
  String get lobbyChatEmpty;

  /// No description provided for @lobbyNoLiveRooms.
  ///
  /// In en, this message translates to:
  /// **'No live rooms yet'**
  String get lobbyNoLiveRooms;

  /// No description provided for @lobbyLiveRooms.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 live room · join any time} other{{count} live rooms · join any time}}'**
  String lobbyLiveRooms(int count);

  /// No description provided for @lobbyNoGroupGames.
  ///
  /// In en, this message translates to:
  /// **'No 3–4 player games yet'**
  String get lobbyNoGroupGames;

  /// No description provided for @lobbyWaitingForPlayers.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting for players'**
  String lobbyWaitingForPlayers(int count);

  /// No description provided for @lobbyCreateRoom.
  ///
  /// In en, this message translates to:
  /// **'Create room'**
  String get lobbyCreateRoom;

  /// No description provided for @lobbyGroupButton.
  ///
  /// In en, this message translates to:
  /// **'3–4 players'**
  String get lobbyGroupButton;

  /// No description provided for @lobbyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No one is ready yet'**
  String get lobbyEmptyTitle;

  /// No description provided for @lobbyEmptyRooms.
  ///
  /// In en, this message translates to:
  /// **'Tap \"I\'m ready\" below for 1v1, or 3–4 players above to play in a group.'**
  String get lobbyEmptyRooms;

  /// No description provided for @lobbyEmptyKarta.
  ///
  /// In en, this message translates to:
  /// **'Tap \"I\'m ready\" below for 1v1, or Create room above for 2–4 players.'**
  String get lobbyEmptyKarta;

  /// No description provided for @lobbyEmptyPlain.
  ///
  /// In en, this message translates to:
  /// **'Tap \"I\'m ready\" below so others can play you.'**
  String get lobbyEmptyPlain;

  /// No description provided for @commonYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get commonYou;

  /// No description provided for @nameYou.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String nameYou(String name);

  /// No description provided for @roomMorePlayers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 more player to start} other{{count} more players to start}}'**
  String roomMorePlayers(int count);

  /// No description provided for @roomYours.
  ///
  /// In en, this message translates to:
  /// **'Your room'**
  String get roomYours;

  /// No description provided for @roomLabel.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get roomLabel;

  /// No description provided for @roomPlayersOf.
  ///
  /// In en, this message translates to:
  /// **'{count} of {seats} players'**
  String roomPlayersOf(int count, int seats);

  /// No description provided for @commonLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get commonLeave;

  /// No description provided for @commonJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get commonJoin;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @playerInRequest.
  ///
  /// In en, this message translates to:
  /// **'In a request'**
  String get playerInRequest;

  /// No description provided for @playerBrowsing.
  ///
  /// In en, this message translates to:
  /// **'Browsing'**
  String get playerBrowsing;

  /// No description provided for @playerMessage.
  ///
  /// In en, this message translates to:
  /// **'Message {name}'**
  String playerMessage(String name);

  /// No description provided for @playButton.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playButton;

  /// No description provided for @playerReady.
  ///
  /// In en, this message translates to:
  /// **'ready'**
  String get playerReady;

  /// No description provided for @playerPlaysColor.
  ///
  /// In en, this message translates to:
  /// **'plays {color}'**
  String playerPlaysColor(String color);

  /// No description provided for @playerYouWouldPlay.
  ///
  /// In en, this message translates to:
  /// **'you would play {color}'**
  String playerYouWouldPlay(String color);

  /// No description provided for @readyLabel.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get readyLabel;

  /// No description provided for @readyNow.
  ///
  /// In en, this message translates to:
  /// **'Ready now'**
  String get readyNow;

  /// No description provided for @readyMinutes.
  ///
  /// In en, this message translates to:
  /// **'Ready {minutes}m'**
  String readyMinutes(int minutes);

  /// No description provided for @panelShow.
  ///
  /// In en, this message translates to:
  /// **'Show the panel'**
  String get panelShow;

  /// No description provided for @panelHide.
  ///
  /// In en, this message translates to:
  /// **'Hide the panel'**
  String get panelHide;

  /// No description provided for @imReady.
  ///
  /// In en, this message translates to:
  /// **'I\'m ready'**
  String get imReady;

  /// No description provided for @imReadyAt.
  ///
  /// In en, this message translates to:
  /// **'I\'m ready · {amount}'**
  String imReadyAt(String amount);

  /// No description provided for @autoMatchOn.
  ///
  /// In en, this message translates to:
  /// **'Auto-match on'**
  String get autoMatchOn;

  /// No description provided for @winnerGets.
  ///
  /// In en, this message translates to:
  /// **'Winner gets {amount}'**
  String winnerGets(String amount);

  /// No description provided for @winnerGetsLabel.
  ///
  /// In en, this message translates to:
  /// **'Winner gets'**
  String get winnerGetsLabel;

  /// No description provided for @secondsPerMove.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s per move'**
  String secondsPerMove(int seconds);

  /// No description provided for @readyRequestOpen.
  ///
  /// In en, this message translates to:
  /// **'A request is open…'**
  String get readyRequestOpen;

  /// No description provided for @readyWaitingFill.
  ///
  /// In en, this message translates to:
  /// **'Waiting for players {fill}/{seats}'**
  String readyWaitingFill(int fill, int seats);

  /// No description provided for @readyLooking.
  ///
  /// In en, this message translates to:
  /// **'Looking for a player…'**
  String get readyLooking;

  /// No description provided for @readyWaitingSomeone.
  ///
  /// In en, this message translates to:
  /// **'Waiting for someone to play you'**
  String get readyWaitingSomeone;

  /// No description provided for @readyYoureReady.
  ///
  /// In en, this message translates to:
  /// **'You\'re ready. {status}'**
  String readyYoureReady(String status);

  /// No description provided for @colorRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get colorRandom;

  /// No description provided for @seatsInLabel.
  ///
  /// In en, this message translates to:
  /// **'{filled} of {seats} players in'**
  String seatsInLabel(int filled, int seats);

  /// No description provided for @tableRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Table, {seated} of {seats} seats, {amount} a round, {names}'**
  String tableRowLabel(int seated, int seats, String amount, String names);

  /// No description provided for @roomOfHost.
  ///
  /// In en, this message translates to:
  /// **'{host}\'s room'**
  String roomOfHost(String host);

  /// No description provided for @roomWaitingToStart.
  ///
  /// In en, this message translates to:
  /// **'Waiting to start'**
  String get roomWaitingToStart;

  /// No description provided for @roundNumber.
  ///
  /// In en, this message translates to:
  /// **'Round {round}'**
  String roundNumber(int round);

  /// No description provided for @stakeAddFundsToPlay.
  ///
  /// In en, this message translates to:
  /// **'add funds to play'**
  String get stakeAddFundsToPlay;

  /// No description provided for @otherAmount.
  ///
  /// In en, this message translates to:
  /// **'Other amount'**
  String get otherAmount;

  /// No description provided for @stakeSmallest.
  ///
  /// In en, this message translates to:
  /// **'The smallest stake is {amount} ETB.'**
  String stakeSmallest(int amount);

  /// No description provided for @stakeLargest.
  ///
  /// In en, this message translates to:
  /// **'The largest stake is {amount}.'**
  String stakeLargest(String amount);

  /// No description provided for @stakeYourBalance.
  ///
  /// In en, this message translates to:
  /// **'Your balance is {amount}.'**
  String stakeYourBalance(String amount);

  /// No description provided for @stakeAnyAmountTitle.
  ///
  /// In en, this message translates to:
  /// **'Play for any amount'**
  String get stakeAnyAmountTitle;

  /// No description provided for @stakeAnyAmountText.
  ///
  /// In en, this message translates to:
  /// **'Your stake shows in the lobby for everyone. Anyone ready at this amount can play you.'**
  String get stakeAnyAmountText;

  /// No description provided for @balanceAmount.
  ///
  /// In en, this message translates to:
  /// **'Balance {amount}'**
  String balanceAmount(String amount);

  /// No description provided for @amountEtb.
  ///
  /// In en, this message translates to:
  /// **'{amount} ETB'**
  String amountEtb(int amount);

  /// No description provided for @playForAmount.
  ///
  /// In en, this message translates to:
  /// **'Play for {amount}'**
  String playForAmount(String amount);

  /// No description provided for @enterAnAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get enterAnAmount;

  /// No description provided for @createARoom.
  ///
  /// In en, this message translates to:
  /// **'Create a room'**
  String get createARoom;

  /// No description provided for @roomStartsWhen.
  ///
  /// In en, this message translates to:
  /// **'It starts when {count} players are in. Nothing is paid until it starts.'**
  String roomStartsWhen(int count);

  /// No description provided for @roomGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get roomGoal;

  /// No description provided for @roomYourColour.
  ///
  /// In en, this message translates to:
  /// **'Your colour'**
  String get roomYourColour;

  /// No description provided for @stakeLabel.
  ///
  /// In en, this message translates to:
  /// **'Stake'**
  String get stakeLabel;

  /// No description provided for @prizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Prize'**
  String get prizeLabel;

  /// No description provided for @joinHostRoomCount.
  ///
  /// In en, this message translates to:
  /// **'Join {host}\'s room {count}/{seats}'**
  String joinHostRoomCount(String host, int count, int seats);

  /// No description provided for @kartaCreateRoomText.
  ///
  /// In en, this message translates to:
  /// **'You deal first. Players join any time while a seat is free; you start once someone is in (it starts by itself when full). Each round pays at once: the winner keeps dealing, the next in line chooses.'**
  String get kartaCreateRoomText;

  /// No description provided for @roomSeats.
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get roomSeats;

  /// No description provided for @stakePerRound.
  ///
  /// In en, this message translates to:
  /// **'Stake per round'**
  String get stakePerRound;

  /// No description provided for @eachRoundWinnerGets.
  ///
  /// In en, this message translates to:
  /// **'Each round, the winner gets'**
  String get eachRoundWinnerGets;

  /// No description provided for @createRoomSeats.
  ///
  /// In en, this message translates to:
  /// **'Create room · {seats} seats'**
  String createRoomSeats(int seats);

  /// No description provided for @joinHostRoomQ.
  ///
  /// In en, this message translates to:
  /// **'Join {host}\'s room?'**
  String joinHostRoomQ(String host);

  /// No description provided for @joinRoomText.
  ///
  /// In en, this message translates to:
  /// **'{count} of {seats} are in. It starts when {seats} players are in; your stake is paid only then. You can leave until it starts.'**
  String joinRoomText(int count, int seats);

  /// No description provided for @joinAmount.
  ///
  /// In en, this message translates to:
  /// **'Join · {amount}'**
  String joinAmount(String amount);

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @inviteText.
  ///
  /// In en, this message translates to:
  /// **'Send this code to your friend. They enter it under \"Got a code from a friend?\" and the match starts.'**
  String get inviteText;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get copyCode;

  /// No description provided for @cancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get cancelling;

  /// No description provided for @cancelInvite.
  ///
  /// In en, this message translates to:
  /// **'Cancel invite'**
  String get cancelInvite;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get codeCopied;

  /// No description provided for @termGameType.
  ///
  /// In en, this message translates to:
  /// **'game type'**
  String get termGameType;

  /// No description provided for @termStake.
  ///
  /// In en, this message translates to:
  /// **'stake'**
  String get termStake;

  /// No description provided for @termGoal.
  ///
  /// In en, this message translates to:
  /// **'goal'**
  String get termGoal;

  /// No description provided for @playNameForAmount.
  ///
  /// In en, this message translates to:
  /// **'Play {name} for {amount}?'**
  String playNameForAmount(String name, String amount);

  /// No description provided for @theirTypeTerms.
  ///
  /// In en, this message translates to:
  /// **'{name} plays {type}: {rule} You play on their terms ({terms}).'**
  String theirTypeTerms(String name, String type, String rule, String terms);

  /// No description provided for @theirTerms.
  ///
  /// In en, this message translates to:
  /// **'You play on {name}\'s terms ({terms}).'**
  String theirTerms(String name, String terms);

  /// No description provided for @leaveLobbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the lobby?'**
  String get leaveLobbyTitle;

  /// No description provided for @leaveLobbyText.
  ///
  /// In en, this message translates to:
  /// **'Other players will no longer see you as ready.'**
  String get leaveLobbyText;

  /// No description provided for @joinCouldNot.
  ///
  /// In en, this message translates to:
  /// **'Could not join. Check your connection.'**
  String get joinCouldNot;

  /// No description provided for @joinCodeText.
  ///
  /// In en, this message translates to:
  /// **'Enter the code your friend sent. The match starts right away.'**
  String get joinCodeText;

  /// No description provided for @joinMatch.
  ///
  /// In en, this message translates to:
  /// **'Join match'**
  String get joinMatch;

  /// No description provided for @lobbyOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the lobby. Check your connection.'**
  String get lobbyOpenFailed;

  /// No description provided for @lobbyJoinTableFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not join the table.'**
  String get lobbyJoinTableFailed;

  /// No description provided for @lobbyRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the request.'**
  String get lobbyRequestFailed;

  /// No description provided for @lobbyInviteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create an invite.'**
  String get lobbyInviteFailed;

  /// No description provided for @inviteNotFound.
  ///
  /// In en, this message translates to:
  /// **'That code does not exist or has expired.'**
  String get inviteNotFound;

  /// No description provided for @inviteGone.
  ///
  /// In en, this message translates to:
  /// **'That invite is no longer available.'**
  String get inviteGone;

  /// No description provided for @inviteSelf.
  ///
  /// In en, this message translates to:
  /// **'This is your own invite code.'**
  String get inviteSelf;

  /// No description provided for @inviteLowBalance.
  ///
  /// In en, this message translates to:
  /// **'Your balance is below the stake for this game.'**
  String get inviteLowBalance;

  /// No description provided for @chatSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send message.'**
  String get chatSendFailed;

  /// No description provided for @errorTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errorTryAgain;

  /// No description provided for @errLowBalance.
  ///
  /// In en, this message translates to:
  /// **'Your balance is below this stake. Add funds to play.'**
  String get errLowBalance;

  /// No description provided for @errActiveMatch.
  ///
  /// In en, this message translates to:
  /// **'Finish your current match first.'**
  String get errActiveMatch;

  /// No description provided for @errTargetNotReady.
  ///
  /// In en, this message translates to:
  /// **'That player is no longer ready.'**
  String get errTargetNotReady;

  /// No description provided for @errUserBusy.
  ///
  /// In en, this message translates to:
  /// **'That player is already in another request.'**
  String get errUserBusy;

  /// No description provided for @errLobbyRejoin.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting to the lobby…'**
  String get errLobbyRejoin;

  /// No description provided for @errRequestExpired.
  ///
  /// In en, this message translates to:
  /// **'The request expired.'**
  String get errRequestExpired;

  /// No description provided for @errRequestClosed.
  ///
  /// In en, this message translates to:
  /// **'That request is no longer open.'**
  String get errRequestClosed;

  /// No description provided for @errTableAutoOnly.
  ///
  /// In en, this message translates to:
  /// **'This table fills by itself: tap I\'m ready.'**
  String get errTableAutoOnly;

  /// No description provided for @errTableFull.
  ///
  /// In en, this message translates to:
  /// **'That table just filled up.'**
  String get errTableFull;

  /// No description provided for @errTableClosed.
  ///
  /// In en, this message translates to:
  /// **'That table has closed.'**
  String get errTableClosed;

  /// No description provided for @errAlreadySeated.
  ///
  /// In en, this message translates to:
  /// **'You are already at a table.'**
  String get errAlreadySeated;

  /// No description provided for @errRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Slow down a little and try again.'**
  String get errRateLimited;

  /// No description provided for @errSlowConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection is slow. Try again in a moment.'**
  String get errSlowConnection;

  /// No description provided for @hubStorageFailed.
  ///
  /// In en, this message translates to:
  /// **'Session storage failed in the browser. Log out and sign in again.'**
  String get hubStorageFailed;

  /// No description provided for @hubLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load games right now.'**
  String get hubLoadFailed;

  /// No description provided for @tableOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the table.'**
  String get tableOpenFailed;

  /// No description provided for @tableOpenFailedConnection.
  ///
  /// In en, this message translates to:
  /// **'Could not open the table. Check your connection.'**
  String get tableOpenFailedConnection;

  /// No description provided for @slowConnectionTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Slow connection. Try again.'**
  String get slowConnectionTryAgain;

  /// No description provided for @tableEndedBalance.
  ///
  /// In en, this message translates to:
  /// **'You left the table: your balance is below the stake.'**
  String get tableEndedBalance;

  /// No description provided for @tableEndedOffline.
  ///
  /// In en, this message translates to:
  /// **'You left the table because you were offline.'**
  String get tableEndedOffline;

  /// No description provided for @tableEndedLeft.
  ///
  /// In en, this message translates to:
  /// **'You left the table.'**
  String get tableEndedLeft;

  /// No description provided for @tableEndedClosed.
  ///
  /// In en, this message translates to:
  /// **'The table has closed: not enough players.'**
  String get tableEndedClosed;

  /// No description provided for @tableErrStake.
  ///
  /// In en, this message translates to:
  /// **'Choose another stake.'**
  String get tableErrStake;

  /// No description provided for @tableErrClosed.
  ///
  /// In en, this message translates to:
  /// **'This table has closed.'**
  String get tableErrClosed;

  /// No description provided for @tableErrCannotStart.
  ///
  /// In en, this message translates to:
  /// **'Wait for at least one more player.'**
  String get tableErrCannotStart;

  /// No description provided for @tableErrSeats.
  ///
  /// In en, this message translates to:
  /// **'Choose 2 to 4 seats.'**
  String get tableErrSeats;

  /// No description provided for @tableErrFull.
  ///
  /// In en, this message translates to:
  /// **'This room is full.'**
  String get tableErrFull;

  /// No description provided for @tableErrWholeBirr.
  ///
  /// In en, this message translates to:
  /// **'Choose a whole amount in birr.'**
  String get tableErrWholeBirr;

  /// No description provided for @tableErrBalance.
  ///
  /// In en, this message translates to:
  /// **'Your balance is too low for that.'**
  String get tableErrBalance;

  /// No description provided for @tableErrActiveMatch.
  ///
  /// In en, this message translates to:
  /// **'Finish your match first.'**
  String get tableErrActiveMatch;

  /// No description provided for @tableErrUpdateApp.
  ///
  /// In en, this message translates to:
  /// **'Update the app to play in Karta rooms.'**
  String get tableErrUpdateApp;

  /// No description provided for @tableErrCallOpen.
  ///
  /// In en, this message translates to:
  /// **'A call is already open. Answer it first.'**
  String get tableErrCallOpen;

  /// No description provided for @tableErrCallUsed.
  ///
  /// In en, this message translates to:
  /// **'You already called this round.'**
  String get tableErrCallUsed;

  /// No description provided for @tableErrSittingOut.
  ///
  /// In en, this message translates to:
  /// **'Tap I\'m in to call a stake.'**
  String get tableErrSittingOut;

  /// No description provided for @tableErrNoCall.
  ///
  /// In en, this message translates to:
  /// **'That call is already decided.'**
  String get tableErrNoCall;

  /// No description provided for @tableErrInRound.
  ///
  /// In en, this message translates to:
  /// **'Finish this round first.'**
  String get tableErrInRound;

  /// No description provided for @tableErrNeedTwo.
  ///
  /// In en, this message translates to:
  /// **'Two players must stay in.'**
  String get tableErrNeedTwo;

  /// No description provided for @tableErrNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Start the room first.'**
  String get tableErrNotStarted;

  /// No description provided for @tableErrPractice.
  ///
  /// In en, this message translates to:
  /// **'Practice has no stakes.'**
  String get tableErrPractice;

  /// No description provided for @tableErrSideClosed.
  ///
  /// In en, this message translates to:
  /// **'Stakes open between rounds, before any card is turned.'**
  String get tableErrSideClosed;

  /// No description provided for @tableErrSideGone.
  ///
  /// In en, this message translates to:
  /// **'That offer is no longer open.'**
  String get tableErrSideGone;

  /// No description provided for @tableErrSideSameSide.
  ///
  /// In en, this message translates to:
  /// **'You are on the same side as that offer.'**
  String get tableErrSideSameSide;

  /// No description provided for @tableErrSideOneOffer.
  ///
  /// In en, this message translates to:
  /// **'You already have an open offer.'**
  String get tableErrSideOneOffer;

  /// No description provided for @tableErrSideInvalid.
  ///
  /// In en, this message translates to:
  /// **'That stake is not possible.'**
  String get tableErrSideInvalid;

  /// No description provided for @opponent.
  ///
  /// In en, this message translates to:
  /// **'Opponent'**
  String get opponent;

  /// No description provided for @matchJoinFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not join this match. Check your connection and try again.'**
  String get matchJoinFailed;

  /// No description provided for @matchRecoveryPending.
  ///
  /// In en, this message translates to:
  /// **'Connection restored, but match recovery is still pending.'**
  String get matchRecoveryPending;

  /// No description provided for @matchNotYourTurn.
  ///
  /// In en, this message translates to:
  /// **'It is not your turn.'**
  String get matchNotYourTurn;

  /// No description provided for @matchNotPossible.
  ///
  /// In en, this message translates to:
  /// **'That is not possible right now.'**
  String get matchNotPossible;

  /// No description provided for @matchSyncing.
  ///
  /// In en, this message translates to:
  /// **'The table changed. Syncing…'**
  String get matchSyncing;

  /// No description provided for @kartaOnlyDealerShuffles.
  ///
  /// In en, this message translates to:
  /// **'Only the dealer shuffles.'**
  String get kartaOnlyDealerShuffles;

  /// No description provided for @kartaNoShufflesLeft.
  ///
  /// In en, this message translates to:
  /// **'No shuffles left this round.'**
  String get kartaNoShufflesLeft;

  /// No description provided for @matchRejoining.
  ///
  /// In en, this message translates to:
  /// **'Rejoining the match room…'**
  String get matchRejoining;

  /// No description provided for @matchEnded.
  ///
  /// In en, this message translates to:
  /// **'This match has ended.'**
  String get matchEnded;

  /// No description provided for @matchMoveNotSent.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting… your move was not sent.'**
  String get matchMoveNotSent;

  /// No description provided for @matchSlowSyncing.
  ///
  /// In en, this message translates to:
  /// **'Slow connection. Syncing the table…'**
  String get matchSlowSyncing;

  /// No description provided for @matchRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'The game request failed.'**
  String get matchRequestFailed;

  /// No description provided for @kartaRankLabel.
  ///
  /// In en, this message translates to:
  /// **'Rank {rank}'**
  String kartaRankLabel(String rank);

  /// No description provided for @kartaCardLabel.
  ///
  /// In en, this message translates to:
  /// **'{rank} of {suit}'**
  String kartaCardLabel(String rank, String suit);

  /// No description provided for @suitSpades.
  ///
  /// In en, this message translates to:
  /// **'spades'**
  String get suitSpades;

  /// No description provided for @suitHearts.
  ///
  /// In en, this message translates to:
  /// **'hearts'**
  String get suitHearts;

  /// No description provided for @suitDiamonds.
  ///
  /// In en, this message translates to:
  /// **'diamonds'**
  String get suitDiamonds;

  /// No description provided for @suitClubs.
  ///
  /// In en, this message translates to:
  /// **'clubs'**
  String get suitClubs;

  /// No description provided for @backToLobby.
  ///
  /// In en, this message translates to:
  /// **'Back to the lobby'**
  String get backToLobby;

  /// No description provided for @kartaRoundStartsSoon.
  ///
  /// In en, this message translates to:
  /// **'Round {round} starts soon…'**
  String kartaRoundStartsSoon(int round);

  /// No description provided for @kartaSeatingNext.
  ///
  /// In en, this message translates to:
  /// **'Seating the next round…'**
  String get kartaSeatingNext;

  /// No description provided for @leavePracticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave practice?'**
  String get leavePracticeTitle;

  /// No description provided for @leavePracticeText.
  ///
  /// In en, this message translates to:
  /// **'The practice room closes. Nothing is taken from your wallet.'**
  String get leavePracticeText;

  /// No description provided for @leaveRoomTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the room?'**
  String get leaveRoomTitle;

  /// No description provided for @leaveRoomNotStarted.
  ///
  /// In en, this message translates to:
  /// **'The game hasn\'t started, so nothing is taken from your wallet.'**
  String get leaveRoomNotStarted;

  /// No description provided for @leaveRoomSittingOut.
  ///
  /// In en, this message translates to:
  /// **'You\'re sitting out, so nothing is taken from your wallet.'**
  String get leaveRoomSittingOut;

  /// No description provided for @leaveTableTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the table?'**
  String get leaveTableTitle;

  /// No description provided for @leaveTableInRound.
  ///
  /// In en, this message translates to:
  /// **'You are playing this round: leaving loses its stake ({amount}).'**
  String leaveTableInRound(String amount);

  /// No description provided for @leaveQueueTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the queue?'**
  String get leaveQueueTitle;

  /// No description provided for @leaveQueueText.
  ///
  /// In en, this message translates to:
  /// **'You are waiting your turn, so nothing is taken from your wallet. Unmatched side stakes come back to you.'**
  String get leaveQueueText;

  /// No description provided for @commonWait.
  ///
  /// In en, this message translates to:
  /// **'Wait'**
  String get commonWait;

  /// No description provided for @kartaYouHost.
  ///
  /// In en, this message translates to:
  /// **'You host this room · you deal first'**
  String get kartaYouHost;

  /// No description provided for @kartaYouChooseFirst.
  ///
  /// In en, this message translates to:
  /// **'You choose first when the game starts'**
  String get kartaYouChooseFirst;

  /// No description provided for @kartaYourPlace.
  ///
  /// In en, this message translates to:
  /// **'You\'re {place} in line'**
  String kartaYourPlace(String place);

  /// No description provided for @kartaSittingOutTapIn.
  ///
  /// In en, this message translates to:
  /// **'You\'re sitting out · tap I\'m in to play'**
  String get kartaSittingOutTapIn;

  /// No description provided for @kartaYouDealRound.
  ///
  /// In en, this message translates to:
  /// **'You deal this round'**
  String get kartaYouDealRound;

  /// No description provided for @kartaYouDealFirst.
  ///
  /// In en, this message translates to:
  /// **'You deal first'**
  String get kartaYouDealFirst;

  /// No description provided for @kartaYouWonDealNext.
  ///
  /// In en, this message translates to:
  /// **'You won: you deal next'**
  String get kartaYouWonDealNext;

  /// No description provided for @kartaYouReceive.
  ///
  /// In en, this message translates to:
  /// **'You receive this round'**
  String get kartaYouReceive;

  /// No description provided for @kartaYouChooseNext.
  ///
  /// In en, this message translates to:
  /// **'You choose next round'**
  String get kartaYouChooseNext;

  /// No description provided for @kartaYouPlayNextWatching.
  ///
  /// In en, this message translates to:
  /// **'You play next · watching'**
  String get kartaYouPlayNextWatching;

  /// No description provided for @kartaYourPlaceWatching.
  ///
  /// In en, this message translates to:
  /// **'You\'re {place} in line · watching'**
  String kartaYourPlaceWatching(String place);

  /// No description provided for @kartaSittingOutFree.
  ///
  /// In en, this message translates to:
  /// **'You\'re sitting out · watching for free'**
  String get kartaSittingOutFree;

  /// No description provided for @kartaTopUpKeepSeat.
  ///
  /// In en, this message translates to:
  /// **'Your balance is below the {stake} stake. Top up within {time} to keep your seat; you\'ll be back in line by yourself.'**
  String kartaTopUpKeepSeat(String stake, String time);

  /// No description provided for @kartaLowBalanceNext.
  ///
  /// In en, this message translates to:
  /// **'The next round needs {stake}; you have {balance}. Top up to keep playing.'**
  String kartaLowBalanceNext(String stake, String balance);

  /// No description provided for @practice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practice;

  /// No description provided for @waitingForPlayers.
  ///
  /// In en, this message translates to:
  /// **'Waiting for players'**
  String get waitingForPlayers;

  /// No description provided for @stakePerRoundAmount.
  ///
  /// In en, this message translates to:
  /// **'Stake per round {amount}'**
  String stakePerRoundAmount(String amount);

  /// No description provided for @kartaCallNewStake.
  ///
  /// In en, this message translates to:
  /// **'Call a new stake'**
  String get kartaCallNewStake;

  /// No description provided for @seatStarter.
  ///
  /// In en, this message translates to:
  /// **'STARTER'**
  String get seatStarter;

  /// No description provided for @seatReceiver.
  ///
  /// In en, this message translates to:
  /// **'RECEIVER'**
  String get seatReceiver;

  /// No description provided for @seatChooser.
  ///
  /// In en, this message translates to:
  /// **'CHOOSER'**
  String get seatChooser;

  /// No description provided for @seatSittingOut.
  ///
  /// In en, this message translates to:
  /// **'SITTING OUT'**
  String get seatSittingOut;

  /// No description provided for @seatFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get seatFree;

  /// No description provided for @seatSeat.
  ///
  /// In en, this message translates to:
  /// **'SEAT'**
  String get seatSeat;

  /// No description provided for @kartaImInAmount.
  ///
  /// In en, this message translates to:
  /// **'I\'m in · {amount}'**
  String kartaImInAmount(String amount);

  /// No description provided for @kartaSitOut.
  ///
  /// In en, this message translates to:
  /// **'Sit out'**
  String get kartaSitOut;

  /// No description provided for @kartaWonRound.
  ///
  /// In en, this message translates to:
  /// **'{name} won round {round} · +{amount}'**
  String kartaWonRound(String name, int round, String amount);

  /// No description provided for @callNotAnswered.
  ///
  /// In en, this message translates to:
  /// **'not answered'**
  String get callNotAnswered;

  /// No description provided for @callIn.
  ///
  /// In en, this message translates to:
  /// **'in'**
  String get callIn;

  /// No description provided for @callOut.
  ///
  /// In en, this message translates to:
  /// **'out'**
  String get callOut;

  /// No description provided for @callDecidedAfterRound.
  ///
  /// In en, this message translates to:
  /// **'Decided after this round'**
  String get callDecidedAfterRound;

  /// No description provided for @callAnswersCloseIn.
  ///
  /// In en, this message translates to:
  /// **'Answers close in {seconds}s'**
  String callAnswersCloseIn(int seconds);

  /// No description provided for @callDeciding.
  ///
  /// In en, this message translates to:
  /// **'Deciding…'**
  String get callDeciding;

  /// No description provided for @callTitleMine.
  ///
  /// In en, this message translates to:
  /// **'You call {amount} {arrow}'**
  String callTitleMine(String amount, String arrow);

  /// No description provided for @callTitleOther.
  ///
  /// In en, this message translates to:
  /// **'{name} calls {amount} {arrow}'**
  String callTitleOther(String name, String amount, String arrow);

  /// No description provided for @callAnsweredOf.
  ///
  /// In en, this message translates to:
  /// **'{answered} of {total} answered · {when}'**
  String callAnsweredOf(int answered, int total, String when);

  /// No description provided for @callAreYouIn.
  ///
  /// In en, this message translates to:
  /// **'Are you in from the next round? · {when}'**
  String callAreYouIn(String when);

  /// No description provided for @callYoureIn.
  ///
  /// In en, this message translates to:
  /// **'You\'re in at {amount} · {when}'**
  String callYoureIn(String amount, String when);

  /// No description provided for @callYoureOut.
  ///
  /// In en, this message translates to:
  /// **'You\'re out: you sit out if it passes · {when}'**
  String callYoureOut(String when);

  /// No description provided for @callChangeToOut.
  ///
  /// In en, this message translates to:
  /// **'Change to Out'**
  String get callChangeToOut;

  /// No description provided for @callOutButton.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get callOutButton;

  /// No description provided for @callResultPassed.
  ///
  /// In en, this message translates to:
  /// **'Stake is now {amount}'**
  String callResultPassed(String amount);

  /// No description provided for @callResultSitOut.
  ///
  /// In en, this message translates to:
  /// **'{names} sit out'**
  String callResultSitOut(String names);

  /// No description provided for @callResultFailed.
  ///
  /// In en, this message translates to:
  /// **'The call for {amount} didn\'t pass · the stake stays {stake}'**
  String callResultFailed(String amount, String stake);

  /// No description provided for @youLower.
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get youLower;

  /// No description provided for @gapWaitingAnswers.
  ///
  /// In en, this message translates to:
  /// **'Waiting for answers · {seconds}s'**
  String gapWaitingAnswers(int seconds);

  /// No description provided for @gapRoundIn.
  ///
  /// In en, this message translates to:
  /// **'Round {round} in {seconds}s'**
  String gapRoundIn(int round, int seconds);

  /// No description provided for @gapRoundStarting.
  ///
  /// In en, this message translates to:
  /// **'Round {round} is starting…'**
  String gapRoundStarting(int round);

  /// No description provided for @openWaitingPlayers.
  ///
  /// In en, this message translates to:
  /// **'Waiting for players · {seated}/{seats}'**
  String openWaitingPlayers(int seated, int seats);

  /// No description provided for @openHostAlone.
  ///
  /// In en, this message translates to:
  /// **'Others join from the Karta lobby. Start once someone has joined.'**
  String get openHostAlone;

  /// No description provided for @openHostStartOrWait.
  ///
  /// In en, this message translates to:
  /// **'Start now, or wait: it starts by itself when {count, plural, =1{one more joins} other{{count} more join}}.'**
  String openHostStartOrWait(int count);

  /// No description provided for @openWaitingHost.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {host} to start. It starts by itself when the room is full.'**
  String openWaitingHost(String host);

  /// No description provided for @openEachRound.
  ///
  /// In en, this message translates to:
  /// **'Each round: {stake} each · the winner gets {prize}'**
  String openEachRound(String stake, String prize);

  /// No description provided for @startButton.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startButton;

  /// No description provided for @leaveTheRoom.
  ///
  /// In en, this message translates to:
  /// **'Leave the room'**
  String get leaveTheRoom;

  /// No description provided for @stakesOnVs.
  ///
  /// In en, this message translates to:
  /// **'Stakes on {a} vs {b}'**
  String stakesOnVs(String a, String b);

  /// No description provided for @stakesRound.
  ///
  /// In en, this message translates to:
  /// **'Stakes · round {round}'**
  String stakesRound(int round);

  /// No description provided for @offerAStake.
  ///
  /// In en, this message translates to:
  /// **'Offer a stake'**
  String get offerAStake;

  /// No description provided for @sideStakesWon.
  ///
  /// In en, this message translates to:
  /// **'Your side stakes: +{amount}'**
  String sideStakesWon(String amount);

  /// No description provided for @sideStakesLost.
  ///
  /// In en, this message translates to:
  /// **'Your side stakes: −{amount}'**
  String sideStakesLost(String amount);

  /// No description provided for @sideStakesHint.
  ///
  /// In en, this message translates to:
  /// **'Back a player of the next round; someone on the other side matches it.'**
  String get sideStakesHint;

  /// No description provided for @sideStakesNone.
  ///
  /// In en, this message translates to:
  /// **'No side stakes this round.'**
  String get sideStakesNone;

  /// No description provided for @sideBackMine.
  ///
  /// In en, this message translates to:
  /// **'{backer} back {backed} · {amount}'**
  String sideBackMine(String backer, String backed, String amount);

  /// No description provided for @sideBackOther.
  ///
  /// In en, this message translates to:
  /// **'{backer} backs {backed} · {amount}'**
  String sideBackOther(String backer, String backed, String amount);

  /// No description provided for @sideMatchedBy.
  ///
  /// In en, this message translates to:
  /// **'matched by {taker} on {opposed}'**
  String sideMatchedBy(String taker, String opposed);

  /// No description provided for @sideYouWon.
  ///
  /// In en, this message translates to:
  /// **'you won +{amount}'**
  String sideYouWon(String amount);

  /// No description provided for @sideYouLost.
  ///
  /// In en, this message translates to:
  /// **'you lost {amount}'**
  String sideYouLost(String amount);

  /// No description provided for @sideWon.
  ///
  /// In en, this message translates to:
  /// **'{name} won'**
  String sideWon(String name);

  /// No description provided for @sideReturned.
  ///
  /// In en, this message translates to:
  /// **'returned'**
  String get sideReturned;

  /// No description provided for @sideOpen.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get sideOpen;

  /// No description provided for @withdrawButton.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get withdrawButton;

  /// No description provided for @sideMatchOn.
  ///
  /// In en, this message translates to:
  /// **'Match on {name}'**
  String sideMatchOn(String name);

  /// No description provided for @callSheetText.
  ///
  /// In en, this message translates to:
  /// **'Now {amount} a round. Everyone says In or Out; with two or more In it starts next round, and those Out sit out for free.'**
  String callSheetText(String amount);

  /// No description provided for @otherAmountEtb.
  ///
  /// In en, this message translates to:
  /// **'Other amount (ETB)'**
  String get otherAmountEtb;

  /// No description provided for @callButton.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callButton;

  /// No description provided for @offerSheetText.
  ///
  /// In en, this message translates to:
  /// **'Back a player of the next round. Someone backing the other player matches it; whoever backed the winner takes both. Unmatched offers come back.'**
  String get offerSheetText;

  /// No description provided for @offerDeals.
  ///
  /// In en, this message translates to:
  /// **'{name} (deals)'**
  String offerDeals(String name);

  /// No description provided for @offerChooses.
  ///
  /// In en, this message translates to:
  /// **'{name} (chooses)'**
  String offerChooses(String name);

  /// No description provided for @chooseAnAmount.
  ///
  /// In en, this message translates to:
  /// **'Choose an amount'**
  String get chooseAnAmount;

  /// No description provided for @offerAmountOn.
  ///
  /// In en, this message translates to:
  /// **'Offer {amount} on {name}'**
  String offerAmountOn(String amount, String name);

  /// No description provided for @autoPlayedMe.
  ///
  /// In en, this message translates to:
  /// **'Time ran out, so we played for you ({strikes}/{max}).'**
  String autoPlayedMe(int strikes, int max);

  /// No description provided for @autoPlayedOther.
  ///
  /// In en, this message translates to:
  /// **'{name} is away, auto-played.'**
  String autoPlayedOther(String name);

  /// No description provided for @nextRoundStarting.
  ///
  /// In en, this message translates to:
  /// **'Next round starting…'**
  String get nextRoundStarting;

  /// No description provided for @viewResult.
  ///
  /// In en, this message translates to:
  /// **'View result'**
  String get viewResult;

  /// No description provided for @kartaChoosingRank.
  ///
  /// In en, this message translates to:
  /// **'{name} is choosing a rank…'**
  String kartaChoosingRank(String name);

  /// No description provided for @kartaDealsForYou.
  ///
  /// In en, this message translates to:
  /// **'{name} deals · next card for you'**
  String kartaDealsForYou(String name);

  /// No description provided for @kartaDealsFor.
  ///
  /// In en, this message translates to:
  /// **'{name} deals · next card for {receiver}'**
  String kartaDealsFor(String name, String receiver);

  /// No description provided for @youWonBig.
  ///
  /// In en, this message translates to:
  /// **'YOU WON!'**
  String get youWonBig;

  /// No description provided for @nameWonBig.
  ///
  /// In en, this message translates to:
  /// **'{name} WON'**
  String nameWonBig(String name);

  /// No description provided for @byResignation.
  ///
  /// In en, this message translates to:
  /// **'By resignation'**
  String get byResignation;

  /// No description provided for @fairDeck.
  ///
  /// In en, this message translates to:
  /// **'Fair deck'**
  String get fairDeck;

  /// No description provided for @fairDeckSealed.
  ///
  /// In en, this message translates to:
  /// **'Sealed before the call: {hash}…'**
  String fairDeckSealed(String hash);

  /// No description provided for @syncGame.
  ///
  /// In en, this message translates to:
  /// **'Sync game'**
  String get syncGame;

  /// No description provided for @resign.
  ///
  /// In en, this message translates to:
  /// **'Resign'**
  String get resign;

  /// No description provided for @kartaRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Karta Lat Lat'**
  String get kartaRulesTitle;

  /// No description provided for @kartaRuleChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a rank'**
  String get kartaRuleChoose;

  /// No description provided for @kartaRuleChooseText.
  ///
  /// In en, this message translates to:
  /// **'The chooser names a rank (A to K). Suits do not matter.'**
  String get kartaRuleChooseText;

  /// No description provided for @kartaRuleLat.
  ///
  /// In en, this message translates to:
  /// **'Lat lat!'**
  String get kartaRuleLat;

  /// No description provided for @kartaRuleLatText.
  ///
  /// In en, this message translates to:
  /// **'The starter turns every card: one for the chooser, one for themselves, and so on.'**
  String get kartaRuleLatText;

  /// No description provided for @kartaRuleCatch.
  ///
  /// In en, this message translates to:
  /// **'Catch it'**
  String get kartaRuleCatch;

  /// No description provided for @kartaRuleCatchText.
  ///
  /// In en, this message translates to:
  /// **'Whoever gets the first card of that rank wins the round and starts the next one.'**
  String get kartaRuleCatchText;

  /// No description provided for @kartaRuleFirstTo3.
  ///
  /// In en, this message translates to:
  /// **'First to 3'**
  String get kartaRuleFirstTo3;

  /// No description provided for @kartaRuleFirstTo3Text.
  ///
  /// In en, this message translates to:
  /// **'The first player to win 3 rounds wins the match. You can resign at any time.'**
  String get kartaRuleFirstTo3Text;

  /// No description provided for @kartaRuleTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get kartaRuleTable;

  /// No description provided for @kartaRuleTableText.
  ///
  /// In en, this message translates to:
  /// **'Up to 4 sit at a table. Each round is one of these, paid at once: the winner keeps dealing, the loser waits at the back, the next in line plays.'**
  String get kartaRuleTableText;

  /// No description provided for @kartaRuleFairText.
  ///
  /// In en, this message translates to:
  /// **'Each deck is sealed (a secure fingerprint) before the call and revealed after the round. The app checks it.'**
  String get kartaRuleFairText;

  /// No description provided for @awayStrikes.
  ///
  /// In en, this message translates to:
  /// **'Away {strikes}×'**
  String awayStrikes(int strikes);

  /// No description provided for @shuffling.
  ///
  /// In en, this message translates to:
  /// **'Shuffling…'**
  String get shuffling;

  /// No description provided for @tapToLat.
  ///
  /// In en, this message translates to:
  /// **'Tap to LAT'**
  String get tapToLat;

  /// No description provided for @shuffleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Shuffle the deck · {count} left'**
  String shuffleTooltip(int count);

  /// No description provided for @shuffleChip.
  ///
  /// In en, this message translates to:
  /// **'Shuffle · {count}'**
  String shuffleChip(int count);

  /// No description provided for @cardsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String cardsLeft(int count);

  /// No description provided for @deckLabel.
  ///
  /// In en, this message translates to:
  /// **'Deck, {count} cards.'**
  String deckLabel(int count);

  /// No description provided for @deckTapToThrow.
  ///
  /// In en, this message translates to:
  /// **'Tap to throw the next card.'**
  String get deckTapToThrow;

  /// No description provided for @roundUpper.
  ///
  /// In en, this message translates to:
  /// **'ROUND {round}'**
  String roundUpper(int round);

  /// No description provided for @waitingForCall.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the call'**
  String get waitingForCall;

  /// No description provided for @nameCalled.
  ///
  /// In en, this message translates to:
  /// **'{name} called'**
  String nameCalled(String name);

  /// No description provided for @pickACard.
  ///
  /// In en, this message translates to:
  /// **'Pick a card'**
  String get pickACard;

  /// No description provided for @callRank.
  ///
  /// In en, this message translates to:
  /// **'Call {rank}'**
  String callRank(String rank);

  /// No description provided for @latForMe.
  ///
  /// In en, this message translates to:
  /// **'LAT!  For me'**
  String get latForMe;

  /// No description provided for @latFor.
  ///
  /// In en, this message translates to:
  /// **'LAT!  For {name}'**
  String latFor(String name);

  /// No description provided for @youTakeRound.
  ///
  /// In en, this message translates to:
  /// **'YOU TAKE ROUND {round}!'**
  String youTakeRound(int round);

  /// No description provided for @nameTakesRound.
  ///
  /// In en, this message translates to:
  /// **'{name} TAKES ROUND {round}'**
  String nameTakesRound(String name, int round);

  /// No description provided for @cardOnFlip.
  ///
  /// In en, this message translates to:
  /// **'{card} on card {flips}'**
  String cardOnFlip(String card, int flips);

  /// No description provided for @fairDeckVerified.
  ///
  /// In en, this message translates to:
  /// **'✓ Fair deck verified'**
  String get fairDeckVerified;

  /// No description provided for @deckCheckUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Deck check unavailable'**
  String get deckCheckUnavailable;

  /// No description provided for @callResultSitsOut.
  ///
  /// In en, this message translates to:
  /// **'{name} sits out'**
  String callResultSitsOut(String name);

  /// No description provided for @depositNothingToPasteSms.
  ///
  /// In en, this message translates to:
  /// **'Nothing to paste. Copy the telebirr SMS first.'**
  String get depositNothingToPasteSms;

  /// No description provided for @depositTitle.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get depositTitle;

  /// No description provided for @depositHistory.
  ///
  /// In en, this message translates to:
  /// **'Deposit history'**
  String get depositHistory;

  /// No description provided for @depositReloadPending.
  ///
  /// In en, this message translates to:
  /// **'Reload pending verification'**
  String get depositReloadPending;

  /// No description provided for @depositProvidersUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Deposit providers are unavailable.'**
  String get depositProvidersUnavailable;

  /// No description provided for @depositsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Deposits are temporarily unavailable.'**
  String get depositsUnavailable;

  /// No description provided for @depositSendConfirm.
  ///
  /// In en, this message translates to:
  /// **'Send and confirm'**
  String get depositSendConfirm;

  /// No description provided for @commonChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get commonChange;

  /// No description provided for @depositPasteSms.
  ///
  /// In en, this message translates to:
  /// **'Paste SMS'**
  String get depositPasteSms;

  /// No description provided for @depositRegular.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get depositRegular;

  /// No description provided for @depositSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit deposit'**
  String get depositSubmit;

  /// No description provided for @depositSmsLabel.
  ///
  /// In en, this message translates to:
  /// **'telebirr SMS'**
  String get depositSmsLabel;

  /// No description provided for @depositSmsHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the whole message'**
  String get depositSmsHint;

  /// No description provided for @depositSmsRequired.
  ///
  /// In en, this message translates to:
  /// **'Paste the telebirr SMS.'**
  String get depositSmsRequired;

  /// No description provided for @commonPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get commonPaste;

  /// No description provided for @depositSmsBank.
  ///
  /// In en, this message translates to:
  /// **'This is a bank message. Go back and choose that bank.'**
  String get depositSmsBank;

  /// No description provided for @depositSmsNoTx.
  ///
  /// In en, this message translates to:
  /// **'No transaction number found. Paste the whole SMS, or use Regular.'**
  String get depositSmsNoTx;

  /// No description provided for @depositTransaction.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get depositTransaction;

  /// No description provided for @depositAmountSent.
  ///
  /// In en, this message translates to:
  /// **'Amount you sent (ETB)'**
  String get depositAmountSent;

  /// No description provided for @depositAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive amount with up to two decimals.'**
  String get depositAmountInvalid;

  /// No description provided for @depositReceiptRef.
  ///
  /// In en, this message translates to:
  /// **'Receipt reference'**
  String get depositReceiptRef;

  /// No description provided for @depositRefHintCbe.
  ///
  /// In en, this message translates to:
  /// **'Reference or CBE receipt link'**
  String get depositRefHintCbe;

  /// No description provided for @depositRefHintSms.
  ///
  /// In en, this message translates to:
  /// **'Transaction ID from the SMS'**
  String get depositRefHintSms;

  /// No description provided for @depositNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get depositNote;

  /// No description provided for @depositCheckingReceipt.
  ///
  /// In en, this message translates to:
  /// **'Checking receipt…'**
  String get depositCheckingReceipt;

  /// No description provided for @depositPreviewReceipt.
  ///
  /// In en, this message translates to:
  /// **'Preview receipt'**
  String get depositPreviewReceipt;

  /// No description provided for @depositNothingToPasteRef.
  ///
  /// In en, this message translates to:
  /// **'Nothing to paste. Copy the reference from the SMS first.'**
  String get depositNothingToPasteRef;

  /// No description provided for @depositCancelVerifyQ.
  ///
  /// In en, this message translates to:
  /// **'Cancel verification?'**
  String get depositCancelVerifyQ;

  /// No description provided for @depositCancelVerifyText.
  ///
  /// In en, this message translates to:
  /// **'You can submit the receipt again after cancellation.'**
  String get depositCancelVerifyText;

  /// No description provided for @depositKeepChecking.
  ///
  /// In en, this message translates to:
  /// **'Keep checking'**
  String get depositKeepChecking;

  /// No description provided for @depositCancelVerify.
  ///
  /// In en, this message translates to:
  /// **'Cancel verification'**
  String get depositCancelVerify;

  /// No description provided for @stepOfLabel.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 2, {title}'**
  String stepOfLabel(int step, String title);

  /// No description provided for @stepOfUpper.
  ///
  /// In en, this message translates to:
  /// **'STEP {step} OF 2'**
  String stepOfUpper(int step);

  /// No description provided for @depositChooseHow.
  ///
  /// In en, this message translates to:
  /// **'Choose how you pay'**
  String get depositChooseHow;

  /// No description provided for @depositMobileMoney.
  ///
  /// In en, this message translates to:
  /// **'Mobile money'**
  String get depositMobileMoney;

  /// No description provided for @depositBankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get depositBankTransfer;

  /// No description provided for @commonUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get commonUnavailable;

  /// No description provided for @depositTeamReview.
  ///
  /// In en, this message translates to:
  /// **'Team review'**
  String get depositTeamReview;

  /// No description provided for @depositInstantCheck.
  ///
  /// In en, this message translates to:
  /// **'Instant check'**
  String get depositInstantCheck;

  /// No description provided for @depositNoInstructions.
  ///
  /// In en, this message translates to:
  /// **'Settlement instructions are unavailable for this provider.'**
  String get depositNoInstructions;

  /// No description provided for @depositPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'phone number'**
  String get depositPhoneNumber;

  /// No description provided for @depositAccountNumber.
  ///
  /// In en, this message translates to:
  /// **'account number'**
  String get depositAccountNumber;

  /// No description provided for @copiedWhat.
  ///
  /// In en, this message translates to:
  /// **'{what} copied'**
  String copiedWhat(String what);

  /// No description provided for @copyWhat.
  ///
  /// In en, this message translates to:
  /// **'Copy {what}'**
  String copyWhat(String what);

  /// No description provided for @channelVerification.
  ///
  /// In en, this message translates to:
  /// **'{channel} verification'**
  String channelVerification(String channel);

  /// No description provided for @checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgain;

  /// No description provided for @depositCredited.
  ///
  /// In en, this message translates to:
  /// **'Your wallet has been credited.'**
  String get depositCredited;

  /// No description provided for @depositSeeHistory.
  ///
  /// In en, this message translates to:
  /// **'See deposit history for details.'**
  String get depositSeeHistory;

  /// No description provided for @channelTelebirr.
  ///
  /// In en, this message translates to:
  /// **'Telebirr'**
  String get channelTelebirr;

  /// No description provided for @channelAwash.
  ///
  /// In en, this message translates to:
  /// **'Awash'**
  String get channelAwash;

  /// No description provided for @channelBoa.
  ///
  /// In en, this message translates to:
  /// **'Bank of Abyssinia'**
  String get channelBoa;

  /// No description provided for @channelCbe.
  ///
  /// In en, this message translates to:
  /// **'Commercial Bank of Ethiopia'**
  String get channelCbe;

  /// No description provided for @issueInvalidReceipt.
  ///
  /// In en, this message translates to:
  /// **'This receipt could not be confirmed.'**
  String get issueInvalidReceipt;

  /// No description provided for @issueAmountMismatch.
  ///
  /// In en, this message translates to:
  /// **'The receipt amount differs from the entered amount.'**
  String get issueAmountMismatch;

  /// No description provided for @issueSettlementMismatch.
  ///
  /// In en, this message translates to:
  /// **'The receipt recipient differs from the settlement account.'**
  String get issueSettlementMismatch;

  /// No description provided for @issueVerificationPending.
  ///
  /// In en, this message translates to:
  /// **'The provider is still verifying this receipt.'**
  String get issueVerificationPending;

  /// No description provided for @issueVerificationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Receipt verification is temporarily unavailable.'**
  String get issueVerificationUnavailable;

  /// No description provided for @issueVerificationCancelled.
  ///
  /// In en, this message translates to:
  /// **'Verification was cancelled.'**
  String get issueVerificationCancelled;

  /// No description provided for @issueVerificationExpired.
  ///
  /// In en, this message translates to:
  /// **'Verification expired. You can submit the receipt again.'**
  String get issueVerificationExpired;

  /// No description provided for @issueWaiting.
  ///
  /// In en, this message translates to:
  /// **'The receipt is waiting for verification.'**
  String get issueWaiting;

  /// No description provided for @statusVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying'**
  String get statusVerifying;

  /// No description provided for @statusPendingReview.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get statusPendingReview;

  /// No description provided for @statusLegacyApproval.
  ///
  /// In en, this message translates to:
  /// **'Legacy approval'**
  String get statusLegacyApproval;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statusExpired;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statusPaid;

  /// No description provided for @statusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Status unavailable'**
  String get statusUnavailable;

  /// No description provided for @withdrawalHistory.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal history'**
  String get withdrawalHistory;

  /// No description provided for @paymentHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load payment history.'**
  String get paymentHistoryFailed;

  /// No description provided for @noWithdrawalsYet.
  ///
  /// In en, this message translates to:
  /// **'No withdrawals yet.'**
  String get noWithdrawalsYet;

  /// No description provided for @noDepositsYet.
  ///
  /// In en, this message translates to:
  /// **'No deposits yet.'**
  String get noDepositsYet;

  /// No description provided for @paymentGeneric.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentGeneric;

  /// No description provided for @withdrawalRequested.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal requested. The amount is reserved for review.'**
  String get withdrawalRequested;

  /// No description provided for @withdrawTitle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get withdrawTitle;

  /// No description provided for @availableAmount.
  ///
  /// In en, this message translates to:
  /// **'Available {amount}'**
  String availableAmount(String amount);

  /// No description provided for @withdrawProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get withdrawProvider;

  /// No description provided for @withdrawAmountEtb.
  ///
  /// In en, this message translates to:
  /// **'Amount (ETB)'**
  String get withdrawAmountEtb;

  /// No description provided for @withdrawInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Insufficient available balance.'**
  String get withdrawInsufficient;

  /// No description provided for @withdrawTelebirrPhone.
  ///
  /// In en, this message translates to:
  /// **'Telebirr phone number'**
  String get withdrawTelebirrPhone;

  /// No description provided for @withdrawCbeAccount.
  ///
  /// In en, this message translates to:
  /// **'CBE account number'**
  String get withdrawCbeAccount;

  /// No description provided for @withdrawCbeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid CBE account number.'**
  String get withdrawCbeInvalid;

  /// No description provided for @withdrawConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm account password'**
  String get withdrawConfirmPassword;

  /// No description provided for @withdrawRequest.
  ///
  /// In en, this message translates to:
  /// **'Request withdrawal'**
  String get withdrawRequest;

  /// No description provided for @receiptMatches.
  ///
  /// In en, this message translates to:
  /// **'Receipt amount and recipient match.'**
  String get receiptMatches;

  /// No description provided for @referenceInUse.
  ///
  /// In en, this message translates to:
  /// **'This transaction reference is already in use.'**
  String get referenceInUse;

  /// No description provided for @txDeposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit'**
  String get txDeposit;

  /// No description provided for @txWithdrawal.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal'**
  String get txWithdrawal;

  /// No description provided for @txWithdrawalRequested.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal requested'**
  String get txWithdrawalRequested;

  /// No description provided for @txWithdrawalReturned.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal returned'**
  String get txWithdrawalReturned;

  /// No description provided for @txWithdrawalPaid.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal paid out'**
  String get txWithdrawalPaid;

  /// No description provided for @txMatchStake.
  ///
  /// In en, this message translates to:
  /// **'Match stake'**
  String get txMatchStake;

  /// No description provided for @txStakeReturned.
  ///
  /// In en, this message translates to:
  /// **'Stake returned'**
  String get txStakeReturned;

  /// No description provided for @txStakePlayed.
  ///
  /// In en, this message translates to:
  /// **'Stake played'**
  String get txStakePlayed;

  /// No description provided for @txMatchWin.
  ///
  /// In en, this message translates to:
  /// **'Match win'**
  String get txMatchWin;

  /// No description provided for @txPlatformFee.
  ///
  /// In en, this message translates to:
  /// **'Platform fee'**
  String get txPlatformFee;

  /// No description provided for @txRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get txRefund;

  /// No description provided for @txAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get txAdjustment;

  /// No description provided for @txSideStake.
  ///
  /// In en, this message translates to:
  /// **'Side stake'**
  String get txSideStake;

  /// No description provided for @txSideStakeReturned.
  ///
  /// In en, this message translates to:
  /// **'Side stake returned'**
  String get txSideStakeReturned;

  /// No description provided for @txSideStakePlayed.
  ///
  /// In en, this message translates to:
  /// **'Side stake played'**
  String get txSideStakePlayed;

  /// No description provided for @txSideStakeWin.
  ///
  /// In en, this message translates to:
  /// **'Side stake win'**
  String get txSideStakeWin;

  /// No description provided for @txTransaction.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get txTransaction;

  /// No description provided for @walletUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Wallet unavailable.'**
  String get walletUnavailable;

  /// No description provided for @availableBalance.
  ///
  /// In en, this message translates to:
  /// **'Available balance'**
  String get availableBalance;

  /// No description provided for @walletDeposits.
  ///
  /// In en, this message translates to:
  /// **'Deposits'**
  String get walletDeposits;

  /// No description provided for @walletWithdrawals.
  ///
  /// In en, this message translates to:
  /// **'Withdrawals'**
  String get walletWithdrawals;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get recentActivity;

  /// No description provided for @noActivityYet.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get noActivityYet;

  /// No description provided for @noActivityText.
  ///
  /// In en, this message translates to:
  /// **'Deposits, stakes, prizes and withdrawals show up here.'**
  String get noActivityText;

  /// No description provided for @openWallet.
  ///
  /// In en, this message translates to:
  /// **'Open wallet'**
  String get openWallet;

  /// No description provided for @balanceOpenWallet.
  ///
  /// In en, this message translates to:
  /// **'Balance {amount}. Open wallet'**
  String balanceOpenWallet(String amount);

  /// No description provided for @matchResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Match result'**
  String get matchResultTitle;

  /// No description provided for @loadingSettlement.
  ///
  /// In en, this message translates to:
  /// **'Loading settlement details…'**
  String get loadingSettlement;

  /// No description provided for @settlementLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The result is confirmed, but settlement details could not be loaded yet.'**
  String get settlementLoadFailed;

  /// No description provided for @resultDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get resultDraw;

  /// No description provided for @resultVictory.
  ///
  /// In en, this message translates to:
  /// **'Victory'**
  String get resultVictory;

  /// No description provided for @resultPlaceOf.
  ///
  /// In en, this message translates to:
  /// **'{place} of {players}'**
  String resultPlaceOf(String place, int players);

  /// No description provided for @resultComplete.
  ///
  /// In en, this message translates to:
  /// **'Match complete'**
  String get resultComplete;

  /// No description provided for @resultDrawText.
  ///
  /// In en, this message translates to:
  /// **'No winner this time. Stakes are returned to both players.'**
  String get resultDrawText;

  /// No description provided for @resultDrawFeeText.
  ///
  /// In en, this message translates to:
  /// **'No winner this time. Each player gets the stake back, less their share of the platform fee.'**
  String get resultDrawFeeText;

  /// No description provided for @resultYourFee.
  ///
  /// In en, this message translates to:
  /// **'Your share of the fee'**
  String get resultYourFee;

  /// No description provided for @resultYouGetBack.
  ///
  /// In en, this message translates to:
  /// **'You get back'**
  String get resultYouGetBack;

  /// No description provided for @resultConfirmedYours.
  ///
  /// In en, this message translates to:
  /// **'Your result is confirmed by the server.'**
  String get resultConfirmedYours;

  /// No description provided for @resultConfirmed.
  ///
  /// In en, this message translates to:
  /// **'The server has confirmed the final result.'**
  String get resultConfirmed;

  /// No description provided for @practiceGame.
  ///
  /// In en, this message translates to:
  /// **'Practice game'**
  String get practiceGame;

  /// No description provided for @practiceGameText.
  ///
  /// In en, this message translates to:
  /// **'Free game against the computer. No stake, no stats.'**
  String get practiceGameText;

  /// No description provided for @resultPot.
  ///
  /// In en, this message translates to:
  /// **'Pot'**
  String get resultPot;

  /// No description provided for @resultStakes.
  ///
  /// In en, this message translates to:
  /// **'Stakes'**
  String get resultStakes;

  /// No description provided for @resultReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get resultReturned;

  /// No description provided for @resultPlatformFee.
  ///
  /// In en, this message translates to:
  /// **'Platform fee'**
  String get resultPlatformFee;

  /// No description provided for @resultWinnerPayout.
  ///
  /// In en, this message translates to:
  /// **'Winner payout'**
  String get resultWinnerPayout;

  /// No description provided for @resultSettling.
  ///
  /// In en, this message translates to:
  /// **'Result confirmed. Prize settlement is processing…'**
  String get resultSettling;

  /// No description provided for @settlementComplete.
  ///
  /// In en, this message translates to:
  /// **'Settlement complete'**
  String get settlementComplete;

  /// No description provided for @settlementCompleteText.
  ///
  /// In en, this message translates to:
  /// **'Wallet and ledger were updated by the backend.'**
  String get settlementCompleteText;

  /// No description provided for @findAnotherPlayer.
  ///
  /// In en, this message translates to:
  /// **'Find another player'**
  String get findAnotherPlayer;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get backToHome;

  /// No description provided for @viewMatchDetails.
  ///
  /// In en, this message translates to:
  /// **'View match details'**
  String get viewMatchDetails;

  /// No description provided for @rematchAll.
  ///
  /// In en, this message translates to:
  /// **'Rematch · all {players} players'**
  String rematchAll(int players);

  /// No description provided for @rematch.
  ///
  /// In en, this message translates to:
  /// **'Rematch'**
  String get rematch;

  /// No description provided for @rematchLudoText.
  ///
  /// In en, this message translates to:
  /// **'Same stake and goal. Everyone moves one colour clockwise.'**
  String get rematchLudoText;

  /// No description provided for @rematchSamePlayers.
  ///
  /// In en, this message translates to:
  /// **'Same stake, same players.'**
  String get rematchSamePlayers;

  /// No description provided for @rematchSameOpponent.
  ///
  /// In en, this message translates to:
  /// **'Same stake, same opponent.'**
  String get rematchSameOpponent;

  /// No description provided for @rematchYouAsked.
  ///
  /// In en, this message translates to:
  /// **'You asked for a rematch'**
  String get rematchYouAsked;

  /// No description provided for @rematchWants.
  ///
  /// In en, this message translates to:
  /// **'{name} wants a rematch'**
  String rematchWants(String name);

  /// No description provided for @rematchNextGame.
  ///
  /// In en, this message translates to:
  /// **'Next game you play'**
  String get rematchNextGame;

  /// No description provided for @commonDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get commonDecline;

  /// No description provided for @acceptPlayAgain.
  ///
  /// In en, this message translates to:
  /// **'Accept · play again'**
  String get acceptPlayAgain;

  /// No description provided for @rematchWaitingMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Waiting for 1 more player…} other{Waiting for {count} more players…}}'**
  String rematchWaitingMore(int count);

  /// No description provided for @cancelRematch.
  ///
  /// In en, this message translates to:
  /// **'Cancel rematch'**
  String get cancelRematch;

  /// No description provided for @backOut.
  ///
  /// In en, this message translates to:
  /// **'Back out'**
  String get backOut;

  /// No description provided for @rematchSeatLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, {state}'**
  String rematchSeatLabel(String name, String state);

  /// No description provided for @rematchIn.
  ///
  /// In en, this message translates to:
  /// **'In'**
  String get rematchIn;

  /// No description provided for @rematchWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get rematchWaiting;

  /// No description provided for @playAgain.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get playAgain;

  /// No description provided for @playAgainLevel.
  ///
  /// In en, this message translates to:
  /// **'Play again ({level})'**
  String playAgainLevel(String level);

  /// No description provided for @changeLevel.
  ///
  /// In en, this message translates to:
  /// **'Change level'**
  String get changeLevel;

  /// No description provided for @reactGoodLuck.
  ///
  /// In en, this message translates to:
  /// **'Good luck!'**
  String get reactGoodLuck;

  /// No description provided for @reactNiceMove.
  ///
  /// In en, this message translates to:
  /// **'Nice move!'**
  String get reactNiceMove;

  /// No description provided for @reactHurryUp.
  ///
  /// In en, this message translates to:
  /// **'Hurry up 😅'**
  String get reactHurryUp;

  /// No description provided for @reactOops.
  ///
  /// In en, this message translates to:
  /// **'Oops!'**
  String get reactOops;

  /// No description provided for @reactThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks!'**
  String get reactThanks;

  /// No description provided for @voiceMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone to talk (phone Settings → Apps → Friends Chewata).'**
  String get voiceMicDenied;

  /// No description provided for @levelEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get levelEasy;

  /// No description provided for @levelNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get levelNormal;

  /// No description provided for @levelHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get levelHard;

  /// No description provided for @levelEasyText.
  ///
  /// In en, this message translates to:
  /// **'Relaxed bot that moves at random.'**
  String get levelEasyText;

  /// No description provided for @levelNormalText.
  ///
  /// In en, this message translates to:
  /// **'Goes for captures whenever it can.'**
  String get levelNormalText;

  /// No description provided for @levelHardText.
  ///
  /// In en, this message translates to:
  /// **'Plays safe, hunts and escapes like a pro.'**
  String get levelHardText;

  /// No description provided for @levelDamaNormalText.
  ///
  /// In en, this message translates to:
  /// **'Looks a move ahead and punishes loose pieces.'**
  String get levelDamaNormalText;

  /// No description provided for @levelDamaHardText.
  ///
  /// In en, this message translates to:
  /// **'Reads several moves deep. Bring your best.'**
  String get levelDamaHardText;

  /// No description provided for @levelKartaText.
  ///
  /// In en, this message translates to:
  /// **'Calls a rank and deals at a steady pace.'**
  String get levelKartaText;

  /// No description provided for @practiceLeaveTable.
  ///
  /// In en, this message translates to:
  /// **'Leave your Karta table first.'**
  String get practiceLeaveTable;

  /// No description provided for @practiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Practice is not available right now.'**
  String get practiceUnavailable;

  /// No description provided for @practiceGroupUnavailable.
  ///
  /// In en, this message translates to:
  /// **'3–4 player practice is not available yet. Try 1v1.'**
  String get practiceGroupUnavailable;

  /// No description provided for @practiceStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start practice.'**
  String get practiceStartFailed;

  /// No description provided for @practiceSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Practice vs computer'**
  String get practiceSheetTitle;

  /// No description provided for @practiceSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Free. Does not count for stats or the leaderboard.'**
  String get practiceSheetSubtitle;

  /// No description provided for @practiceKartaRoom.
  ///
  /// In en, this message translates to:
  /// **'A practice room: you deal first, bots wait in line. The round winner keeps dealing, the next in line chooses.'**
  String get practiceKartaRoom;

  /// No description provided for @rematchOff.
  ///
  /// In en, this message translates to:
  /// **'The rematch is off.'**
  String get rematchOff;

  /// No description provided for @rematchOffBy.
  ///
  /// In en, this message translates to:
  /// **'{name} said no. The rematch is off.'**
  String rematchOffBy(String name);

  /// No description provided for @rematchCancelled.
  ///
  /// In en, this message translates to:
  /// **'Rematch cancelled.'**
  String get rematchCancelled;

  /// No description provided for @rematchCancelledBy.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled the rematch.'**
  String rematchCancelledBy(String name);

  /// No description provided for @rematchExpired.
  ///
  /// In en, this message translates to:
  /// **'Rematch offer expired.'**
  String get rematchExpired;

  /// No description provided for @connectionProblem.
  ///
  /// In en, this message translates to:
  /// **'Connection problem. Try again.'**
  String get connectionProblem;

  /// No description provided for @rematchPending.
  ///
  /// In en, this message translates to:
  /// **'A rematch is already pending.'**
  String get rematchPending;

  /// No description provided for @rematchWindowClosed.
  ///
  /// In en, this message translates to:
  /// **'The rematch window has closed.'**
  String get rematchWindowClosed;

  /// No description provided for @rematchLowBalance.
  ///
  /// In en, this message translates to:
  /// **'A player does not have enough balance for the stake.'**
  String get rematchLowBalance;

  /// No description provided for @rematchPlayerBusy.
  ///
  /// In en, this message translates to:
  /// **'A player is already in another match.'**
  String get rematchPlayerBusy;

  /// No description provided for @rematchGone.
  ///
  /// In en, this message translates to:
  /// **'That rematch is no longer available.'**
  String get rematchGone;

  /// No description provided for @rematchFailed.
  ///
  /// In en, this message translates to:
  /// **'Rematch request failed.'**
  String get rematchFailed;

  /// No description provided for @matchChat.
  ///
  /// In en, this message translates to:
  /// **'Match chat'**
  String get matchChat;

  /// No description provided for @sayGoodLuck.
  ///
  /// In en, this message translates to:
  /// **'Say good luck 👋'**
  String get sayGoodLuck;

  /// No description provided for @exitMatch.
  ///
  /// In en, this message translates to:
  /// **'Exit match'**
  String get exitMatch;

  /// No description provided for @exit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// No description provided for @muteSounds.
  ///
  /// In en, this message translates to:
  /// **'Mute sounds'**
  String get muteSounds;

  /// No description provided for @unmuteSounds.
  ///
  /// In en, this message translates to:
  /// **'Unmute sounds'**
  String get unmuteSounds;

  /// No description provided for @reactions.
  ///
  /// In en, this message translates to:
  /// **'Reactions'**
  String get reactions;

  /// No description provided for @recoveringMatch.
  ///
  /// In en, this message translates to:
  /// **'Recovering match…'**
  String get recoveringMatch;

  /// No description provided for @connectionLostBoard.
  ///
  /// In en, this message translates to:
  /// **'Connection lost — board preserved'**
  String get connectionLostBoard;

  /// No description provided for @signalOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get signalOffline;

  /// No description provided for @signalStrong.
  ///
  /// In en, this message translates to:
  /// **'Connection strong'**
  String get signalStrong;

  /// No description provided for @signalGood.
  ///
  /// In en, this message translates to:
  /// **'Connection good'**
  String get signalGood;

  /// No description provided for @signalSlow.
  ///
  /// In en, this message translates to:
  /// **'Connection slow'**
  String get signalSlow;

  /// No description provided for @signalPoor.
  ///
  /// In en, this message translates to:
  /// **'Connection poor'**
  String get signalPoor;

  /// No description provided for @voiceLost.
  ///
  /// In en, this message translates to:
  /// **'Voice lost — tap to reconnect'**
  String get voiceLost;

  /// No description provided for @micTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn your mic off'**
  String get micTurnOff;

  /// No description provided for @micTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Talk: turn your mic on'**
  String get micTurnOn;

  /// No description provided for @hearEveryone.
  ///
  /// In en, this message translates to:
  /// **'Hear everyone again'**
  String get hearEveryone;

  /// No description provided for @muteEveryone.
  ///
  /// In en, this message translates to:
  /// **'Mute everyone'**
  String get muteEveryone;

  /// No description provided for @voiceChat.
  ///
  /// In en, this message translates to:
  /// **'Voice chat'**
  String get voiceChat;

  /// No description provided for @micIsOn.
  ///
  /// In en, this message translates to:
  /// **'Your mic is on. Tap to turn it off'**
  String get micIsOn;

  /// No description provided for @micIsOff.
  ///
  /// In en, this message translates to:
  /// **'Your mic is off. Tap to talk'**
  String get micIsOff;

  /// No description provided for @voiceMutedPlayer.
  ///
  /// In en, this message translates to:
  /// **'Muted. Tap to hear this player'**
  String get voiceMutedPlayer;

  /// No description provided for @voiceTalking.
  ///
  /// In en, this message translates to:
  /// **'Talking. Tap to mute'**
  String get voiceTalking;

  /// No description provided for @voiceTapMute.
  ///
  /// In en, this message translates to:
  /// **'Tap to mute this player'**
  String get voiceTapMute;

  /// No description provided for @leaveMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the match?'**
  String get leaveMatchTitle;

  /// No description provided for @leavePracticeMatchText.
  ///
  /// In en, this message translates to:
  /// **'This practice game ends here. It is free, so nothing is taken from your wallet.'**
  String get leavePracticeMatchText;

  /// No description provided for @leaveMatchText.
  ///
  /// In en, this message translates to:
  /// **'Leaving now forfeits this match and your stake.'**
  String get leaveMatchText;

  /// No description provided for @colorRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colorRed;

  /// No description provided for @colorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorGreen;

  /// No description provided for @colorYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colorYellow;

  /// No description provided for @colorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colorBlue;

  /// No description provided for @ludoMissedCapture.
  ///
  /// In en, this message translates to:
  /// **'Missed a capture'**
  String get ludoMissedCapture;

  /// No description provided for @ludoLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get ludoLeft;

  /// No description provided for @ludoWinner.
  ///
  /// In en, this message translates to:
  /// **'Winner'**
  String get ludoWinner;

  /// No description provided for @ludoFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get ludoFinished;

  /// No description provided for @ludoRolled.
  ///
  /// In en, this message translates to:
  /// **'Rolled'**
  String get ludoRolled;

  /// No description provided for @ludoTapToRoll.
  ///
  /// In en, this message translates to:
  /// **'Tap to roll'**
  String get ludoTapToRoll;

  /// No description provided for @ludoRolling.
  ///
  /// In en, this message translates to:
  /// **'Rolling…'**
  String get ludoRolling;

  /// No description provided for @ludoMoveToken.
  ///
  /// In en, this message translates to:
  /// **'Move a token'**
  String get ludoMoveToken;

  /// No description provided for @ludoMoving.
  ///
  /// In en, this message translates to:
  /// **'Moving…'**
  String get ludoMoving;

  /// No description provided for @ludoYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn'**
  String get ludoYourTurn;

  /// No description provided for @bannerCatchingUp.
  ///
  /// In en, this message translates to:
  /// **'CATCHING UP…'**
  String get bannerCatchingUp;

  /// No description provided for @bannerYouWon.
  ///
  /// In en, this message translates to:
  /// **'YOU WON!'**
  String get bannerYouWon;

  /// No description provided for @bannerNameWon.
  ///
  /// In en, this message translates to:
  /// **'{name} WON'**
  String bannerNameWon(String name);

  /// No description provided for @bannerTieRollAgain.
  ///
  /// In en, this message translates to:
  /// **'TIE! ROLL AGAIN'**
  String get bannerTieRollAgain;

  /// No description provided for @bannerRollToStart.
  ///
  /// In en, this message translates to:
  /// **'ROLL TO START'**
  String get bannerRollToStart;

  /// No description provided for @bannerWhoStarts.
  ///
  /// In en, this message translates to:
  /// **'WHO STARTS?'**
  String get bannerWhoStarts;

  /// No description provided for @bannerThreeSixesYou.
  ///
  /// In en, this message translates to:
  /// **'THREE SIXES — YOU LOSE THE TURN'**
  String get bannerThreeSixesYou;

  /// No description provided for @bannerThreeSixes.
  ///
  /// In en, this message translates to:
  /// **'THREE SIXES — {name} LOSES THE TURN'**
  String bannerThreeSixes(String name);

  /// No description provided for @bannerSkippedYou.
  ///
  /// In en, this message translates to:
  /// **'YOU SKIPPED A CAPTURE — OUT'**
  String get bannerSkippedYou;

  /// No description provided for @bannerSkipped.
  ///
  /// In en, this message translates to:
  /// **'{name} SKIPPED A CAPTURE — OUT'**
  String bannerSkipped(String name);

  /// No description provided for @bannerYouAreOut.
  ///
  /// In en, this message translates to:
  /// **'YOU ARE OUT'**
  String get bannerYouAreOut;

  /// No description provided for @bannerNameOut.
  ///
  /// In en, this message translates to:
  /// **'{name} IS OUT'**
  String bannerNameOut(String name);

  /// No description provided for @bannerNoMoveYou.
  ///
  /// In en, this message translates to:
  /// **'NO MOVE FOR YOU'**
  String get bannerNoMoveYou;

  /// No description provided for @bannerNoMove.
  ///
  /// In en, this message translates to:
  /// **'NO MOVE FOR {name}'**
  String bannerNoMove(String name);

  /// No description provided for @bannerExtraRoll.
  ///
  /// In en, this message translates to:
  /// **'EXTRA ROLL!'**
  String get bannerExtraRoll;

  /// No description provided for @bannerRollsAgain.
  ///
  /// In en, this message translates to:
  /// **'{name} ROLLS AGAIN'**
  String bannerRollsAgain(String name);

  /// No description provided for @bannerYourTurn.
  ///
  /// In en, this message translates to:
  /// **'YOUR TURN'**
  String get bannerYourTurn;

  /// No description provided for @bannerNameTurn.
  ///
  /// In en, this message translates to:
  /// **'{name}\'S TURN'**
  String bannerNameTurn(String name);

  /// No description provided for @hintCatchingUp.
  ///
  /// In en, this message translates to:
  /// **'Catching up…'**
  String get hintCatchingUp;

  /// No description provided for @hintYouMissed.
  ///
  /// In en, this message translates to:
  /// **'You could send a token home but moved another: the match is lost.'**
  String get hintYouMissed;

  /// No description provided for @aPlayer.
  ///
  /// In en, this message translates to:
  /// **'A player'**
  String get aPlayer;

  /// No description provided for @hintTheyMissed.
  ///
  /// In en, this message translates to:
  /// **'{name} could send a token home but moved another: they lose.'**
  String hintTheyMissed(String name);

  /// No description provided for @hintTapToken.
  ///
  /// In en, this message translates to:
  /// **'Tap a glowing token to move'**
  String get hintTapToken;

  /// No description provided for @hintTapDice.
  ///
  /// In en, this message translates to:
  /// **'Tap your dice to roll'**
  String get hintTapDice;

  /// No description provided for @hintWaitTurn.
  ///
  /// In en, this message translates to:
  /// **'Wait for your turn'**
  String get hintWaitTurn;

  /// No description provided for @hintRollFirst.
  ///
  /// In en, this message translates to:
  /// **'Roll your dice first'**
  String get hintRollFirst;

  /// No description provided for @hintTapGlowing.
  ///
  /// In en, this message translates to:
  /// **'Tap a glowing token'**
  String get hintTapGlowing;

  /// No description provided for @ludoProtocolChanged.
  ///
  /// In en, this message translates to:
  /// **'Realtime protocol changed. Recovering the latest match snapshot…'**
  String get ludoProtocolChanged;

  /// No description provided for @ludoMatchCancelled.
  ///
  /// In en, this message translates to:
  /// **'Match cancelled. Reserved entry funds are handled by the server.'**
  String get ludoMatchCancelled;

  /// No description provided for @ludoBadSnapshot.
  ///
  /// In en, this message translates to:
  /// **'The server returned an invalid match snapshot.'**
  String get ludoBadSnapshot;

  /// No description provided for @ludoWaitingJoin.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the other players to join the match.'**
  String get ludoWaitingJoin;

  /// No description provided for @ludoBehindServer.
  ///
  /// In en, this message translates to:
  /// **'Your game state was behind the server. Recovering the match…'**
  String get ludoBehindServer;

  /// No description provided for @ludoActionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'That action is not available right now.'**
  String get ludoActionUnavailable;

  /// No description provided for @ludoIllegalMove.
  ///
  /// In en, this message translates to:
  /// **'That token cannot move with this roll.'**
  String get ludoIllegalMove;

  /// No description provided for @ludoMatchNotActive.
  ///
  /// In en, this message translates to:
  /// **'This match is no longer active.'**
  String get ludoMatchNotActive;

  /// No description provided for @ludoMatchOver.
  ///
  /// In en, this message translates to:
  /// **'This match is over.'**
  String get ludoMatchOver;

  /// No description provided for @ludoWaitFirstRoll.
  ///
  /// In en, this message translates to:
  /// **'Wait until the first roll decides who starts.'**
  String get ludoWaitFirstRoll;

  /// No description provided for @ludoSlowSyncing.
  ///
  /// In en, this message translates to:
  /// **'Slow connection. Syncing the board…'**
  String get ludoSlowSyncing;

  /// No description provided for @autoPlayedMeLeft.
  ///
  /// In en, this message translates to:
  /// **'Time ran out, so we played for you ({strikes}/{max}). {left} more and you forfeit.'**
  String autoPlayedMeLeft(int strikes, int max, int left);

  /// No description provided for @autoPlayedOtherCount.
  ///
  /// In en, this message translates to:
  /// **'{name} is away, auto-played ({strikes}/{max}).'**
  String autoPlayedOtherCount(String name, int strikes, int max);

  /// No description provided for @allTokensHome.
  ///
  /// In en, this message translates to:
  /// **'All 4 tokens home'**
  String get allTokensHome;

  /// No description provided for @resignMatchQ.
  ///
  /// In en, this message translates to:
  /// **'Resign match?'**
  String get resignMatchQ;

  /// No description provided for @resignMatchText.
  ///
  /// In en, this message translates to:
  /// **'Resigning ends your participation; the other players carry on, and your stake is lost.'**
  String get resignMatchText;

  /// No description provided for @keepPlaying.
  ///
  /// In en, this message translates to:
  /// **'Keep playing'**
  String get keepPlaying;

  /// No description provided for @gameSession.
  ///
  /// In en, this message translates to:
  /// **'Game {code}'**
  String gameSession(String code);

  /// No description provided for @sessionCode.
  ///
  /// In en, this message translates to:
  /// **'Session code'**
  String get sessionCode;

  /// No description provided for @goalQuick.
  ///
  /// In en, this message translates to:
  /// **'Quick'**
  String get goalQuick;

  /// No description provided for @goalShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get goalShort;

  /// No description provided for @goalLong.
  ///
  /// In en, this message translates to:
  /// **'Long'**
  String get goalLong;

  /// No description provided for @goalClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get goalClassic;

  /// No description provided for @goalHowMany.
  ///
  /// In en, this message translates to:
  /// **'How many tokens to win?'**
  String get goalHowMany;

  /// No description provided for @goalHowManyText.
  ///
  /// In en, this message translates to:
  /// **'The first player to bring this many tokens home wins.'**
  String get goalHowManyText;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @colorRandomColour.
  ///
  /// In en, this message translates to:
  /// **'Random colour'**
  String get colorRandomColour;

  /// No description provided for @colorOwnerHasIt.
  ///
  /// In en, this message translates to:
  /// **'{color}, {owner} has it'**
  String colorOwnerHasIt(String color, String owner);

  /// No description provided for @colorDrawn3.
  ///
  /// In en, this message translates to:
  /// **'With 3 players every colour is drawn when the game starts.'**
  String get colorDrawn3;

  /// No description provided for @colorRandomRoom.
  ///
  /// In en, this message translates to:
  /// **'Random: you get a colour that is free when the game starts.'**
  String get colorRandomRoom;

  /// No description provided for @colorRandom1v1.
  ///
  /// In en, this message translates to:
  /// **'Random: colours are drawn when the game starts.'**
  String get colorRandom1v1;

  /// No description provided for @colorYouPlay.
  ///
  /// In en, this message translates to:
  /// **'You play'**
  String get colorYouPlay;

  /// No description provided for @colorOthersPick.
  ///
  /// In en, this message translates to:
  /// **'· the others pick from the colours left'**
  String get colorOthersPick;

  /// No description provided for @colorYourRival.
  ///
  /// In en, this message translates to:
  /// **'· your rival'**
  String get colorYourRival;

  /// No description provided for @colorPlays.
  ///
  /// In en, this message translates to:
  /// **'Plays {color}'**
  String colorPlays(String color);

  /// No description provided for @colorPlaysYouWould.
  ///
  /// In en, this message translates to:
  /// **'Plays {color}, you would play {you}'**
  String colorPlaysYouWould(String color, String you);

  /// No description provided for @colorYouSuffix.
  ///
  /// In en, this message translates to:
  /// **'  · you '**
  String get colorYouSuffix;

  /// No description provided for @diceRoll.
  ///
  /// In en, this message translates to:
  /// **'Roll dice'**
  String get diceRoll;

  /// No description provided for @diceRolling.
  ///
  /// In en, this message translates to:
  /// **'Dice rolling'**
  String get diceRolling;

  /// No description provided for @diceResult.
  ///
  /// In en, this message translates to:
  /// **'Dice result {value}'**
  String diceResult(String value);

  /// No description provided for @diceWaiting.
  ///
  /// In en, this message translates to:
  /// **'Dice waiting'**
  String get diceWaiting;

  /// No description provided for @diceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Dice disabled'**
  String get diceDisabled;

  /// No description provided for @diceTapToRoll.
  ///
  /// In en, this message translates to:
  /// **'TAP TO ROLL'**
  String get diceTapToRoll;

  /// No description provided for @tokensHomeOf.
  ///
  /// In en, this message translates to:
  /// **'{home} of {goal} tokens home'**
  String tokensHomeOf(int home, int goal);

  /// No description provided for @tokenLabel.
  ///
  /// In en, this message translates to:
  /// **'{color} token {n}'**
  String tokenLabel(String color, int n);

  /// No description provided for @tokenFinished.
  ///
  /// In en, this message translates to:
  /// **'finished'**
  String get tokenFinished;

  /// No description provided for @tokenPending.
  ///
  /// In en, this message translates to:
  /// **'move pending'**
  String get tokenPending;

  /// No description provided for @tokenLegal.
  ///
  /// In en, this message translates to:
  /// **'legal move'**
  String get tokenLegal;

  /// No description provided for @tokenNotSelectable.
  ///
  /// In en, this message translates to:
  /// **'not selectable'**
  String get tokenNotSelectable;

  /// No description provided for @firstToHomeUpper.
  ///
  /// In en, this message translates to:
  /// **'FIRST TO {n} HOME'**
  String firstToHomeUpper(int n);

  /// No description provided for @rematchStateIn.
  ///
  /// In en, this message translates to:
  /// **'in'**
  String get rematchStateIn;

  /// No description provided for @rematchStateWaiting.
  ///
  /// In en, this message translates to:
  /// **'waiting'**
  String get rematchStateWaiting;

  /// No description provided for @damaDrawEach.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Draw in 1 move each} other{Draw in {n} moves each}}'**
  String damaDrawEach(int n);

  /// No description provided for @damaHowToPlay.
  ///
  /// In en, this message translates to:
  /// **'How to play Dama'**
  String get damaHowToPlay;

  /// No description provided for @damaRuleTypes.
  ///
  /// In en, this message translates to:
  /// **'Two types'**
  String get damaRuleTypes;

  /// No description provided for @damaRuleTypesText.
  ///
  /// In en, this message translates to:
  /// **'Choose one before you play. Only how men capture differs.'**
  String get damaRuleTypesText;

  /// No description provided for @damaRuleDark.
  ///
  /// In en, this message translates to:
  /// **'Dark squares only'**
  String get damaRuleDark;

  /// No description provided for @damaRuleDarkText.
  ///
  /// In en, this message translates to:
  /// **'12 pieces each. Light moves first.'**
  String get damaRuleDarkText;

  /// No description provided for @damaRuleMen.
  ///
  /// In en, this message translates to:
  /// **'Men step forward'**
  String get damaRuleMen;

  /// No description provided for @damaRuleMenText.
  ///
  /// In en, this message translates to:
  /// **'One square diagonally forward onto an empty square.'**
  String get damaRuleMenText;

  /// No description provided for @damaRuleCapture.
  ///
  /// In en, this message translates to:
  /// **'Capture is compulsory'**
  String get damaRuleCapture;

  /// No description provided for @damaRuleCaptureAny.
  ///
  /// In en, this message translates to:
  /// **'Jump an enemy piece next to you (backward too in {type}). Keep jumping while you can.'**
  String damaRuleCaptureAny(String type);

  /// No description provided for @damaRuleCaptureForward.
  ///
  /// In en, this message translates to:
  /// **'Jump an enemy piece next to you, forward only. Keep jumping forward while you can.'**
  String get damaRuleCaptureForward;

  /// No description provided for @damaRuleCaptureBoth.
  ///
  /// In en, this message translates to:
  /// **'Jump an enemy piece next to you, forward or backward. Keep jumping while you can.'**
  String get damaRuleCaptureBoth;

  /// No description provided for @damaRuleMost.
  ///
  /// In en, this message translates to:
  /// **'Take the most'**
  String get damaRuleMost;

  /// No description provided for @damaRuleMostText.
  ///
  /// In en, this message translates to:
  /// **'If several captures exist you must take the one with the most pieces.'**
  String get damaRuleMostText;

  /// No description provided for @damaRuleKings.
  ///
  /// In en, this message translates to:
  /// **'Kings fly'**
  String get damaRuleKings;

  /// No description provided for @damaRuleKingsText.
  ///
  /// In en, this message translates to:
  /// **'A man that ends on the far row is crowned. Kings slide any distance and capture from afar, in every direction.'**
  String get damaRuleKingsText;

  /// No description provided for @damaRuleWinning.
  ///
  /// In en, this message translates to:
  /// **'Winning'**
  String get damaRuleWinning;

  /// No description provided for @damaRuleWinningText.
  ///
  /// In en, this message translates to:
  /// **'Take all enemy pieces, or leave your opponent with no move.'**
  String get damaRuleWinningText;

  /// No description provided for @damaRuleDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get damaRuleDraw;

  /// No description provided for @damaRuleDrawText.
  ///
  /// In en, this message translates to:
  /// **'13 moves each with no capture and no man moving is a draw. 1 king against 1 king: a draw at once. From 10 moves each before it, or at once when 6 pieces or less are left and both sides have a king, a player can offer a draw with \"Draw?\": the game ends only if the other accepts. You get your stake back, less the platform fee on it.'**
  String get damaRuleDrawText;

  /// No description provided for @bannerDraw.
  ///
  /// In en, this message translates to:
  /// **'DRAW'**
  String get bannerDraw;

  /// No description provided for @bannerCaptureCount.
  ///
  /// In en, this message translates to:
  /// **'CAPTURE {n}!'**
  String bannerCaptureCount(int n);

  /// No description provided for @bannerCapture.
  ///
  /// In en, this message translates to:
  /// **'CAPTURE!'**
  String get bannerCapture;

  /// No description provided for @bannerYourMove.
  ///
  /// In en, this message translates to:
  /// **'YOUR MOVE'**
  String get bannerYourMove;

  /// No description provided for @bannerNameMove.
  ///
  /// In en, this message translates to:
  /// **'{name}\'S MOVE'**
  String bannerNameMove(String name);

  /// No description provided for @damaYouTookAll.
  ///
  /// In en, this message translates to:
  /// **'You took every piece.'**
  String get damaYouTookAll;

  /// No description provided for @damaAllTaken.
  ///
  /// In en, this message translates to:
  /// **'All your pieces were taken.'**
  String get damaAllTaken;

  /// No description provided for @damaNoMoveThem.
  ///
  /// In en, this message translates to:
  /// **'{name} has no move left.'**
  String damaNoMoveThem(String name);

  /// No description provided for @damaNoMoveYou.
  ///
  /// In en, this message translates to:
  /// **'You have no move left.'**
  String get damaNoMoveYou;

  /// No description provided for @damaResignedThem.
  ///
  /// In en, this message translates to:
  /// **'{name} resigned.'**
  String damaResignedThem(String name);

  /// No description provided for @damaResignedYou.
  ///
  /// In en, this message translates to:
  /// **'You resigned.'**
  String get damaResignedYou;

  /// No description provided for @damaDrawOffer.
  ///
  /// In en, this message translates to:
  /// **'Draw?'**
  String get damaDrawOffer;

  /// No description provided for @damaDrawOffered.
  ///
  /// In en, this message translates to:
  /// **'Offered…'**
  String get damaDrawOffered;

  /// No description provided for @damaDrawAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Offer a draw?'**
  String get damaDrawAskTitle;

  /// No description provided for @damaDrawAskText.
  ///
  /// In en, this message translates to:
  /// **'If {name} accepts, the game ends now with no winner. If not, you play on.'**
  String damaDrawAskText(String name);

  /// No description provided for @damaDrawAskMoney.
  ///
  /// In en, this message translates to:
  /// **'Each player gets back {back} of {stake}.'**
  String damaDrawAskMoney(String back, String stake);

  /// No description provided for @damaDrawSend.
  ///
  /// In en, this message translates to:
  /// **'Offer draw'**
  String get damaDrawSend;

  /// No description provided for @damaDrawFrom.
  ///
  /// In en, this message translates to:
  /// **'{name} offers a draw'**
  String damaDrawFrom(String name);

  /// No description provided for @damaDrawBack.
  ///
  /// In en, this message translates to:
  /// **'You get back {back}'**
  String damaDrawBack(String back);

  /// No description provided for @damaDrawYes.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get damaDrawYes;

  /// No description provided for @damaDrawNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get damaDrawNo;

  /// No description provided for @damaDrawRefused.
  ///
  /// In en, this message translates to:
  /// **'{name} said no. Play on.'**
  String damaDrawRefused(String name);

  /// No description provided for @damaDrawAgreed.
  ///
  /// In en, this message translates to:
  /// **'Draw: both players agreed.'**
  String get damaDrawAgreed;

  /// No description provided for @damaDrawNotNow.
  ///
  /// In en, this message translates to:
  /// **'You can\'t offer a draw right now.'**
  String get damaDrawNotNow;

  /// No description provided for @damaDrawGone.
  ///
  /// In en, this message translates to:
  /// **'This offer has ended.'**
  String get damaDrawGone;

  /// No description provided for @damaDrawRule.
  ///
  /// In en, this message translates to:
  /// **'Draw: too many moves without a capture.'**
  String get damaDrawRule;

  /// No description provided for @matchFinished.
  ///
  /// In en, this message translates to:
  /// **'Match finished.'**
  String get matchFinished;

  /// No description provided for @syncingBoard.
  ///
  /// In en, this message translates to:
  /// **'Syncing the board…'**
  String get syncingBoard;

  /// No description provided for @waitingForName.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name}…'**
  String waitingForName(String name);

  /// No description provided for @sendingMove.
  ///
  /// In en, this message translates to:
  /// **'Sending your move…'**
  String get sendingMove;

  /// No description provided for @captureRuleLabel.
  ///
  /// In en, this message translates to:
  /// **'Capturing'**
  String get captureRuleLabel;

  /// No description provided for @captureMust.
  ///
  /// In en, this message translates to:
  /// **'Must capture'**
  String get captureMust;

  /// No description provided for @captureFree.
  ///
  /// In en, this message translates to:
  /// **'Capture optional'**
  String get captureFree;

  /// No description provided for @captureFreeRule.
  ///
  /// In en, this message translates to:
  /// **'Capturing is optional: play another move if you like, or stop after any capture.'**
  String get captureFreeRule;

  /// No description provided for @bannerMayCapture.
  ///
  /// In en, this message translates to:
  /// **'YOU CAN CAPTURE'**
  String get bannerMayCapture;

  /// No description provided for @damaCaptureOptional.
  ///
  /// In en, this message translates to:
  /// **'Capture, or play another move.'**
  String get damaCaptureOptional;

  /// No description provided for @damaChainMore.
  ///
  /// In en, this message translates to:
  /// **'{n} taken. You can take more.'**
  String damaChainMore(int n);

  /// No description provided for @damaChainTap.
  ///
  /// In en, this message translates to:
  /// **'Tap the next square, or your piece to finish.'**
  String get damaChainTap;

  /// No description provided for @damaRuleFreeText.
  ///
  /// In en, this message translates to:
  /// **'You may capture or play another move. After a capture you can stop or take more. If time runs out, the captures you made count.'**
  String get damaRuleFreeText;

  /// No description provided for @damaCaptureMost.
  ///
  /// In en, this message translates to:
  /// **'Capture is compulsory: take the most pieces.'**
  String get damaCaptureMost;

  /// No description provided for @damaCaptureCompulsory.
  ///
  /// In en, this message translates to:
  /// **'Capture is compulsory.'**
  String get damaCaptureCompulsory;

  /// No description provided for @damaTapPiece.
  ///
  /// In en, this message translates to:
  /// **'Tap a piece, then where it goes.'**
  String get damaTapPiece;

  /// No description provided for @damaReconnectTry.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting… try again in a moment.'**
  String get damaReconnectTry;

  /// No description provided for @damaWaitTurn.
  ///
  /// In en, this message translates to:
  /// **'Wait for your turn.'**
  String get damaWaitTurn;

  /// No description provided for @damaMustCapture.
  ///
  /// In en, this message translates to:
  /// **'You must capture: find the piece that can take.'**
  String get damaMustCapture;

  /// No description provided for @damaPieceCantMove.
  ///
  /// In en, this message translates to:
  /// **'That piece can’t move now.'**
  String get damaPieceCantMove;

  /// No description provided for @damaIllegalMove.
  ///
  /// In en, this message translates to:
  /// **'That move is not allowed. Syncing the board…'**
  String get damaIllegalMove;

  /// No description provided for @damaBoardChanged.
  ///
  /// In en, this message translates to:
  /// **'The board changed. Syncing…'**
  String get damaBoardChanged;

  /// No description provided for @damaLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get damaLight;

  /// No description provided for @damaDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get damaDark;

  /// No description provided for @damaSeatLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, {color}, {n} taken'**
  String damaSeatLabel(String name, String color, int n);

  /// No description provided for @toMove.
  ///
  /// In en, this message translates to:
  /// **'to move'**
  String get toMove;

  /// No description provided for @reqDeclined.
  ///
  /// In en, this message translates to:
  /// **'{name} declined.'**
  String reqDeclined(String name);

  /// No description provided for @reqCancelledBy.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled the request.'**
  String reqCancelledBy(String name);

  /// No description provided for @thePlayer.
  ///
  /// In en, this message translates to:
  /// **'The player'**
  String get thePlayer;

  /// No description provided for @reqWantsRematch.
  ///
  /// In en, this message translates to:
  /// **'{name} wants a rematch'**
  String reqWantsRematch(String name);

  /// No description provided for @reqWantsToPlay.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to play'**
  String reqWantsToPlay(String name);

  /// No description provided for @reqYoureIn.
  ///
  /// In en, this message translates to:
  /// **'You\'re in'**
  String get reqYoureIn;

  /// No description provided for @reqWaitingFor.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name}'**
  String reqWaitingFor(String name);

  /// No description provided for @reqGroupIncoming.
  ///
  /// In en, this message translates to:
  /// **'Everyone of the last game is asked. It starts when all say yes.'**
  String get reqGroupIncoming;

  /// No description provided for @reqAcceptToStart.
  ///
  /// In en, this message translates to:
  /// **'Accept to start the match now.'**
  String get reqAcceptToStart;

  /// No description provided for @reqTheyHaveMoment.
  ///
  /// In en, this message translates to:
  /// **'They have a moment to answer.'**
  String get reqTheyHaveMoment;

  /// No description provided for @acceptAndPlay.
  ///
  /// In en, this message translates to:
  /// **'Accept and play'**
  String get acceptAndPlay;

  /// No description provided for @cancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get cancelRequest;

  /// No description provided for @reqGame.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get reqGame;

  /// No description provided for @reqType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get reqType;

  /// No description provided for @reqYourStake.
  ///
  /// In en, this message translates to:
  /// **'Your stake'**
  String get reqYourStake;

  /// No description provided for @retryConnection.
  ///
  /// In en, this message translates to:
  /// **'Retry connection'**
  String get retryConnection;

  /// No description provided for @resumeMatch.
  ///
  /// In en, this message translates to:
  /// **'Resume match'**
  String get resumeMatch;

  /// No description provided for @dismissAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Dismiss announcement'**
  String get dismissAnnouncement;

  /// No description provided for @closeBanner.
  ///
  /// In en, this message translates to:
  /// **'Close banner'**
  String get closeBanner;

  /// No description provided for @fbFeedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get fbFeedback;

  /// No description provided for @fbComplaint.
  ///
  /// In en, this message translates to:
  /// **'Complaint'**
  String get fbComplaint;

  /// No description provided for @fbAdvice.
  ///
  /// In en, this message translates to:
  /// **'Advice'**
  String get fbAdvice;

  /// No description provided for @fbOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get fbOther;

  /// No description provided for @fbOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get fbOpen;

  /// No description provided for @fbReplied.
  ///
  /// In en, this message translates to:
  /// **'Replied'**
  String get fbReplied;

  /// No description provided for @fbClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get fbClosed;

  /// No description provided for @fbUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get fbUnknown;

  /// No description provided for @announcements.
  ///
  /// In en, this message translates to:
  /// **'Announcements'**
  String get announcements;

  /// No description provided for @playerChat.
  ///
  /// In en, this message translates to:
  /// **'Player chat'**
  String get playerChat;

  /// No description provided for @noAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'No announcements yet.'**
  String get noAnnouncements;

  /// No description provided for @pinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinned;

  /// No description provided for @dismissing.
  ///
  /// In en, this message translates to:
  /// **'Dismissing…'**
  String get dismissing;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @sendFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get sendFeedback;

  /// No description provided for @noFeedback.
  ///
  /// In en, this message translates to:
  /// **'No feedback yet.'**
  String get noFeedback;

  /// No description provided for @messageFromAdmin.
  ///
  /// In en, this message translates to:
  /// **'Message from admin'**
  String get messageFromAdmin;

  /// No description provided for @adminReply.
  ///
  /// In en, this message translates to:
  /// **'Admin reply'**
  String get adminReply;

  /// No description provided for @newAdminReply.
  ///
  /// In en, this message translates to:
  /// **'New admin reply'**
  String get newAdminReply;

  /// No description provided for @loadingDots.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loadingDots;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @feedbackSent.
  ///
  /// In en, this message translates to:
  /// **'Feedback sent.'**
  String get feedbackSent;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @messageLabel.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageLabel;

  /// No description provided for @enterMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a message.'**
  String get enterMessage;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sending;

  /// No description provided for @historyLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your match history.'**
  String get historyLoadFailed;

  /// No description provided for @historyLoadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load more matches.'**
  String get historyLoadMoreFailed;

  /// No description provided for @noMatchesYet.
  ///
  /// In en, this message translates to:
  /// **'No matches yet'**
  String get noMatchesYet;

  /// No description provided for @noMatchesText.
  ///
  /// In en, this message translates to:
  /// **'Your completed and active matches will appear here.'**
  String get noMatchesText;

  /// No description provided for @outcomeWon.
  ///
  /// In en, this message translates to:
  /// **'Won'**
  String get outcomeWon;

  /// No description provided for @outcomeLost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get outcomeLost;

  /// No description provided for @outcomeDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get outcomeDraw;

  /// No description provided for @outcomeRefunded.
  ///
  /// In en, this message translates to:
  /// **'Cancelled, refunded'**
  String get outcomeRefunded;

  /// No description provided for @gamePractice.
  ///
  /// In en, this message translates to:
  /// **'{game} practice'**
  String gamePractice(String game);

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// No description provided for @versus.
  ///
  /// In en, this message translates to:
  /// **'vs {names}'**
  String versus(String names);

  /// No description provided for @statusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get statusWaiting;

  /// No description provided for @statusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get statusReady;

  /// No description provided for @statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get statusInProgress;

  /// No description provided for @statusFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get statusFinished;

  /// No description provided for @matchDetails.
  ///
  /// In en, this message translates to:
  /// **'Match details'**
  String get matchDetails;

  /// No description provided for @matchLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this match.'**
  String get matchLoadFailed;

  /// No description provided for @youWon.
  ///
  /// In en, this message translates to:
  /// **'You won'**
  String get youWon;

  /// No description provided for @created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get created;

  /// No description provided for @finished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get finished;

  /// No description provided for @settlement.
  ///
  /// In en, this message translates to:
  /// **'Settlement'**
  String get settlement;

  /// No description provided for @viewTimeline.
  ///
  /// In en, this message translates to:
  /// **'Watch replay'**
  String get viewTimeline;

  /// No description provided for @matchTimeline.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get matchTimeline;

  /// No description provided for @timelineLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the replay.'**
  String get timelineLoadFailed;

  /// No description provided for @timelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'Moves are kept for 30 days, and for 1 day in practice.'**
  String get timelineEmpty;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navProfileShort.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfileShort;

  /// No description provided for @navFriends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get navFriends;

  /// No description provided for @playNow.
  ///
  /// In en, this message translates to:
  /// **'Play now'**
  String get playNow;

  /// No description provided for @gotCode.
  ///
  /// In en, this message translates to:
  /// **'Got a code from a friend?'**
  String get gotCode;

  /// No description provided for @gotCodeText.
  ///
  /// In en, this message translates to:
  /// **'Enter it to start your match.'**
  String get gotCodeText;

  /// No description provided for @messagesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load messages.'**
  String get messagesLoadFailed;

  /// No description provided for @messageNotSent.
  ///
  /// In en, this message translates to:
  /// **'Message not sent.'**
  String get messageNotSent;

  /// No description provided for @messageNotSentConnection.
  ///
  /// In en, this message translates to:
  /// **'Message not sent. Check your connection.'**
  String get messageNotSentConnection;

  /// No description provided for @matchChatLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load match chat.'**
  String get matchChatLoadFailed;

  /// No description provided for @chatRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Chat request failed.'**
  String get chatRequestFailed;

  /// No description provided for @chatsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet.\nTap the chat icon next to a player in the lobby.'**
  String get chatsEmpty;

  /// No description provided for @youPrefix.
  ///
  /// In en, this message translates to:
  /// **'You: '**
  String get youPrefix;

  /// No description provided for @startConversation.
  ///
  /// In en, this message translates to:
  /// **'Start a conversation with {name}'**
  String startConversation(String name);

  /// No description provided for @chatEmptyHi.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Say hi 👋'**
  String get chatEmptyHi;

  /// No description provided for @messageHint.
  ///
  /// In en, this message translates to:
  /// **'Message…'**
  String get messageHint;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @notification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get notification;

  /// No description provided for @notificationsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications.'**
  String get notificationsLoadFailed;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get noNotifications;

  /// No description provided for @homeHello.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get homeHello;

  /// No description provided for @lobbyReadyToPlay.
  ///
  /// In en, this message translates to:
  /// **'Ready to play'**
  String get lobbyReadyToPlay;

  /// No description provided for @lobbyReadyNowCount.
  ///
  /// In en, this message translates to:
  /// **'{count} now'**
  String lobbyReadyNowCount(int count);

  /// No description provided for @lobbyStopLooking.
  ///
  /// In en, this message translates to:
  /// **'Stop looking'**
  String get lobbyStopLooking;

  /// No description provided for @lobbyStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get lobbyStop;

  /// No description provided for @replayGone.
  ///
  /// In en, this message translates to:
  /// **'This replay is no longer available'**
  String get replayGone;

  /// No description provided for @filterHuman.
  ///
  /// In en, this message translates to:
  /// **'Human'**
  String get filterHuman;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterAllResults.
  ///
  /// In en, this message translates to:
  /// **'All results'**
  String get filterAllResults;

  /// No description provided for @noMatchesFiltered.
  ///
  /// In en, this message translates to:
  /// **'No matches for this filter'**
  String get noMatchesFiltered;

  /// No description provided for @replayPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get replayPlay;

  /// No description provided for @replayPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get replayPause;

  /// No description provided for @replayPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous move'**
  String get replayPrevious;

  /// No description provided for @replayNext.
  ///
  /// In en, this message translates to:
  /// **'Next move'**
  String get replayNext;

  /// No description provided for @replayStart.
  ///
  /// In en, this message translates to:
  /// **'To the start'**
  String get replayStart;

  /// No description provided for @replayEnd.
  ///
  /// In en, this message translates to:
  /// **'To the end'**
  String get replayEnd;

  /// No description provided for @replaySpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get replaySpeed;

  /// No description provided for @welcomeLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome! Choose your language'**
  String get welcomeLanguageTitle;

  /// No description provided for @welcomeThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your look'**
  String get welcomeThemeTitle;

  /// No description provided for @welcomeThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The whole app changes right away.'**
  String get welcomeThemeSubtitle;

  /// No description provided for @welcomeTableTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your table'**
  String get welcomeTableTitle;

  /// No description provided for @welcomeOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to play'**
  String get welcomeOptionsTitle;

  /// No description provided for @welcomeOptionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'These settings suit most players. Change any you like.'**
  String get welcomeOptionsSubtitle;

  /// No description provided for @welcomeRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get welcomeRecommended;

  /// No description provided for @welcomeLater.
  ///
  /// In en, this message translates to:
  /// **'You can change all of this later in your profile.'**
  String get welcomeLater;

  /// No description provided for @welcomeNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get welcomeNext;

  /// No description provided for @welcomeSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get welcomeSkip;

  /// No description provided for @welcomeStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get welcomeStart;

  /// No description provided for @welcomeStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String welcomeStep(int step, int total);

  /// No description provided for @captureClaim.
  ///
  /// In en, this message translates to:
  /// **'Forget and lose it'**
  String get captureClaim;

  /// No description provided for @captureClaimRule.
  ///
  /// In en, this message translates to:
  /// **'Capturing is optional, but if you miss one your opponent can take the piece that forgot, before their next move.'**
  String get captureClaimRule;

  /// No description provided for @damaClaimButton.
  ///
  /// In en, this message translates to:
  /// **'Forgot!'**
  String get damaClaimButton;

  /// No description provided for @damaClaimTake.
  ///
  /// In en, this message translates to:
  /// **'Take'**
  String get damaClaimTake;

  /// No description provided for @damaClaimHint.
  ///
  /// In en, this message translates to:
  /// **'Move, or tap a piece that forgot to capture.'**
  String get damaClaimHint;

  /// No description provided for @damaClaimReady.
  ///
  /// In en, this message translates to:
  /// **'Did it forget to capture? Tap it again to take it.'**
  String get damaClaimReady;

  /// No description provided for @damaClaimRight.
  ///
  /// In en, this message translates to:
  /// **'Right! {name} forgot to capture. Now your move.'**
  String damaClaimRight(String name);

  /// No description provided for @damaClaimLost.
  ///
  /// In en, this message translates to:
  /// **'{name} took your piece: it forgot to capture.'**
  String damaClaimLost(String name);

  /// No description provided for @damaClaimWrong.
  ///
  /// In en, this message translates to:
  /// **'That piece missed nothing. Now your move.'**
  String get damaClaimWrong;

  /// No description provided for @damaClaimUsed.
  ///
  /// In en, this message translates to:
  /// **'You can ask once, before you move.'**
  String get damaClaimUsed;

  /// No description provided for @damaClaimHow1.
  ///
  /// In en, this message translates to:
  /// **'Your opponent could capture but moved another piece, or took fewer than possible.'**
  String get damaClaimHow1;

  /// No description provided for @damaClaimHow2.
  ///
  /// In en, this message translates to:
  /// **'Before you move, tap that piece, then tap “Take” on it.'**
  String get damaClaimHow2;

  /// No description provided for @damaClaimHow3.
  ///
  /// In en, this message translates to:
  /// **'Right: the piece is gone and you still move. Wrong: no second try this turn. If you move first, the chance is gone.'**
  String get damaClaimHow3;

  /// No description provided for @damaClaimNoHelp.
  ///
  /// In en, this message translates to:
  /// **'The app never shows who can capture, so look carefully.'**
  String get damaClaimNoHelp;

  /// No description provided for @commonGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get commonGotIt;

  /// No description provided for @roomResult.
  ///
  /// In en, this message translates to:
  /// **'Room result'**
  String get roomResult;

  /// No description provided for @roomRoundsWon.
  ///
  /// In en, this message translates to:
  /// **'Rounds won'**
  String get roomRoundsWon;

  /// No description provided for @roomRoundsLost.
  ///
  /// In en, this message translates to:
  /// **'Rounds lost'**
  String get roomRoundsLost;

  /// No description provided for @roomFromRounds.
  ///
  /// In en, this message translates to:
  /// **'From rounds'**
  String get roomFromRounds;

  /// No description provided for @roomFromSideStakes.
  ///
  /// In en, this message translates to:
  /// **'From side stakes'**
  String get roomFromSideStakes;

  /// No description provided for @roomResultNote.
  ///
  /// In en, this message translates to:
  /// **'Since sitting down in this room, fee included. Wallets are never shown to others.'**
  String get roomResultNote;

  /// No description provided for @roomFinished.
  ///
  /// In en, this message translates to:
  /// **'You finished {amount} in this room.'**
  String roomFinished(String amount);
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
      <String>['am', 'en', 'om', 'ti'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'am':
      return AppLocalizationsAm();
    case 'en':
      return AppLocalizationsEn();
    case 'om':
      return AppLocalizationsOm();
    case 'ti':
      return AppLocalizationsTi();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
