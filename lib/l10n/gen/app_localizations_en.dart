// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Friends Chewata';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonTryAgain => 'Try again';

  @override
  String get commonDefault => 'Default';

  @override
  String get commonPlayer => 'Player';

  @override
  String get commonLoading => 'Loading';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSubtitle =>
      'Choose the language of the app. It changes right away.';

  @override
  String get navPlay => 'Play';

  @override
  String get navGames => 'Games';

  @override
  String get navMatchHistory => 'Match history';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navAlerts => 'Alerts';

  @override
  String get navMessages => 'Messages';

  @override
  String get navAccount => 'Account';

  @override
  String get navWallet => 'Wallet';

  @override
  String get navProfile => 'Profile and settings';

  @override
  String get navLobby => 'Lobby';

  @override
  String get walletBalance => 'Balance';

  @override
  String walletLockedInMatch(String amount) {
    return '$amount in a match';
  }

  @override
  String get walletDeposit => 'Deposit';

  @override
  String get walletWithdraw => 'Withdraw';

  @override
  String get autoMatchTitle => 'Auto-match';

  @override
  String get autoMatchSubtitle => 'Start with the next player ready';

  @override
  String get profileAppearance => 'Appearance';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'System';

  @override
  String get soundTitle => 'Game sounds';

  @override
  String get soundSubtitle => 'Dice, moves and wins.';

  @override
  String get hapticsTitle => 'Haptics';

  @override
  String get fastAnimationsTitle => 'Fast animations';

  @override
  String get fastAnimationsSubtitle =>
      'Quicker dice and token moves for experienced players.';

  @override
  String get tableBackgroundTitle => 'Table background';

  @override
  String get tableBackgroundSubtitle =>
      'Shown around the board in Ludo, Dama and Karta.';

  @override
  String get tableBackgroundNote =>
      'Buna, Mesob and Tilet are drawn here. The others are pictures saved in the app.';

  @override
  String get changePassword => 'Change password';

  @override
  String get signOut => 'Sign out';

  @override
  String get accountStatusActive => 'Active';

  @override
  String get accountStatusBlocked => 'Blocked';

  @override
  String get accountStatusSuspended => 'Suspended';

  @override
  String get sceneBuna => 'Coffee ceremony';

  @override
  String get sceneMesob => 'Mesob basket';

  @override
  String get sceneTilet => 'Woven border';

  @override
  String get sceneGondar => 'Gondar';

  @override
  String get sceneOrbit => 'Orbit';

  @override
  String get sceneLalibela => 'Lalibela';

  @override
  String get sceneAxum => 'Axum';

  @override
  String get sceneAurora => 'Aurora';

  @override
  String get sceneReef => 'Reef';

  @override
  String get sceneNeon => 'Neon';

  @override
  String get sceneRelic => 'Relic';

  @override
  String get sceneClassic => 'Classic';

  @override
  String get authWelcomeBack => 'Welcome back';

  @override
  String get authSignInSubtitle => 'Sign in to play your friends.';

  @override
  String get authNewHere => 'New here?';

  @override
  String get authCreateAnAccount => 'Create an account';

  @override
  String get authPhoneNumber => 'Phone number';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authCreateAccountSubtitle =>
      'Verify your phone, then choose a password.';

  @override
  String get authHaveAccount => 'Already have an account? Sign in';

  @override
  String get authFullName => 'Full name';

  @override
  String get authPassword => 'Password';

  @override
  String get authConfirmPassword => 'Confirm password';

  @override
  String get authPasswordsDoNotMatch => 'Passwords do not match.';

  @override
  String get authCurrentPassword => 'Current password';

  @override
  String get authNewPassword => 'New password';

  @override
  String get authConfirmNewPassword => 'Confirm new password';

  @override
  String get authResetPassword => 'Reset password';

  @override
  String get authResetDone => 'Password reset. Sign in with your new password.';

  @override
  String get authResetSubtitle =>
      'We send a code to your phone, then you choose a new password.';

  @override
  String get authPasswordChanged =>
      'Password changed. Sign in with your new password.';

  @override
  String get authSessionEnded =>
      'Your session has ended. Please sign in again.';

  @override
  String get authOffline =>
      'We can\'t reach Friends right now. Check your connection and try again.';

  @override
  String get smsResetHint =>
      'If this number is eligible, a reset code will arrive by SMS.';

  @override
  String get smsEnterCode => 'Enter the code sent by SMS.';

  @override
  String get smsCodeLabel => 'SMS code';

  @override
  String get smsCodeInvalid => 'Enter the four-digit code.';

  @override
  String get smsChangeNumber => 'Change number';

  @override
  String get smsSending => 'Sending…';

  @override
  String smsResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get smsResend => 'Resend code';

  @override
  String get smsSend => 'Send SMS code';

  @override
  String get splashTagline => 'Ludo, Dama and Karta with friends';

  @override
  String get splashConnecting => 'Connecting…';

  @override
  String get splashWaking => 'Waking up the server, almost there…';

  @override
  String validatorRequired(String field) {
    return '$field is required.';
  }

  @override
  String get validatorThisField => 'This field';

  @override
  String get validatorPhone => 'Enter a valid phone number.';

  @override
  String get validatorPasswordShort => 'Use at least 8 characters.';

  @override
  String get validatorAmount => 'Enter a valid amount greater than zero.';

  @override
  String get fieldAmount => 'Amount';

  @override
  String get errorNetwork =>
      'Unable to reach the server. Check your connection and try again.';

  @override
  String get errorValidation => 'Please check the information and try again.';

  @override
  String get errorSessionExpired => 'Your session has expired.';

  @override
  String get errorAccountBlocked =>
      'Your account is currently unavailable. Please contact support.';

  @override
  String get errorForbidden => 'You are not allowed to perform this action.';

  @override
  String get errorConflict => 'This action conflicts with the current state.';

  @override
  String get errorServerDown =>
      'The service is temporarily unavailable. Please try again.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get socketTimeout => 'The connection timed out.';

  @override
  String get socketReconnecting => 'Reconnecting…';

  @override
  String get socketBadAck => 'The server sent an unexpected answer.';

  @override
  String get socketAckTimeout => 'The server did not answer in time.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get commonBack => 'Back';

  @override
  String get gameLudo => 'Ludo';

  @override
  String get gameDama => 'Dama';

  @override
  String get gameKarta => 'Karta';

  @override
  String get gameKartaLatLat => 'Karta Lat Lat';

  @override
  String get authGamesLine => 'Ludo, Dama and Karta';

  @override
  String get authPlayResponsibly => 'Play responsibly';

  @override
  String get variantDamaForwardName => 'Forward captures';

  @override
  String get variantDamaForwardHint => 'Men capture forward only';

  @override
  String get variantDamaForwardRule => 'Men capture forward only.';

  @override
  String get variantDamaClassicName => 'All-way captures';

  @override
  String get variantDamaClassicHint => 'Men capture forward and back';

  @override
  String get variantDamaClassicRule => 'Men capture forward and backward.';

  @override
  String get variantLudoClassicName => 'Send home';

  @override
  String get variantLudoClassicHint => 'A hit token goes back home';

  @override
  String get variantLudoClassicRule =>
      'Landing on an opponent sends it back home.';

  @override
  String get variantLudoNoCaptureName => 'No send home';

  @override
  String get variantLudoNoCaptureHint => 'Nobody is sent home';

  @override
  String get variantLudoNoCaptureRule =>
      'Nobody is sent home: tokens can share a square.';

  @override
  String get variantLudoMissedName => 'Miss a hit, lose';

  @override
  String get variantLudoMissedHint => 'Skip a send-home and you lose';

  @override
  String get variantLudoMissedRule =>
      'If you can send an opponent\'s token home, do it or bring one of your own to the finish. Any other move loses the match.';

  @override
  String get variantKartaClassicName => 'One on one';

  @override
  String get variantKartaClassicHint => 'First to win 3 rounds';

  @override
  String get variantKartaClassicRule =>
      'One opponent: the first to win 3 rounds takes the pot.';

  @override
  String get variantKartaTableName => 'Table';

  @override
  String get variantKartaTableHint => 'Winner deals, each round pays';

  @override
  String get variantKartaTableRule =>
      'Up to 4 at a table. Each round is 1v1 and pays at once; the winner keeps dealing and the next in line plays.';

  @override
  String get gameLudoTagline => 'Race home · 1v1 to 4 players';

  @override
  String get gameDamaTagline => 'Ethiopian draughts';

  @override
  String get gameKartaTagline => 'Call the card, catch it first';

  @override
  String get gameBingo => 'Bingo';

  @override
  String get gameChess => 'Chess';

  @override
  String get gameCards => 'Card Games';

  @override
  String get gameTicTacToe => 'Tic-Tac-Toe';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String gamePlay(String game) {
    return 'Play $game';
  }

  @override
  String get gameLive => 'Live';

  @override
  String gameComingSoonLabel(String game) {
    return '$game, coming soon';
  }

  @override
  String gameComingSoonSnack(String game) {
    return '$game is coming soon.';
  }

  @override
  String get allGames => 'All games';

  @override
  String get pickerGameType => 'Game type';

  @override
  String pickerVariantLabel(String name, String rule) {
    return '$name, $rule';
  }

  @override
  String pickerReadyCount(int count) {
    return '$count ready';
  }

  @override
  String get goalAllHome => 'All 4 home';

  @override
  String goalFirstTo(int goal) {
    return 'First to $goal home';
  }

  @override
  String get goalTokensToWin => 'Tokens to win';

  @override
  String seatsUpTo(int count) {
    return 'Up to $count at the table';
  }

  @override
  String get players1v1 => '1 v 1';

  @override
  String playersCount(int count) {
    return '$count players';
  }

  @override
  String get seatsAtTable => 'Seats at the table';

  @override
  String get playersLabel => 'Players';

  @override
  String tableOf(int count) {
    return 'Table of $count';
  }

  @override
  String get ludoTogetherTitle => 'Two together are safe';

  @override
  String get ludoTogetherText =>
      'Balls on the same square never block the way: pass them, or stop there too. Two or more of one player together can\'t be sent home; one alone can. If all the balls you can move are on the same square, one moves by itself.';

  @override
  String get ludoTogetherShort =>
      'Balls together never block the way. Two of one player together can\'t be sent home; one alone can.';

  @override
  String get ludoTogetherNoHome =>
      'Balls together never block the way: pass them, or stop there too.';

  @override
  String get chatEmojis => 'Emojis';

  @override
  String get emojiCredit =>
      'Animated emojis: Noto Emoji by Google, CC BY 4.0, made smaller';

  @override
  String get gameInfo => 'Game info';

  @override
  String get gameInfoClock => 'The game goes on while you read.';

  @override
  String get gameInfoToWin => 'To win';

  @override
  String get gameInfoStakeEach => 'Each player\'s stake';

  @override
  String get gameInfoTotal => 'Total';

  @override
  String get gameInfoFree => 'Free practice';

  @override
  String get gameInfoTurnTime => 'Time per turn';

  @override
  String gameInfoSeconds(int seconds) {
    return '$seconds seconds';
  }

  @override
  String get gameInfoMissedTurns => 'Missed turns';

  @override
  String gameInfoMissedLose(int count) {
    return '$count in a row lose the game';
  }

  @override
  String get gameInfoFailed => 'Couldn\'t load the money details.';

  @override
  String get gameTypesTitle => 'Game types';

  @override
  String get gameTypesSubtitle =>
      'Each stake is one type. Only what is listed differs.';

  @override
  String get ludoSixToStartTitle => 'A six to start';

  @override
  String get ludoSixToStartText =>
      'Only a six brings a token out. One roll per turn; a six, a capture or a token home gives another roll. Three sixes in a row end the turn.';

  @override
  String get ludoEntryHelpTitle => 'More sixes for everyone';

  @override
  String get ludoEntryHelpText =>
      'The first roll of every turn is a six 60% of the time, all through the game. It is never certain. Extra rolls and the roll for who starts are always 1 in 6. The same for every player.';

  @override
  String get lobbyRequestCancelled => 'Your game request will be cancelled.';

  @override
  String lobbyLeaveRoomOf(int count) {
    return 'You will leave your $count-player room.';
  }

  @override
  String lobbyReadyAtStops(String amount) {
    return 'You\'re ready at $amount; that will stop.';
  }

  @override
  String get lobbyReadyStops => 'You\'re ready; that will stop.';

  @override
  String lobbyLeaveGame(String game) {
    return 'Leave $game?';
  }

  @override
  String lobbyThenOpens(String what, String game) {
    return '$what Then $game opens.';
  }

  @override
  String get commonStay => 'Stay';

  @override
  String lobbyLeaveAndPlay(String game) {
    return 'Leave and play $game';
  }

  @override
  String get lobbyServerUnreachable =>
      'Couldn\'t reach the server. Check your internet and try again.';

  @override
  String lobbyNoStakes(String game) {
    return 'No stakes are available for $game right now.';
  }

  @override
  String get lobbyAnswerFirst => 'Answer the request first.';

  @override
  String get commonMenu => 'Menu';

  @override
  String lobbySwitchGameLabel(String game) {
    return '$game, switch game';
  }

  @override
  String get lobbyPracticeTooltip => 'Practice with a bot (free)';

  @override
  String get commonMore => 'More';

  @override
  String get lobbyJoinWithCode => 'Join with a code';

  @override
  String get lobbyInviteFriend => 'Invite a friend';

  @override
  String get lobbyHowToPlay => 'How to play';

  @override
  String lobbyNeedToPlay(String amount, String name) {
    return 'You need $amount to play $name.';
  }

  @override
  String get addFunds => 'Add funds';

  @override
  String get fundsShortTitle => 'Not enough balance';

  @override
  String fundsShortText(String need, String stake, String balance) {
    return 'You need $need more to play for $stake. Your balance is $balance.';
  }

  @override
  String fundsDepositAmount(String amount) {
    return 'Deposit $amount';
  }

  @override
  String depositToPlay(String amount) {
    return 'Add at least $amount to play. You\'ll go back to the game as soon as it\'s in your balance.';
  }

  @override
  String lobbyNeedForRound(String amount) {
    return 'You need $amount for a round at this table.';
  }

  @override
  String lobbyNeedToJoinRoom(String amount) {
    return 'You need $amount to join this room.';
  }

  @override
  String get reconnecting => 'Reconnecting…';

  @override
  String get lobbySwitchGame => 'Switch game';

  @override
  String get lobbyHere => 'Here';

  @override
  String get lobbyReconnect => 'Reconnect';

  @override
  String get lobbyRefresh => 'Refresh';

  @override
  String lobbyChatUnread(int count) {
    return 'Lobby chat, $count unread';
  }

  @override
  String get lobbyChat => 'Lobby chat';

  @override
  String get commonClose => 'Close';

  @override
  String get lobbyChatEmpty => 'No messages yet. Say hello to the lobby.';

  @override
  String get lobbyNoLiveRooms => 'No live rooms yet';

  @override
  String lobbyLiveRooms(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count live rooms · join any time',
      one: '1 live room · join any time',
    );
    return '$_temp0';
  }

  @override
  String get lobbyNoGroupGames => 'No 3–4 player games yet';

  @override
  String lobbyWaitingForPlayers(int count) {
    return '$count waiting for players';
  }

  @override
  String get lobbyCreateRoom => 'Create room';

  @override
  String get lobbyGroupButton => '3–4 players';

  @override
  String get lobbyEmptyTitle => 'No one is ready yet';

  @override
  String get lobbyEmptyRooms =>
      'Tap \"I\'m ready\" below for 1v1, or 3–4 players above to play in a group.';

  @override
  String get lobbyEmptyKarta =>
      'Tap \"I\'m ready\" below for 1v1, or Create room above for 2–4 players.';

  @override
  String get lobbyEmptyPlain =>
      'Tap \"I\'m ready\" below so others can play you.';

  @override
  String get commonYou => 'You';

  @override
  String nameYou(String name) {
    return '$name (you)';
  }

  @override
  String roomMorePlayers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more players to start',
      one: '1 more player to start',
    );
    return '$_temp0';
  }

  @override
  String get roomYours => 'Your room';

  @override
  String get roomLabel => 'Room';

  @override
  String roomPlayersOf(int count, int seats) {
    return '$count of $seats players';
  }

  @override
  String get commonLeave => 'Leave';

  @override
  String get commonJoin => 'Join';

  @override
  String get commonEdit => 'Edit';

  @override
  String get playerInRequest => 'In a request';

  @override
  String get playerBrowsing => 'Browsing';

  @override
  String playerMessage(String name) {
    return 'Message $name';
  }

  @override
  String get playButton => 'Play';

  @override
  String get playerReady => 'ready';

  @override
  String playerPlaysColor(String color) {
    return 'plays $color';
  }

  @override
  String playerYouWouldPlay(String color) {
    return 'you would play $color';
  }

  @override
  String get readyLabel => 'Ready';

  @override
  String get readyNow => 'Ready now';

  @override
  String readyMinutes(int minutes) {
    return 'Ready ${minutes}m';
  }

  @override
  String get panelShow => 'Show the panel';

  @override
  String get panelHide => 'Hide the panel';

  @override
  String get imReady => 'I\'m ready';

  @override
  String imReadyAt(String amount) {
    return 'I\'m ready · $amount';
  }

  @override
  String get autoMatchOn => 'Auto-match on';

  @override
  String winnerGets(String amount) {
    return 'Winner gets $amount';
  }

  @override
  String get winnerGetsLabel => 'Winner gets';

  @override
  String secondsPerMove(int seconds) {
    return '${seconds}s per move';
  }

  @override
  String get readyRequestOpen => 'A request is open…';

  @override
  String readyWaitingFill(int fill, int seats) {
    return 'Waiting for players $fill/$seats';
  }

  @override
  String get readyLooking => 'Looking for a player…';

  @override
  String get readyWaitingSomeone => 'Waiting for someone to play you';

  @override
  String readyYoureReady(String status) {
    return 'You\'re ready. $status';
  }

  @override
  String get colorRandom => 'Random';

  @override
  String seatsInLabel(int filled, int seats) {
    return '$filled of $seats players in';
  }

  @override
  String tableRowLabel(int seated, int seats, String amount, String names) {
    return 'Table, $seated of $seats seats, $amount a round, $names';
  }

  @override
  String roomOfHost(String host) {
    return '$host\'s room';
  }

  @override
  String get roomWaitingToStart => 'Waiting to start';

  @override
  String roundNumber(int round) {
    return 'Round $round';
  }

  @override
  String get stakeAddFundsToPlay => 'add funds to play';

  @override
  String get otherAmount => 'Other amount';

  @override
  String stakeSmallest(int amount) {
    return 'The smallest stake is $amount ETB.';
  }

  @override
  String stakeLargest(String amount) {
    return 'The largest stake is $amount.';
  }

  @override
  String stakeYourBalance(String amount) {
    return 'Your balance is $amount.';
  }

  @override
  String get stakeAnyAmountTitle => 'Play for any amount';

  @override
  String get stakeAnyAmountText =>
      'Your stake shows in the lobby for everyone. Anyone ready at this amount can play you.';

  @override
  String balanceAmount(String amount) {
    return 'Balance $amount';
  }

  @override
  String amountEtb(int amount) {
    return '$amount ETB';
  }

  @override
  String playForAmount(String amount) {
    return 'Play for $amount';
  }

  @override
  String get enterAnAmount => 'Enter an amount';

  @override
  String get createARoom => 'Create a room';

  @override
  String roomStartsWhen(int count) {
    return 'It starts when $count players are in. Nothing is paid until it starts.';
  }

  @override
  String get roomGoal => 'Goal';

  @override
  String get roomYourColour => 'Your colour';

  @override
  String get stakeLabel => 'Stake';

  @override
  String get prizeLabel => 'Prize';

  @override
  String joinHostRoomCount(String host, int count, int seats) {
    return 'Join $host\'s room $count/$seats';
  }

  @override
  String get kartaCreateRoomText =>
      'You deal first. Players join any time while a seat is free; you start once someone is in (it starts by itself when full). Each round pays at once: the winner keeps dealing, the next in line chooses.';

  @override
  String get roomSeats => 'Seats';

  @override
  String get stakePerRound => 'Stake per round';

  @override
  String get eachRoundWinnerGets => 'Each round, the winner gets';

  @override
  String createRoomSeats(int seats) {
    return 'Create room · $seats seats';
  }

  @override
  String joinHostRoomQ(String host) {
    return 'Join $host\'s room?';
  }

  @override
  String joinRoomText(int count, int seats) {
    return '$count of $seats are in. It starts when $seats players are in; your stake is paid only then. You can leave until it starts.';
  }

  @override
  String joinAmount(String amount) {
    return 'Join · $amount';
  }

  @override
  String get notNow => 'Not now';

  @override
  String get inviteText =>
      'Send this code to your friend. They enter it under \"Got a code from a friend?\" and the match starts.';

  @override
  String get copyCode => 'Copy code';

  @override
  String get cancelling => 'Cancelling…';

  @override
  String get cancelInvite => 'Cancel invite';

  @override
  String get codeCopied => 'Code copied';

  @override
  String get termGameType => 'game type';

  @override
  String get termStake => 'stake';

  @override
  String get termGoal => 'goal';

  @override
  String playNameForAmount(String name, String amount) {
    return 'Play $name for $amount?';
  }

  @override
  String theirTypeTerms(String name, String type, String rule, String terms) {
    return '$name plays $type: $rule You play on their terms ($terms).';
  }

  @override
  String theirTerms(String name, String terms) {
    return 'You play on $name\'s terms ($terms).';
  }

  @override
  String get leaveLobbyTitle => 'Leave the lobby?';

  @override
  String get leaveLobbyText => 'Other players will no longer see you as ready.';

  @override
  String get joinCouldNot => 'Could not join. Check your connection.';

  @override
  String get joinCodeText =>
      'Enter the code your friend sent. The match starts right away.';

  @override
  String get joinMatch => 'Join match';

  @override
  String get lobbyOpenFailed =>
      'Could not open the lobby. Check your connection.';

  @override
  String get lobbyJoinTableFailed => 'Could not join the table.';

  @override
  String get lobbyRequestFailed => 'Could not send the request.';

  @override
  String get lobbyInviteFailed => 'Could not create an invite.';

  @override
  String get inviteNotFound => 'That code does not exist or has expired.';

  @override
  String get inviteGone => 'That invite is no longer available.';

  @override
  String get inviteSelf => 'This is your own invite code.';

  @override
  String get inviteLowBalance =>
      'Your balance is below the stake for this game.';

  @override
  String get chatSendFailed => 'Could not send message.';

  @override
  String get errorTryAgain => 'Something went wrong. Try again.';

  @override
  String get errLowBalance =>
      'Your balance is below this stake. Add funds to play.';

  @override
  String get errActiveMatch => 'Finish your current match first.';

  @override
  String get errTargetNotReady => 'That player is no longer ready.';

  @override
  String get errUserBusy => 'That player is already in another request.';

  @override
  String get errLobbyRejoin => 'Reconnecting to the lobby…';

  @override
  String get errRequestExpired => 'The request expired.';

  @override
  String get errRequestClosed => 'That request is no longer open.';

  @override
  String get errTableAutoOnly => 'This table fills by itself: tap I\'m ready.';

  @override
  String get errTableFull => 'That table just filled up.';

  @override
  String get errTableClosed => 'That table has closed.';

  @override
  String get errAlreadySeated => 'You are already at a table.';

  @override
  String get errRateLimited => 'Slow down a little and try again.';

  @override
  String get errSlowConnection => 'Connection is slow. Try again in a moment.';

  @override
  String get hubStorageFailed =>
      'Session storage failed in the browser. Log out and sign in again.';

  @override
  String get hubLoadFailed => 'Could not load games right now.';

  @override
  String get tableOpenFailed => 'Could not open the table.';

  @override
  String get tableOpenFailedConnection =>
      'Could not open the table. Check your connection.';

  @override
  String get slowConnectionTryAgain => 'Slow connection. Try again.';

  @override
  String get tableEndedBalance =>
      'You left the table: your balance is below the stake.';

  @override
  String get tableEndedOffline =>
      'You left the table because you were offline.';

  @override
  String get tableEndedLeft => 'You left the table.';

  @override
  String get tableEndedClosed => 'The table has closed: not enough players.';

  @override
  String get tableErrStake => 'Choose another stake.';

  @override
  String get tableErrClosed => 'This table has closed.';

  @override
  String get tableErrCannotStart => 'Wait for at least one more player.';

  @override
  String get tableErrSeats => 'Choose 2 to 4 seats.';

  @override
  String get tableErrFull => 'This room is full.';

  @override
  String get tableErrWholeBirr => 'Choose a whole amount in birr.';

  @override
  String get tableErrBalance => 'Your balance is too low for that.';

  @override
  String get tableErrActiveMatch => 'Finish your match first.';

  @override
  String get tableErrUpdateApp => 'Update the app to play in Karta rooms.';

  @override
  String get tableErrCallOpen => 'A call is already open. Answer it first.';

  @override
  String get tableErrCallUsed => 'You already called this round.';

  @override
  String get tableErrSittingOut => 'Tap I\'m in to call a stake.';

  @override
  String get tableErrNoCall => 'That call is already decided.';

  @override
  String get tableErrInRound => 'Finish this round first.';

  @override
  String get tableErrNeedTwo => 'Two players must stay in.';

  @override
  String get tableErrNotStarted => 'Start the room first.';

  @override
  String get tableErrPractice => 'Practice has no stakes.';

  @override
  String get tableErrSideClosed =>
      'Stakes open between rounds, before any card is turned.';

  @override
  String get tableErrSideGone => 'That offer is no longer open.';

  @override
  String get tableErrSideSameSide => 'You are on the same side as that offer.';

  @override
  String get tableErrSideOneOffer => 'You already have an open offer.';

  @override
  String get tableErrSideInvalid => 'That stake is not possible.';

  @override
  String get opponent => 'Opponent';

  @override
  String get matchJoinFailed =>
      'Could not join this match. Check your connection and try again.';

  @override
  String get matchRecoveryPending =>
      'Connection restored, but match recovery is still pending.';

  @override
  String get matchNotYourTurn => 'It is not your turn.';

  @override
  String get matchNotPossible => 'That is not possible right now.';

  @override
  String get matchSyncing => 'The table changed. Syncing…';

  @override
  String get kartaOnlyDealerShuffles => 'Only the dealer shuffles.';

  @override
  String get kartaNoShufflesLeft => 'No shuffles left this round.';

  @override
  String get matchRejoining => 'Rejoining the match room…';

  @override
  String get matchEnded => 'This match has ended.';

  @override
  String get matchMoveNotSent => 'Reconnecting… your move was not sent.';

  @override
  String get matchSlowSyncing => 'Slow connection. Syncing the table…';

  @override
  String get matchRequestFailed => 'The game request failed.';

  @override
  String kartaRankLabel(String rank) {
    return 'Rank $rank';
  }

  @override
  String kartaCardLabel(String rank, String suit) {
    return '$rank of $suit';
  }

  @override
  String get suitSpades => 'spades';

  @override
  String get suitHearts => 'hearts';

  @override
  String get suitDiamonds => 'diamonds';

  @override
  String get suitClubs => 'clubs';

  @override
  String get backToLobby => 'Back to the lobby';

  @override
  String kartaRoundStartsSoon(int round) {
    return 'Round $round starts soon…';
  }

  @override
  String get kartaSeatingNext => 'Seating the next round…';

  @override
  String get leavePracticeTitle => 'Leave practice?';

  @override
  String get leavePracticeText =>
      'The practice room closes. Nothing is taken from your wallet.';

  @override
  String get leaveRoomTitle => 'Leave the room?';

  @override
  String get leaveRoomNotStarted =>
      'The game hasn\'t started, so nothing is taken from your wallet.';

  @override
  String get leaveRoomSittingOut =>
      'You\'re sitting out, so nothing is taken from your wallet.';

  @override
  String get leaveTableTitle => 'Leave the table?';

  @override
  String leaveTableInRound(String amount) {
    return 'You are playing this round: leaving loses its stake ($amount).';
  }

  @override
  String get leaveQueueTitle => 'Leave the queue?';

  @override
  String get leaveQueueText =>
      'You are waiting your turn, so nothing is taken from your wallet. Unmatched side stakes come back to you.';

  @override
  String get commonWait => 'Wait';

  @override
  String get kartaYouHost => 'You host this room · you deal first';

  @override
  String get kartaYouChooseFirst => 'You choose first when the game starts';

  @override
  String kartaYourPlace(String place) {
    return 'You\'re $place in line';
  }

  @override
  String get kartaSittingOutTapIn =>
      'You\'re sitting out · tap I\'m in to play';

  @override
  String get kartaYouDealRound => 'You deal this round';

  @override
  String get kartaYouDealFirst => 'You deal first';

  @override
  String get kartaYouWonDealNext => 'You won: you deal next';

  @override
  String get kartaYouReceive => 'You receive this round';

  @override
  String get kartaYouChooseNext => 'You choose next round';

  @override
  String get kartaYouPlayNextWatching => 'You play next · watching';

  @override
  String kartaYourPlaceWatching(String place) {
    return 'You\'re $place in line · watching';
  }

  @override
  String get kartaSittingOutFree => 'You\'re sitting out · watching for free';

  @override
  String kartaTopUpKeepSeat(String stake, String time) {
    return 'Your balance is below the $stake stake. Top up within $time to keep your seat; you\'ll be back in line by yourself.';
  }

  @override
  String kartaLowBalanceNext(String stake, String balance) {
    return 'The next round needs $stake; you have $balance. Top up to keep playing.';
  }

  @override
  String get practice => 'Practice';

  @override
  String get waitingForPlayers => 'Waiting for players';

  @override
  String stakePerRoundAmount(String amount) {
    return 'Stake per round $amount';
  }

  @override
  String get kartaCallNewStake => 'Call a new stake';

  @override
  String get seatStarter => 'STARTER';

  @override
  String get seatReceiver => 'RECEIVER';

  @override
  String get seatChooser => 'CHOOSER';

  @override
  String get seatSittingOut => 'SITTING OUT';

  @override
  String get seatFree => 'Free';

  @override
  String get seatSeat => 'SEAT';

  @override
  String kartaImInAmount(String amount) {
    return 'I\'m in · $amount';
  }

  @override
  String get kartaSitOut => 'Sit out';

  @override
  String kartaWonRound(String name, int round, String amount) {
    return '$name won round $round · +$amount';
  }

  @override
  String get callNotAnswered => 'not answered';

  @override
  String get callIn => 'in';

  @override
  String get callOut => 'out';

  @override
  String get callDecidedAfterRound => 'Decided after this round';

  @override
  String callAnswersCloseIn(int seconds) {
    return 'Answers close in ${seconds}s';
  }

  @override
  String get callDeciding => 'Deciding…';

  @override
  String callTitleMine(String amount, String arrow) {
    return 'You call $amount $arrow';
  }

  @override
  String callTitleOther(String name, String amount, String arrow) {
    return '$name calls $amount $arrow';
  }

  @override
  String callAnsweredOf(int answered, int total, String when) {
    return '$answered of $total answered · $when';
  }

  @override
  String callAreYouIn(String when) {
    return 'Are you in from the next round? · $when';
  }

  @override
  String callYoureIn(String amount, String when) {
    return 'You\'re in at $amount · $when';
  }

  @override
  String callYoureOut(String when) {
    return 'You\'re out: you sit out if it passes · $when';
  }

  @override
  String get callChangeToOut => 'Change to Out';

  @override
  String get callOutButton => 'Out';

  @override
  String callResultPassed(String amount) {
    return 'Stake is now $amount';
  }

  @override
  String callResultSitOut(String names) {
    return '$names sit out';
  }

  @override
  String callResultFailed(String amount, String stake) {
    return 'The call for $amount didn\'t pass · the stake stays $stake';
  }

  @override
  String get youLower => 'you';

  @override
  String gapWaitingAnswers(int seconds) {
    return 'Waiting for answers · ${seconds}s';
  }

  @override
  String gapRoundIn(int round, int seconds) {
    return 'Round $round in ${seconds}s';
  }

  @override
  String gapRoundStarting(int round) {
    return 'Round $round is starting…';
  }

  @override
  String openWaitingPlayers(int seated, int seats) {
    return 'Waiting for players · $seated/$seats';
  }

  @override
  String get openHostAlone =>
      'Others join from the Karta lobby. Start once someone has joined.';

  @override
  String openHostStartOrWait(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more join',
      one: 'one more joins',
    );
    return 'Start now, or wait: it starts by itself when $_temp0.';
  }

  @override
  String openWaitingHost(String host) {
    return 'Waiting for $host to start. It starts by itself when the room is full.';
  }

  @override
  String openEachRound(String stake, String prize) {
    return 'Each round: $stake each · the winner gets $prize';
  }

  @override
  String get startButton => 'Start';

  @override
  String get leaveTheRoom => 'Leave the room';

  @override
  String stakesOnVs(String a, String b) {
    return 'Stakes on $a vs $b';
  }

  @override
  String stakesRound(int round) {
    return 'Stakes · round $round';
  }

  @override
  String get offerAStake => 'Offer a stake';

  @override
  String sideStakesWon(String amount) {
    return 'Your side stakes: +$amount';
  }

  @override
  String sideStakesLost(String amount) {
    return 'Your side stakes: −$amount';
  }

  @override
  String get sideStakesHint =>
      'Back a player of the next round; someone on the other side matches it.';

  @override
  String get sideStakesNone => 'No side stakes this round.';

  @override
  String sideBackMine(String backer, String backed, String amount) {
    return '$backer back $backed · $amount';
  }

  @override
  String sideBackOther(String backer, String backed, String amount) {
    return '$backer backs $backed · $amount';
  }

  @override
  String sideMatchedBy(String taker, String opposed) {
    return 'matched by $taker on $opposed';
  }

  @override
  String sideYouWon(String amount) {
    return 'you won +$amount';
  }

  @override
  String sideYouLost(String amount) {
    return 'you lost $amount';
  }

  @override
  String sideWon(String name) {
    return '$name won';
  }

  @override
  String get sideReturned => 'returned';

  @override
  String get sideOpen => 'open';

  @override
  String get withdrawButton => 'Withdraw';

  @override
  String sideMatchOn(String name) {
    return 'Match on $name';
  }

  @override
  String callSheetText(String amount) {
    return 'Now $amount a round. Everyone says In or Out; with two or more In it starts next round, and those Out sit out for free.';
  }

  @override
  String get otherAmountEtb => 'Other amount (ETB)';

  @override
  String get callButton => 'Call';

  @override
  String get offerSheetText =>
      'Back a player of the next round. Someone backing the other player matches it; whoever backed the winner takes both. Unmatched offers come back.';

  @override
  String offerDeals(String name) {
    return '$name (deals)';
  }

  @override
  String offerChooses(String name) {
    return '$name (chooses)';
  }

  @override
  String get chooseAnAmount => 'Choose an amount';

  @override
  String offerAmountOn(String amount, String name) {
    return 'Offer $amount on $name';
  }

  @override
  String autoPlayedMe(int strikes, int max) {
    return 'Time ran out, so we played for you ($strikes/$max).';
  }

  @override
  String autoPlayedOther(String name) {
    return '$name is away, auto-played.';
  }

  @override
  String get nextRoundStarting => 'Next round starting…';

  @override
  String get viewResult => 'View result';

  @override
  String kartaChoosingRank(String name) {
    return '$name is choosing a rank…';
  }

  @override
  String kartaDealsForYou(String name) {
    return '$name deals · next card for you';
  }

  @override
  String kartaDealsFor(String name, String receiver) {
    return '$name deals · next card for $receiver';
  }

  @override
  String get youWonBig => 'YOU WON!';

  @override
  String nameWonBig(String name) {
    return '$name WON';
  }

  @override
  String get byResignation => 'By resignation';

  @override
  String get fairDeck => 'Fair deck';

  @override
  String fairDeckSealed(String hash) {
    return 'Sealed before the call: $hash…';
  }

  @override
  String get syncGame => 'Sync game';

  @override
  String get resign => 'Resign';

  @override
  String get kartaRulesTitle => 'Karta Lat Lat';

  @override
  String get kartaRuleChoose => 'Choose a rank';

  @override
  String get kartaRuleChooseText =>
      'The chooser names a rank (A to K). Suits do not matter.';

  @override
  String get kartaRuleLat => 'Lat lat!';

  @override
  String get kartaRuleLatText =>
      'The starter turns every card: one for the chooser, one for themselves, and so on.';

  @override
  String get kartaRuleCatch => 'Catch it';

  @override
  String get kartaRuleCatchText =>
      'Whoever gets the first card of that rank wins the round and starts the next one.';

  @override
  String get kartaRuleFirstTo3 => 'First to 3';

  @override
  String get kartaRuleFirstTo3Text =>
      'The first player to win 3 rounds wins the match. You can resign at any time.';

  @override
  String get kartaRuleTable => 'Table';

  @override
  String get kartaRuleTableText =>
      'Up to 4 sit at a table. Each round is one of these, paid at once: the winner keeps dealing, the loser waits at the back, the next in line plays.';

  @override
  String get kartaRuleFairText =>
      'Each deck is sealed (a secure fingerprint) before the call and revealed after the round. The app checks it.';

  @override
  String awayStrikes(int strikes) {
    return 'Away $strikes×';
  }

  @override
  String get shuffling => 'Shuffling…';

  @override
  String get tapToLat => 'Tap to LAT';

  @override
  String shuffleTooltip(int count) {
    return 'Shuffle the deck · $count left';
  }

  @override
  String shuffleChip(int count) {
    return 'Shuffle · $count';
  }

  @override
  String cardsLeft(int count) {
    return '$count left';
  }

  @override
  String deckLabel(int count) {
    return 'Deck, $count cards.';
  }

  @override
  String get deckTapToThrow => 'Tap to throw the next card.';

  @override
  String roundUpper(int round) {
    return 'ROUND $round';
  }

  @override
  String get waitingForCall => 'Waiting for the call';

  @override
  String nameCalled(String name) {
    return '$name called';
  }

  @override
  String get pickACard => 'Pick a card';

  @override
  String callRank(String rank) {
    return 'Call $rank';
  }

  @override
  String get latForMe => 'LAT!  For me';

  @override
  String latFor(String name) {
    return 'LAT!  For $name';
  }

  @override
  String youTakeRound(int round) {
    return 'YOU TAKE ROUND $round!';
  }

  @override
  String nameTakesRound(String name, int round) {
    return '$name TAKES ROUND $round';
  }

  @override
  String cardOnFlip(String card, int flips) {
    return '$card on card $flips';
  }

  @override
  String get fairDeckVerified => '✓ Fair deck verified';

  @override
  String get deckCheckUnavailable => 'Deck check unavailable';

  @override
  String callResultSitsOut(String name) {
    return '$name sits out';
  }

  @override
  String get depositNothingToPasteSms =>
      'Nothing to paste. Copy the telebirr SMS first.';

  @override
  String get depositTitle => 'Deposit';

  @override
  String get depositHistory => 'Deposit history';

  @override
  String get depositReloadPending => 'Reload pending verification';

  @override
  String get depositProvidersUnavailable =>
      'Deposit providers are unavailable.';

  @override
  String get depositsUnavailable => 'Deposits are temporarily unavailable.';

  @override
  String get depositSendConfirm => 'Send and confirm';

  @override
  String get commonChange => 'Change';

  @override
  String get depositPasteSms => 'Paste SMS';

  @override
  String get depositRegular => 'Regular';

  @override
  String get depositSubmit => 'Submit deposit';

  @override
  String get depositSmsLabel => 'telebirr SMS';

  @override
  String get depositSmsHint => 'Paste the whole message';

  @override
  String get depositSmsRequired => 'Paste the telebirr SMS.';

  @override
  String get commonPaste => 'Paste';

  @override
  String get depositSmsBank =>
      'This is a bank message. Go back and choose that bank.';

  @override
  String get depositSmsNoTx =>
      'No transaction number found. Paste the whole SMS, or use Regular.';

  @override
  String get depositTransaction => 'Transaction';

  @override
  String get depositAmountSent => 'Amount you sent (ETB)';

  @override
  String get depositAmountInvalid =>
      'Enter a positive amount with up to two decimals.';

  @override
  String get depositReceiptRef => 'Receipt reference';

  @override
  String get depositRefHintCbe => 'Reference or CBE receipt link';

  @override
  String get depositRefHintSms => 'Transaction ID from the SMS';

  @override
  String get depositNote => 'Note (optional)';

  @override
  String get depositCheckingReceipt => 'Checking receipt…';

  @override
  String get depositPreviewReceipt => 'Preview receipt';

  @override
  String get depositNothingToPasteRef =>
      'Nothing to paste. Copy the reference from the SMS first.';

  @override
  String get depositCancelVerifyQ => 'Cancel verification?';

  @override
  String get depositCancelVerifyText =>
      'You can submit the receipt again after cancellation.';

  @override
  String get depositKeepChecking => 'Keep checking';

  @override
  String get depositCancelVerify => 'Cancel verification';

  @override
  String stepOfLabel(int step, String title) {
    return 'Step $step of 2, $title';
  }

  @override
  String stepOfUpper(int step) {
    return 'STEP $step OF 2';
  }

  @override
  String get depositChooseHow => 'Choose how you pay';

  @override
  String get depositMobileMoney => 'Mobile money';

  @override
  String get depositBankTransfer => 'Bank transfer';

  @override
  String get commonUnavailable => 'Unavailable';

  @override
  String get depositTeamReview => 'Team review';

  @override
  String get depositInstantCheck => 'Instant check';

  @override
  String get depositNoInstructions =>
      'Settlement instructions are unavailable for this provider.';

  @override
  String get depositPhoneNumber => 'phone number';

  @override
  String get depositAccountNumber => 'account number';

  @override
  String copiedWhat(String what) {
    return '$what copied';
  }

  @override
  String copyWhat(String what) {
    return 'Copy $what';
  }

  @override
  String channelVerification(String channel) {
    return '$channel verification';
  }

  @override
  String get checkAgain => 'Check again';

  @override
  String get depositCredited => 'Your wallet has been credited.';

  @override
  String get depositSeeHistory => 'See deposit history for details.';

  @override
  String get channelTelebirr => 'Telebirr';

  @override
  String get channelAwash => 'Awash';

  @override
  String get channelBoa => 'Bank of Abyssinia';

  @override
  String get channelCbe => 'Commercial Bank of Ethiopia';

  @override
  String get issueInvalidReceipt => 'This receipt could not be confirmed.';

  @override
  String get issueAmountMismatch =>
      'The receipt amount differs from the entered amount.';

  @override
  String get issueSettlementMismatch =>
      'The receipt recipient differs from the settlement account.';

  @override
  String get issueVerificationPending =>
      'The provider is still verifying this receipt.';

  @override
  String get issueVerificationUnavailable =>
      'Receipt verification is temporarily unavailable.';

  @override
  String get issueVerificationCancelled => 'Verification was cancelled.';

  @override
  String get issueVerificationExpired =>
      'Verification expired. You can submit the receipt again.';

  @override
  String get issueWaiting => 'The receipt is waiting for verification.';

  @override
  String get statusVerifying => 'Verifying';

  @override
  String get statusPendingReview => 'Pending review';

  @override
  String get statusLegacyApproval => 'Legacy approval';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusExpired => 'Expired';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusPaid => 'Paid';

  @override
  String get statusUnavailable => 'Status unavailable';

  @override
  String get withdrawalHistory => 'Withdrawal history';

  @override
  String get paymentHistoryFailed => 'Could not load payment history.';

  @override
  String get noWithdrawalsYet => 'No withdrawals yet.';

  @override
  String get noDepositsYet => 'No deposits yet.';

  @override
  String get paymentGeneric => 'Payment';

  @override
  String get withdrawalRequested =>
      'Withdrawal requested. The amount is reserved for review.';

  @override
  String get withdrawTitle => 'Withdraw';

  @override
  String availableAmount(String amount) {
    return 'Available $amount';
  }

  @override
  String get withdrawProvider => 'Provider';

  @override
  String get withdrawAmountEtb => 'Amount (ETB)';

  @override
  String get withdrawInsufficient => 'Insufficient available balance.';

  @override
  String get withdrawTelebirrPhone => 'Telebirr phone number';

  @override
  String get withdrawCbeAccount => 'CBE account number';

  @override
  String get withdrawCbeInvalid => 'Enter a valid CBE account number.';

  @override
  String get withdrawConfirmPassword => 'Confirm account password';

  @override
  String get withdrawRequest => 'Request withdrawal';

  @override
  String get receiptMatches => 'Receipt amount and recipient match.';

  @override
  String get referenceInUse => 'This transaction reference is already in use.';

  @override
  String get txDeposit => 'Deposit';

  @override
  String get txWithdrawal => 'Withdrawal';

  @override
  String get txWithdrawalRequested => 'Withdrawal requested';

  @override
  String get txWithdrawalReturned => 'Withdrawal returned';

  @override
  String get txWithdrawalPaid => 'Withdrawal paid out';

  @override
  String get txMatchStake => 'Match stake';

  @override
  String get txStakeReturned => 'Stake returned';

  @override
  String get txStakePlayed => 'Stake played';

  @override
  String get txMatchWin => 'Match win';

  @override
  String get txPlatformFee => 'Platform fee';

  @override
  String get txRefund => 'Refund';

  @override
  String get txAdjustment => 'Adjustment';

  @override
  String get txSideStake => 'Side stake';

  @override
  String get txSideStakeReturned => 'Side stake returned';

  @override
  String get txSideStakePlayed => 'Side stake played';

  @override
  String get txSideStakeWin => 'Side stake win';

  @override
  String get txTransaction => 'Transaction';

  @override
  String get walletUnavailable => 'Wallet unavailable.';

  @override
  String get availableBalance => 'Available balance';

  @override
  String get walletDeposits => 'Deposits';

  @override
  String get walletWithdrawals => 'Withdrawals';

  @override
  String get recentActivity => 'Recent activity';

  @override
  String get noActivityYet => 'No activity yet';

  @override
  String get noActivityText =>
      'Deposits, stakes, prizes and withdrawals show up here.';

  @override
  String get openWallet => 'Open wallet';

  @override
  String balanceOpenWallet(String amount) {
    return 'Balance $amount. Open wallet';
  }

  @override
  String get matchResultTitle => 'Match result';

  @override
  String get loadingSettlement => 'Loading settlement details…';

  @override
  String get settlementLoadFailed =>
      'The result is confirmed, but settlement details could not be loaded yet.';

  @override
  String get resultDraw => 'Draw';

  @override
  String get resultVictory => 'Victory';

  @override
  String resultPlaceOf(String place, int players) {
    return '$place of $players';
  }

  @override
  String get resultComplete => 'Match complete';

  @override
  String get resultDrawText =>
      'No winner this time. Stakes are returned to both players.';

  @override
  String get resultDrawFeeText =>
      'No winner this time. Each player gets the stake back, less their share of the platform fee.';

  @override
  String get resultYourFee => 'Your share of the fee';

  @override
  String get resultYouGetBack => 'You get back';

  @override
  String get resultConfirmedYours => 'Your result is confirmed by the server.';

  @override
  String get resultConfirmed => 'The server has confirmed the final result.';

  @override
  String get practiceGame => 'Practice game';

  @override
  String get practiceGameText =>
      'Free game against the computer. No stake, no stats.';

  @override
  String get resultPot => 'Pot';

  @override
  String get resultStakes => 'Stakes';

  @override
  String get resultReturned => 'Returned';

  @override
  String get resultPlatformFee => 'Platform fee';

  @override
  String get resultWinnerPayout => 'Winner payout';

  @override
  String get resultSettling =>
      'Result confirmed. Prize settlement is processing…';

  @override
  String get settlementComplete => 'Settlement complete';

  @override
  String get settlementCompleteText =>
      'Wallet and ledger were updated by the backend.';

  @override
  String get findAnotherPlayer => 'Find another player';

  @override
  String get backToHome => 'Back to home';

  @override
  String get viewMatchDetails => 'View match details';

  @override
  String rematchAll(int players) {
    return 'Rematch · all $players players';
  }

  @override
  String get rematch => 'Rematch';

  @override
  String get rematchLudoText =>
      'Same stake and goal. Everyone moves one colour clockwise.';

  @override
  String get rematchSamePlayers => 'Same stake, same players.';

  @override
  String get rematchSameOpponent => 'Same stake, same opponent.';

  @override
  String get rematchYouAsked => 'You asked for a rematch';

  @override
  String rematchWants(String name) {
    return '$name wants a rematch';
  }

  @override
  String get rematchNextGame => 'Next game you play';

  @override
  String get commonDecline => 'Decline';

  @override
  String get acceptPlayAgain => 'Accept · play again';

  @override
  String rematchWaitingMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Waiting for $count more players…',
      one: 'Waiting for 1 more player…',
    );
    return '$_temp0';
  }

  @override
  String get cancelRematch => 'Cancel rematch';

  @override
  String get backOut => 'Back out';

  @override
  String rematchSeatLabel(String name, String state) {
    return '$name, $state';
  }

  @override
  String get rematchIn => 'In';

  @override
  String get rematchWaiting => 'Waiting';

  @override
  String get playAgain => 'Play again';

  @override
  String playAgainLevel(String level) {
    return 'Play again ($level)';
  }

  @override
  String get changeLevel => 'Change level';

  @override
  String get reactGoodLuck => 'Good luck!';

  @override
  String get reactNiceMove => 'Nice move!';

  @override
  String get reactHurryUp => 'Hurry up 😅';

  @override
  String get reactOops => 'Oops!';

  @override
  String get reactThanks => 'Thanks!';

  @override
  String get voiceMicDenied =>
      'Allow the microphone to talk (phone Settings → Apps → Friends Chewata).';

  @override
  String get levelEasy => 'Easy';

  @override
  String get levelNormal => 'Normal';

  @override
  String get levelHard => 'Hard';

  @override
  String get levelEasyText => 'Relaxed bot that moves at random.';

  @override
  String get levelNormalText => 'Goes for captures whenever it can.';

  @override
  String get levelHardText => 'Plays safe, hunts and escapes like a pro.';

  @override
  String get levelDamaNormalText =>
      'Looks a move ahead and punishes loose pieces.';

  @override
  String get levelDamaHardText => 'Reads several moves deep. Bring your best.';

  @override
  String get levelKartaText => 'Calls a rank and deals at a steady pace.';

  @override
  String get practiceLeaveTable => 'Leave your Karta table first.';

  @override
  String get practiceUnavailable => 'Practice is not available right now.';

  @override
  String get practiceGroupUnavailable =>
      '3–4 player practice is not available yet. Try 1v1.';

  @override
  String get practiceStartFailed => 'Could not start practice.';

  @override
  String get practiceSheetTitle => 'Practice vs computer';

  @override
  String get practiceSheetSubtitle =>
      'Free. Does not count for stats or the leaderboard.';

  @override
  String get practiceKartaRoom =>
      'A practice room: you deal first, bots wait in line. The round winner keeps dealing, the next in line chooses.';

  @override
  String get rematchOff => 'The rematch is off.';

  @override
  String rematchOffBy(String name) {
    return '$name said no. The rematch is off.';
  }

  @override
  String get rematchCancelled => 'Rematch cancelled.';

  @override
  String rematchCancelledBy(String name) {
    return '$name cancelled the rematch.';
  }

  @override
  String get rematchExpired => 'Rematch offer expired.';

  @override
  String get connectionProblem => 'Connection problem. Try again.';

  @override
  String get rematchPending => 'A rematch is already pending.';

  @override
  String get rematchWindowClosed => 'The rematch window has closed.';

  @override
  String get rematchLowBalance =>
      'A player does not have enough balance for the stake.';

  @override
  String get rematchPlayerBusy => 'A player is already in another match.';

  @override
  String get rematchGone => 'That rematch is no longer available.';

  @override
  String get rematchFailed => 'Rematch request failed.';

  @override
  String get matchChat => 'Match chat';

  @override
  String get sayGoodLuck => 'Say good luck 👋';

  @override
  String get exitMatch => 'Exit match';

  @override
  String get exit => 'Exit';

  @override
  String get muteSounds => 'Mute sounds';

  @override
  String get unmuteSounds => 'Unmute sounds';

  @override
  String get reactions => 'Reactions';

  @override
  String get recoveringMatch => 'Recovering match…';

  @override
  String get connectionLostBoard => 'Connection lost — board preserved';

  @override
  String get signalOffline => 'Offline';

  @override
  String get signalStrong => 'Connection strong';

  @override
  String get signalGood => 'Connection good';

  @override
  String get signalSlow => 'Connection slow';

  @override
  String get signalPoor => 'Connection poor';

  @override
  String get voiceLost => 'Voice lost — tap to reconnect';

  @override
  String get micTurnOff => 'Turn your mic off';

  @override
  String get micTurnOn => 'Talk: turn your mic on';

  @override
  String get hearEveryone => 'Hear everyone again';

  @override
  String get muteEveryone => 'Mute everyone';

  @override
  String get voiceChat => 'Voice chat';

  @override
  String get micIsOn => 'Your mic is on. Tap to turn it off';

  @override
  String get micIsOff => 'Your mic is off. Tap to talk';

  @override
  String get voiceMutedPlayer => 'Muted. Tap to hear this player';

  @override
  String get voiceTalking => 'Talking. Tap to mute';

  @override
  String get voiceTapMute => 'Tap to mute this player';

  @override
  String get leaveMatchTitle => 'Leave the match?';

  @override
  String get leavePracticeMatchText =>
      'This practice game ends here. It is free, so nothing is taken from your wallet.';

  @override
  String get leaveMatchText =>
      'Leaving now forfeits this match and your stake.';

  @override
  String get colorRed => 'Red';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorYellow => 'Yellow';

  @override
  String get colorBlue => 'Blue';

  @override
  String get ludoMissedCapture => 'Missed a capture';

  @override
  String get ludoLeft => 'Left';

  @override
  String get ludoWinner => 'Winner';

  @override
  String get ludoFinished => 'Finished';

  @override
  String get ludoRolled => 'Rolled';

  @override
  String get ludoTapToRoll => 'Tap to roll';

  @override
  String get ludoRolling => 'Rolling…';

  @override
  String get ludoMoveToken => 'Move a token';

  @override
  String get ludoMoving => 'Moving…';

  @override
  String get ludoYourTurn => 'Your turn';

  @override
  String get bannerCatchingUp => 'CATCHING UP…';

  @override
  String get bannerYouWon => 'YOU WON!';

  @override
  String bannerNameWon(String name) {
    return '$name WON';
  }

  @override
  String get bannerTieRollAgain => 'TIE! ROLL AGAIN';

  @override
  String get bannerRollToStart => 'ROLL TO START';

  @override
  String get bannerWhoStarts => 'WHO STARTS?';

  @override
  String get bannerThreeSixesYou => 'THREE SIXES — YOU LOSE THE TURN';

  @override
  String bannerThreeSixes(String name) {
    return 'THREE SIXES — $name LOSES THE TURN';
  }

  @override
  String get bannerSkippedYou => 'YOU SKIPPED A CAPTURE — OUT';

  @override
  String bannerSkipped(String name) {
    return '$name SKIPPED A CAPTURE — OUT';
  }

  @override
  String get bannerYouAreOut => 'YOU ARE OUT';

  @override
  String bannerNameOut(String name) {
    return '$name IS OUT';
  }

  @override
  String get bannerNoMoveYou => 'NO MOVE FOR YOU';

  @override
  String bannerNoMove(String name) {
    return 'NO MOVE FOR $name';
  }

  @override
  String get bannerExtraRoll => 'EXTRA ROLL!';

  @override
  String bannerRollsAgain(String name) {
    return '$name ROLLS AGAIN';
  }

  @override
  String get bannerYourTurn => 'YOUR TURN';

  @override
  String bannerNameTurn(String name) {
    return '$name\'S TURN';
  }

  @override
  String get hintCatchingUp => 'Catching up…';

  @override
  String get hintYouMissed =>
      'You could send a token home but moved another: the match is lost.';

  @override
  String get aPlayer => 'A player';

  @override
  String hintTheyMissed(String name) {
    return '$name could send a token home but moved another: they lose.';
  }

  @override
  String get hintTapToken => 'Tap a glowing token to move';

  @override
  String get hintTapDice => 'Tap your dice to roll';

  @override
  String get hintWaitTurn => 'Wait for your turn';

  @override
  String get hintRollFirst => 'Roll your dice first';

  @override
  String get hintTapGlowing => 'Tap a glowing token';

  @override
  String get ludoProtocolChanged =>
      'Realtime protocol changed. Recovering the latest match snapshot…';

  @override
  String get ludoMatchCancelled =>
      'Match cancelled. Reserved entry funds are handled by the server.';

  @override
  String get ludoBadSnapshot =>
      'The server returned an invalid match snapshot.';

  @override
  String get ludoWaitingJoin =>
      'Waiting for the other players to join the match.';

  @override
  String get ludoBehindServer =>
      'Your game state was behind the server. Recovering the match…';

  @override
  String get ludoActionUnavailable => 'That action is not available right now.';

  @override
  String get ludoIllegalMove => 'That token cannot move with this roll.';

  @override
  String get ludoMatchNotActive => 'This match is no longer active.';

  @override
  String get ludoMatchOver => 'This match is over.';

  @override
  String get ludoWaitFirstRoll =>
      'Wait until the first roll decides who starts.';

  @override
  String get ludoSlowSyncing => 'Slow connection. Syncing the board…';

  @override
  String autoPlayedMeLeft(int strikes, int max, int left) {
    return 'Time ran out, so we played for you ($strikes/$max). $left more and you forfeit.';
  }

  @override
  String autoPlayedOtherCount(String name, int strikes, int max) {
    return '$name is away, auto-played ($strikes/$max).';
  }

  @override
  String get allTokensHome => 'All 4 tokens home';

  @override
  String get resignMatchQ => 'Resign match?';

  @override
  String get resignMatchText =>
      'Resigning ends your participation; the other players carry on, and your stake is lost.';

  @override
  String get keepPlaying => 'Keep playing';

  @override
  String gameSession(String code) {
    return 'Game $code';
  }

  @override
  String get sessionCode => 'Session code';

  @override
  String get goalQuick => 'Quick';

  @override
  String get goalShort => 'Short';

  @override
  String get goalLong => 'Long';

  @override
  String get goalClassic => 'Classic';

  @override
  String get goalHowMany => 'How many tokens to win?';

  @override
  String get goalHowManyText =>
      'The first player to bring this many tokens home wins.';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get colorRandomColour => 'Random colour';

  @override
  String colorOwnerHasIt(String color, String owner) {
    return '$color, $owner has it';
  }

  @override
  String get colorDrawn3 =>
      'With 3 players every colour is drawn when the game starts.';

  @override
  String get colorRandomRoom =>
      'Random: you get a colour that is free when the game starts.';

  @override
  String get colorRandom1v1 =>
      'Random: colours are drawn when the game starts.';

  @override
  String get colorYouPlay => 'You play';

  @override
  String get colorOthersPick => '· the others pick from the colours left';

  @override
  String get colorYourRival => '· your rival';

  @override
  String colorPlays(String color) {
    return 'Plays $color';
  }

  @override
  String colorPlaysYouWould(String color, String you) {
    return 'Plays $color, you would play $you';
  }

  @override
  String get colorYouSuffix => '  · you ';

  @override
  String get diceRoll => 'Roll dice';

  @override
  String get diceRolling => 'Dice rolling';

  @override
  String diceResult(String value) {
    return 'Dice result $value';
  }

  @override
  String get diceWaiting => 'Dice waiting';

  @override
  String get diceDisabled => 'Dice disabled';

  @override
  String get diceTapToRoll => 'TAP TO ROLL';

  @override
  String tokensHomeOf(int home, int goal) {
    return '$home of $goal tokens home';
  }

  @override
  String tokenLabel(String color, int n) {
    return '$color token $n';
  }

  @override
  String get tokenFinished => 'finished';

  @override
  String get tokenPending => 'move pending';

  @override
  String get tokenLegal => 'legal move';

  @override
  String get tokenNotSelectable => 'not selectable';

  @override
  String firstToHomeUpper(int n) {
    return 'FIRST TO $n HOME';
  }

  @override
  String get rematchStateIn => 'in';

  @override
  String get rematchStateWaiting => 'waiting';

  @override
  String damaDrawEach(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Draw in $n moves each',
      one: 'Draw in 1 move each',
    );
    return '$_temp0';
  }

  @override
  String get damaHowToPlay => 'How to play Dama';

  @override
  String get damaRuleTypes => 'Two types';

  @override
  String get damaRuleTypesText =>
      'Choose one before you play. Only how men capture differs.';

  @override
  String get damaRuleDark => 'Dark squares only';

  @override
  String get damaRuleDarkText => '12 pieces each. Light moves first.';

  @override
  String get damaRuleMen => 'Men step forward';

  @override
  String get damaRuleMenText =>
      'One square diagonally forward onto an empty square.';

  @override
  String get damaRuleCapture => 'Capture is compulsory';

  @override
  String damaRuleCaptureAny(String type) {
    return 'Jump an enemy piece next to you (backward too in $type). Keep jumping while you can.';
  }

  @override
  String get damaRuleCaptureForward =>
      'Jump an enemy piece next to you, forward only. Keep jumping forward while you can.';

  @override
  String get damaRuleCaptureBoth =>
      'Jump an enemy piece next to you, forward or backward. Keep jumping while you can.';

  @override
  String get damaRuleMost => 'Take the most';

  @override
  String get damaRuleMostText =>
      'If several captures exist you must take the one with the most pieces.';

  @override
  String get damaRuleKings => 'Kings fly';

  @override
  String get damaRuleKingsText =>
      'A man that ends on the far row is crowned. Kings slide any distance and capture from afar, in every direction.';

  @override
  String get damaRuleWinning => 'Winning';

  @override
  String get damaRuleWinningText =>
      'Take all enemy pieces, or leave your opponent with no move.';

  @override
  String get damaRuleDraw => 'Draw';

  @override
  String get damaRuleDrawText =>
      '13 moves each with no capture and no man moving is a draw. 1 king against 1 king: a draw at once. From 10 moves each before it, or at once when 6 pieces or less are left and both sides have a king, a player can offer a draw with \"Draw?\": the game ends only if the other accepts. You get your stake back, less the platform fee on it.';

  @override
  String get bannerDraw => 'DRAW';

  @override
  String bannerCaptureCount(int n) {
    return 'CAPTURE $n!';
  }

  @override
  String get bannerCapture => 'CAPTURE!';

  @override
  String get bannerYourMove => 'YOUR MOVE';

  @override
  String bannerNameMove(String name) {
    return '$name\'S MOVE';
  }

  @override
  String get damaYouTookAll => 'You took every piece.';

  @override
  String get damaAllTaken => 'All your pieces were taken.';

  @override
  String damaNoMoveThem(String name) {
    return '$name has no move left.';
  }

  @override
  String get damaNoMoveYou => 'You have no move left.';

  @override
  String damaResignedThem(String name) {
    return '$name resigned.';
  }

  @override
  String get damaResignedYou => 'You resigned.';

  @override
  String get damaDrawOffer => 'Draw?';

  @override
  String get damaDrawOffered => 'Offered…';

  @override
  String get damaDrawAskTitle => 'Offer a draw?';

  @override
  String damaDrawAskText(String name) {
    return 'If $name accepts, the game ends now with no winner. If not, you play on.';
  }

  @override
  String damaDrawAskMoney(String back, String stake) {
    return 'Each player gets back $back of $stake.';
  }

  @override
  String get damaDrawSend => 'Offer draw';

  @override
  String damaDrawFrom(String name) {
    return '$name offers a draw';
  }

  @override
  String damaDrawBack(String back) {
    return 'You get back $back';
  }

  @override
  String get damaDrawYes => 'Accept';

  @override
  String get damaDrawNo => 'No';

  @override
  String damaDrawRefused(String name) {
    return '$name said no. Play on.';
  }

  @override
  String get damaDrawAgreed => 'Draw: both players agreed.';

  @override
  String get damaDrawNotNow => 'You can\'t offer a draw right now.';

  @override
  String get damaDrawGone => 'This offer has ended.';

  @override
  String get damaDrawRule => 'Draw: too many moves without a capture.';

  @override
  String get matchFinished => 'Match finished.';

  @override
  String get syncingBoard => 'Syncing the board…';

  @override
  String waitingForName(String name) {
    return 'Waiting for $name…';
  }

  @override
  String get sendingMove => 'Sending your move…';

  @override
  String get captureRuleLabel => 'Capturing';

  @override
  String get captureMust => 'Must capture';

  @override
  String get captureFree => 'Capture optional';

  @override
  String get captureFreeRule =>
      'Capturing is optional: play another move if you like, or stop after any capture.';

  @override
  String get bannerMayCapture => 'YOU CAN CAPTURE';

  @override
  String get damaCaptureOptional => 'Capture, or play another move.';

  @override
  String damaChainMore(int n) {
    return '$n taken. You can take more.';
  }

  @override
  String get damaChainTap => 'Tap the next square, or your piece to finish.';

  @override
  String get damaRuleFreeText =>
      'You may capture or play another move. After a capture you can stop or take more. If time runs out, the captures you made count.';

  @override
  String get damaCaptureMost => 'Capture is compulsory: take the most pieces.';

  @override
  String get damaCaptureCompulsory => 'Capture is compulsory.';

  @override
  String get damaTapPiece => 'Tap a piece, then where it goes.';

  @override
  String get damaReconnectTry => 'Reconnecting… try again in a moment.';

  @override
  String get damaWaitTurn => 'Wait for your turn.';

  @override
  String get damaMustCapture =>
      'You must capture: find the piece that can take.';

  @override
  String get damaPieceCantMove => 'That piece can’t move now.';

  @override
  String get damaIllegalMove => 'That move is not allowed. Syncing the board…';

  @override
  String get damaBoardChanged => 'The board changed. Syncing…';

  @override
  String get damaLight => 'Light';

  @override
  String get damaDark => 'Dark';

  @override
  String damaSeatLabel(String name, String color, int n) {
    return '$name, $color, $n taken';
  }

  @override
  String get toMove => 'to move';

  @override
  String reqDeclined(String name) {
    return '$name declined.';
  }

  @override
  String reqCancelledBy(String name) {
    return '$name cancelled the request.';
  }

  @override
  String get thePlayer => 'The player';

  @override
  String reqWantsRematch(String name) {
    return '$name wants a rematch';
  }

  @override
  String reqWantsToPlay(String name) {
    return '$name wants to play';
  }

  @override
  String get reqYoureIn => 'You\'re in';

  @override
  String reqWaitingFor(String name) {
    return 'Waiting for $name';
  }

  @override
  String get reqGroupIncoming =>
      'Everyone of the last game is asked. It starts when all say yes.';

  @override
  String get reqAcceptToStart => 'Accept to start the match now.';

  @override
  String get reqTheyHaveMoment => 'They have a moment to answer.';

  @override
  String get acceptAndPlay => 'Accept and play';

  @override
  String get cancelRequest => 'Cancel request';

  @override
  String get reqGame => 'Game';

  @override
  String get reqType => 'Type';

  @override
  String get reqYourStake => 'Your stake';

  @override
  String get retryConnection => 'Retry connection';

  @override
  String get resumeMatch => 'Resume match';

  @override
  String get dismissAnnouncement => 'Dismiss announcement';

  @override
  String get closeBanner => 'Close banner';

  @override
  String get fbFeedback => 'Feedback';

  @override
  String get fbComplaint => 'Complaint';

  @override
  String get fbAdvice => 'Advice';

  @override
  String get fbOther => 'Other';

  @override
  String get fbOpen => 'Open';

  @override
  String get fbReplied => 'Replied';

  @override
  String get fbClosed => 'Closed';

  @override
  String get fbUnknown => 'Unknown';

  @override
  String get announcements => 'Announcements';

  @override
  String get playerChat => 'Player chat';

  @override
  String get noAnnouncements => 'No announcements yet.';

  @override
  String get pinned => 'Pinned';

  @override
  String get dismissing => 'Dismissing…';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get noFeedback => 'No feedback yet.';

  @override
  String get messageFromAdmin => 'Message from admin';

  @override
  String get adminReply => 'Admin reply';

  @override
  String get newAdminReply => 'New admin reply';

  @override
  String get loadingDots => 'Loading…';

  @override
  String get loadMore => 'Load more';

  @override
  String get feedbackSent => 'Feedback sent.';

  @override
  String get category => 'Category';

  @override
  String get messageLabel => 'Message';

  @override
  String get enterMessage => 'Enter a message.';

  @override
  String get sending => 'Sending…';

  @override
  String get historyLoadFailed => 'Could not load your match history.';

  @override
  String get historyLoadMoreFailed => 'Could not load more matches.';

  @override
  String get noMatchesYet => 'No matches yet';

  @override
  String get noMatchesText =>
      'Your completed and active matches will appear here.';

  @override
  String get outcomeWon => 'Won';

  @override
  String get outcomeLost => 'Lost';

  @override
  String get outcomeDraw => 'Draw';

  @override
  String get outcomeRefunded => 'Cancelled, refunded';

  @override
  String gamePractice(String game) {
    return '$game practice';
  }

  @override
  String get free => 'Free';

  @override
  String versus(String names) {
    return 'vs $names';
  }

  @override
  String get statusWaiting => 'Waiting';

  @override
  String get statusReady => 'Ready';

  @override
  String get statusInProgress => 'In progress';

  @override
  String get statusFinished => 'Finished';

  @override
  String get matchDetails => 'Match details';

  @override
  String get matchLoadFailed => 'Could not load this match.';

  @override
  String get youWon => 'You won';

  @override
  String get created => 'Created';

  @override
  String get finished => 'Finished';

  @override
  String get settlement => 'Settlement';

  @override
  String get viewTimeline => 'Watch replay';

  @override
  String get matchTimeline => 'Replay';

  @override
  String get timelineLoadFailed => 'Could not load the replay.';

  @override
  String get timelineEmpty =>
      'Moves are kept for 30 days, and for 1 day in practice.';

  @override
  String get navHistory => 'History';

  @override
  String get navProfileShort => 'Profile';

  @override
  String get navFriends => 'Friends';

  @override
  String get playNow => 'Play now';

  @override
  String get gotCode => 'Got a code from a friend?';

  @override
  String get gotCodeText => 'Enter it to start your match.';

  @override
  String get messagesLoadFailed => 'Could not load messages.';

  @override
  String get messageNotSent => 'Message not sent.';

  @override
  String get messageNotSentConnection =>
      'Message not sent. Check your connection.';

  @override
  String get matchChatLoadFailed => 'Could not load match chat.';

  @override
  String get chatRequestFailed => 'Chat request failed.';

  @override
  String get chatsEmpty =>
      'No messages yet.\nTap the chat icon next to a player in the lobby.';

  @override
  String get youPrefix => 'You: ';

  @override
  String startConversation(String name) {
    return 'Start a conversation with $name';
  }

  @override
  String get chatEmptyHi => 'No messages yet. Say hi 👋';

  @override
  String get messageHint => 'Message…';

  @override
  String get send => 'Send';

  @override
  String get notification => 'Notification';

  @override
  String get notificationsLoadFailed => 'Could not load notifications.';

  @override
  String get notifications => 'Notifications';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get noNotifications => 'No notifications yet.';

  @override
  String get homeHello => 'Hello';

  @override
  String get lobbyReadyToPlay => 'Ready to play';

  @override
  String lobbyReadyNowCount(int count) {
    return '$count now';
  }

  @override
  String get lobbyStopLooking => 'Stop looking';

  @override
  String get lobbyStop => 'Stop';

  @override
  String get replayGone => 'This replay is no longer available';

  @override
  String get filterHuman => 'Human';

  @override
  String get filterAll => 'All';

  @override
  String get filterAllResults => 'All results';

  @override
  String get noMatchesFiltered => 'No matches for this filter';

  @override
  String get replayPlay => 'Play';

  @override
  String get replayPause => 'Pause';

  @override
  String get replayPrevious => 'Previous move';

  @override
  String get replayNext => 'Next move';

  @override
  String get replayStart => 'To the start';

  @override
  String get replayEnd => 'To the end';

  @override
  String get replaySpeed => 'Speed';

  @override
  String get welcomeLanguageTitle => 'Welcome! Choose your language';

  @override
  String get welcomeThemeTitle => 'Choose your look';

  @override
  String get welcomeThemeSubtitle => 'The whole app changes right away.';

  @override
  String get welcomeTableTitle => 'Choose your table';

  @override
  String get welcomeOptionsTitle => 'Ready to play';

  @override
  String get welcomeOptionsSubtitle =>
      'These settings suit most players. Change any you like.';

  @override
  String get welcomeRecommended => 'Recommended';

  @override
  String get welcomeLater =>
      'You can change all of this later in your profile.';

  @override
  String get welcomeNext => 'Next';

  @override
  String get welcomeSkip => 'Skip';

  @override
  String get welcomeStart => 'Start';

  @override
  String welcomeStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get captureClaim => 'Forget and lose it';

  @override
  String get captureClaimRule =>
      'Capturing is optional, but if you miss one your opponent can take the piece that forgot, before their next move.';

  @override
  String get damaClaimButton => 'Forgot!';

  @override
  String get damaClaimTake => 'Take';

  @override
  String get damaClaimHint => 'Move, or tap a piece that forgot to capture.';

  @override
  String get damaClaimReady =>
      'Did it forget to capture? Tap it again to take it.';

  @override
  String damaClaimRight(String name) {
    return 'Right! $name forgot to capture. Now your move.';
  }

  @override
  String damaClaimLost(String name) {
    return '$name took your piece: it forgot to capture.';
  }

  @override
  String get damaClaimWrong => 'That piece missed nothing. Now your move.';

  @override
  String get damaClaimUsed => 'You can ask once, before you move.';

  @override
  String get damaClaimHow1 =>
      'Your opponent could capture but moved another piece, or took fewer than possible.';

  @override
  String get damaClaimHow2 =>
      'Before you move, tap that piece, then tap “Take” on it.';

  @override
  String get damaClaimHow3 =>
      'Right: the piece is gone and you still move. Wrong: no second try this turn. If you move first, the chance is gone.';

  @override
  String get damaClaimNoHelp =>
      'The app never shows who can capture, so look carefully.';

  @override
  String get commonGotIt => 'Got it';

  @override
  String get roomResult => 'Room result';

  @override
  String get roomRoundsWon => 'Rounds won';

  @override
  String get roomRoundsLost => 'Rounds lost';

  @override
  String get roomFromRounds => 'From rounds';

  @override
  String get roomFromSideStakes => 'From side stakes';

  @override
  String get roomResultNote =>
      'Since sitting down in this room, fee included. Wallets are never shown to others.';

  @override
  String roomFinished(String amount) {
    return 'You finished $amount in this room.';
  }
}
