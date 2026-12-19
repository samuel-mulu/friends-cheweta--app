import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/game_hub/domain/game_mode.dart';
import 'package:friends_game_app/features/communications/communications_repository.dart';
import 'package:friends_game_app/features/game_hub/presentation/controllers/game_hub_controller.dart';
import 'package:friends_game_app/features/game_hub/presentation/screens/game_lobby_screen.dart';
import 'package:friends_game_app/features/home/presentation/screens/home_screen.dart';
import 'package:friends_game_app/features/home/presentation/widgets/home_game_cards.dart';
import 'package:friends_game_app/features/shell/presentation/main_shell.dart';
import 'package:friends_game_app/features/wallet/domain/wallet.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';

import 'support/fake_socket.dart';
import 'support/fake_communications.dart';
import 'package:friends_game_app/l10n/l10n.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';

const _mode = GameMode(
  id: 'ludo-10',
  gameId: 'ludo',
  code: 'LUDO_10',
  name: 'Ludo 10',
  playerCount: 2,
  stakeAmountMinor: 1000,
  platformFeeBps: 500,
  turnDurationSeconds: 30,
  rulesVersion: 'LUDO_CLASSIC_V3',
  enabled: true,
);
const _catalog = GameHubState(modesByGame: {
  'LUDO': [_mode]
});

const _mode4 = GameMode(
  id: 'ludo-4p',
  gameId: 'ludo',
  code: 'LUDO_4P_10',
  name: 'Ludo 4 players 10',
  playerCount: 4,
  stakeAmountMinor: 1000,
  platformFeeBps: 500,
  turnDurationSeconds: 30,
  rulesVersion: 'LUDO_CLASSIC_V3',
  enabled: true,
);

class _Hub extends GameHubController {
  _Hub(this.initial);
  final GameHubState initial;
  int reloads = 0;

  @override
  GameHubState build() => initial;

  @override
  Future<void> load() async {
    reloads++;
    state = _catalog;
  }
}

class _Wallet extends WalletController {
  @override
  WalletViewState build() => WalletViewState(
          wallet: Wallet(
        availableBalance: BigInt.from(24550),
        lockedBalance: BigInt.zero,
        currency: 'ETB',
      ));
}

const _lobbyReply = {
  'ok': true,
  'data': {
    'gameModeId': 'ludo-10',
    'myState': 'ONLINE',
    'players': [
      {
        'userId': 'opponent',
        'displayName': 'Dawit Gebremariam',
        'gameModeId': 'ludo-10',
        'state': 'READY'
      },
    ],
  },
};

Future<void> _showHub(
  WidgetTester tester, {
  required _Hub hub,
  required FakeSocket socket,
  bool lobby = false,
  double textScale = 1,
  bool settle = true,
  AppLanguage language = AppLanguage.en,
}) async {
  AppLanguage.current = language;
  addTearDown(() => AppLanguage.current = AppLanguage.en);
  final router = GoRouter(initialLocation: lobby ? '/ludo' : '/home', routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, __, shell) => MainShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen())
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/wallet', builder: (_, __) => const SizedBox())
        ]),
      ],
    ),
    GoRoute(
        path: '/ludo',
        builder: (_, __) => const GameLobbyScreen(gameCode: 'LUDO')),
    GoRoute(
        path: '/dama',
        builder: (_, __) => const GameLobbyScreen(gameCode: 'DAMA')),
  ]);
  addTearDown(router.dispose);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(SignedInAs.new),
      communicationsRepositoryProvider.overrideWithValue(EmptyCommunications()),
      gameHubControllerProvider.overrideWith(() => hub),
      gameSocketServiceProvider.overrideWithValue(socket),
      walletControllerProvider.overrideWith(_Wallet.new),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      locale: language.locale,
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: AppL10n.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  ));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await _frames(tester);
  }
}

/// A second of frames, for screens with a looping animation (ready).
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  for (final (state, message) in [
    (
      const GameHubState(error: 'Game data could not load.'),
      'Game data could not load.'
    ),
    (const GameHubState(), 'No stakes are available for Ludo right now.'),
  ]) {
    testWidgets('shows Retry after $message and opens the lobby once',
        (tester) async {
      final hub = _Hub(state);
      final socket = FakeSocket()
        ..reply = (event, _) =>
            event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
      await _showHub(tester, hub: hub, socket: socket, lobby: true);

      expect(find.text(message), findsOneWidget);
      // Practice stays reachable (header icon) even when the lobby can't load.
      expect(find.byTooltip('Practice with a bot (free)'), findsOneWidget);
      expect(socket.sent, isNot(contains('lobby:join_game')));

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(hub.reloads, 1);
      expect(socket.sent.where((event) => event == 'lobby:join_game'),
          hasLength(1));
      expect(find.text('Dawit Gebremariam'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });
  }

  testWidgets('the lobby lists ready players only, never players just browsing',
      (tester) async {
    final socket = FakeSocket()
      ..reply = (event, _) => event == 'lobby:join_game'
          ? {
              'ok': true,
              'data': {
                'gameModeId': 'ludo-10',
                'myState': 'ONLINE',
                'players': [
                  {'userId': 'opponent', 'displayName': 'Dawit Gebremariam', 'gameModeId': 'ludo-10', 'state': 'READY'},
                  {'userId': 'browser', 'displayName': 'Selam Browsing', 'gameModeId': 'ludo-10', 'state': 'ONLINE'},
                  {'userId': 'busy', 'displayName': 'Hana Busy', 'gameModeId': 'ludo-10', 'state': 'CHALLENGED'},
                ],
              },
            }
          : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);

    expect(find.text('Dawit Gebremariam'), findsOneWidget);
    expect(find.text('Selam Browsing'), findsNothing);
    expect(find.text('Hana Busy'), findsNothing);
    expect(find.text('Browsing'), findsNothing);
  });

  testWidgets('an initial lobby connection failure stays visible until retry',
      (tester) async {
    final hub = _Hub(_catalog);
    var attempts = 0;
    final socket = FakeSocket()
      ..reply = (event, _) {
        if (event != 'lobby:join_game') return {'ok': true};
        if (++attempts == 1) {
          return {
            'ok': false,
            'message': 'The lobby is temporarily unavailable.'
          };
        }
        return _lobbyReply;
      };
    await _showHub(tester, hub: hub, socket: socket, lobby: true);
    expect(find.text('The lobby is temporarily unavailable.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Dawit Gebremariam'), findsOneWidget);
  });

  testWidgets(
      'narrow hub and lobby fit larger text and keep custom stake in the stake grid',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final socket = FakeSocket()
      ..reply =
          (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, textScale: 1.3);

    expect(tester.takeException(), isNull);
    // Home: Ludo as the big card, the other two games side by side.
    final cards = find.byType(HomeGameCard);
    expect(cards, findsNWidgets(3));
    expect(tester.getSize(cards.first).width, greaterThan(tester.getSize(cards.at(1)).width));
    expect(tester.getSize(cards.at(1)).width, tester.getSize(cards.at(2)).width);

    await tester.tap(find.text('Ludo'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Lobby chat'), findsOneWidget);
    // The panel opens folded; Change shows the stake grid, where "Other
    // amount" opens the custom stake.
    expect(find.text('Other amount'), findsNothing);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Play for any amount'), findsNothing);
    await tester.tap(find.text('Other amount'));
    await tester.pumpAndSettle();
    expect(find.text('Play for any amount'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('after "I\'m ready" I am listed with my stake; the panel says so, with a small Stop', (tester) async {
    final readies = <Map<String, dynamic>>[];
    final socket = FakeSocket()
      ..reply = (event, payload) {
        if (event == 'lobby:ready') readies.add(payload);
        return event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
      };
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);

    // Ludo: the goal is chosen in the panel (crowns); auto-match is in the sidebar.
    expect(find.text('Auto-match'), findsNothing);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('First to 2 home'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm ready", findRichText: true));
    await tester.pump();
    expect(readies.single, allOf(containsPair('tokensToWin', 2), containsPair('autoMatch', true)));

    // The server confirms: I'm ready → my row in the list, the panel one line.
    socket.push('lobby:player_ready', {
      'gameModeId': 'ludo-10',
      'player': {'userId': 'me', 'displayName': 'Me', 'state': 'READY', 'gameModeId': 'ludo-10', 'tokensToWin': 2, 'autoMatch': true},
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Looking for a player…'), findsOneWidget);
    expect(find.text('Me (you)'), findsOneWidget);
    expect(find.text('Other amount'), findsNothing);
    expect(tester.takeException(), isNull);

    socket.sent.clear();
    expect(find.byTooltip('Stop looking'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(socket.sent, ['lobby:unready']);
    await tester.pumpWidget(const SizedBox()); // stop the waiting loader
  });

  testWidgets('the panel opens folded; Change shows every choice, the arrow folds it; "I\'m ready" stays in reach', (tester) async {
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    expect(find.text('Other amount'), findsNothing);
    expect(find.textContaining("I'm ready", findRichText: true), findsOneWidget);

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.text('Other amount'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.bySemanticsLabel('Hide the panel'));
    await tester.pumpAndSettle();
    expect(find.text('Other amount'), findsNothing);
    expect(find.text('Change'), findsOneWidget);
    expect(find.textContaining("I'm ready", findRichText: true), findsOneWidget);
  });

  testWidgets('chat is a header icon with the unread count; it opens over the list', (tester) async {
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    expect(find.text('Chat'), findsNothing);

    socket.push('lobby:chat:message', {
      'id': 'm1',
      'text': 'Selam',
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'sender': {'userId': 'opponent', 'displayName': 'Dawit Gebremariam'},
    });
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Lobby chat, 1 unread'), findsOneWidget);

    await tester.tap(find.byTooltip('Lobby chat, 1 unread'));
    await tester.pumpAndSettle();
    expect(find.text('Lobby chat'), findsOneWidget);
    expect(find.text('Selam'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Lobby chat'), findsOneWidget);
  });

  testWidgets('rooms: Join confirms the terms, then my room shows Leave; the panel stays 1v1', (tester) async {
    const reply = {
      'ok': true,
      'data': {
        'gameModeId': 'ludo-4p',
        'myState': 'ONLINE',
        'players': [
          {'userId': 'opponent', 'displayName': 'Dawit Gebremariam', 'gameModeId': 'ludo-4p', 'state': 'READY', 'tokensToWin': 4},
        ],
      },
    };
    final readies = <Map<String, dynamic>>[];
    final socket = FakeSocket()
      ..reply = (event, payload) {
        if (event == 'lobby:ready') readies.add(payload);
        return event == 'lobby:join_game' ? reply : {'ok': true};
      };
    await _showHub(
      tester,
      hub: _Hub(const GameHubState(modesByGame: {
        'LUDO': [_mode, _mode4]
      })),
      socket: socket,
      lobby: true,
    );

    // One list: the room under the small "3–4 players" button; no stake filter.
    expect(find.text('3–4 players'), findsOneWidget);
    expect(find.text('All stakes'), findsNothing);
    expect(find.text('Dawit'), findsOneWidget);
    expect(find.text('3 more players to start'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
    // The bottom panel is 1v1 only: no size chips, plain "I'm ready".
    expect(find.bySemanticsLabel('Players'), findsNothing);
    expect(find.textContaining("I'm ready · 10", findRichText: true), findsOneWidget);

    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    expect(find.text("Join Dawit's room?"), findsOneWidget);
    expect(readies, isEmpty);
    await tester.tap(find.textContaining('Join ·'));
    await tester.pumpAndSettle();
    expect(readies.single, allOf(containsPair('tokensToWin', 4), containsPair('autoMatch', true)));

    socket.push('lobby:player_ready', {
      'gameModeId': 'ludo-4p',
      'player': {'userId': 'me', 'displayName': 'Me', 'state': 'READY', 'gameModeId': 'ludo-4p', 'tokensToWin': 4},
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Waiting for players 2/4'), findsOneWidget);
    expect(find.text('Dawit, Me (you)'), findsOneWidget);
    expect(find.text('2 more players to start'), findsOneWidget);
    expect(tester.takeException(), isNull);

    socket.sent.clear();
    await tester.tap(find.text('Leave'));
    await tester.pump();
    expect(socket.sent, ['lobby:unready']);
    await tester.pumpWidget(const SizedBox()); // stop the waiting loader
  });

  testWidgets('Create: 3 or 4 players at the 1v1 amounts, no admin room stakes; an open room is joined, not split', (tester) async {
    Map<String, dynamic> roomStake(String id, int players) => {
          'id': id,
          'gameId': 'ludo',
          'code': 'LUDO_${players}P_CUSTOM_1000',
          'name': 'Ludo $players players - 10 ETB',
          'playerCount': players,
          'stakeAmountMinor': '1000',
          'platformFeeBps': 500,
          'turnDurationSeconds': 30,
          'rulesVersion': 'LUDO_CLASSIC_V3',
          'custom': true,
        };
    final joins = <Map<String, dynamic>>[];
    final readies = <Map<String, dynamic>>[];
    final socket = FakeSocket()
      ..reply = (event, payload) {
        if (event == 'lobby:ready') readies.add(payload);
        if (event != 'lobby:join_game') return {'ok': true};
        joins.add(payload);
        final made = payload['customStakeMinor'] != null;
        return {
          'ok': true,
          'data': {
            'gameModeId': made ? 'ludo-3p-new' : payload['gameModeId'] ?? 'ludo-10',
            'myState': 'ONLINE',
            'stakes': [_mode.toJson(), roomStake('ludo-4p-c', 4), if (made) roomStake('ludo-3p-new', 3)],
            'players': [
              {'userId': 'opponent', 'displayName': 'Dawit Gebremariam', 'gameModeId': 'ludo-4p-c', 'state': 'READY', 'tokensToWin': 2},
            ],
          },
        };
      };
    // The admin made only 1v1 stakes.
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    expect(find.text('3–4 players'), findsOneWidget);
    expect(find.text('Dawit'), findsOneWidget);

    // The small "3–4 players" button opens "Create a room".
    await tester.tap(find.text('3–4 players'));
    await tester.pumpAndSettle();
    expect(find.text('Create a room'), findsOneWidget);
    // 4 players, all 4 home, 10 ETB: nobody waits at those terms.
    expect(find.textContaining('Create room', findRichText: true), findsOneWidget);
    // Dawit waits at 4 players, first to 2: the sheet joins his room.
    await tester.tap(find.bySemanticsLabel('First to 2 home').last);
    await tester.pumpAndSettle();
    expect(find.textContaining("Join Dawit's room 1/4", findRichText: true), findsOneWidget);
    // 3 players: a new room, made from the 1v1 stake by the server.
    await tester.tap(find.bySemanticsLabel('3 players'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Create room', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.textContaining('Create room', findRichText: true));
    await tester.pumpAndSettle();
    expect(joins.last, allOf(containsPair('customStakeMinor', 1000), containsPair('playerCount', 3)));
    expect(readies.single, allOf(containsPair('tokensToWin', 2), containsPair('autoMatch', true)));
  });

  testWidgets('the sidebar turns auto-match off', (tester) async {
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket);
    // Home: my avatar opens the sidebar.
    await tester.tap(find.byTooltip('Profile and settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Auto-match'), 80,
        scrollable: find.descendant(of: find.byType(Drawer), matching: find.byType(Scrollable)));
    expect(find.text('Auto-match'), findsOneWidget);
    final toggle = find.byType(Switch);
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(toggle).value, isTrue);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(toggle).value, isFalse);
  });

  testWidgets('the lobby header: Back, the game, ready players under a live count; no balance', (tester) async {
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byTooltip('Menu'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^Balance')), findsNothing);
    expect(find.text('Ready to play'), findsOneWidget);
    expect(find.text('1 now'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Opened on its own (no screen below): Back goes Home.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Play now'), findsOneWidget);
  });

  for (final language in [AppLanguage.am, AppLanguage.ti, AppLanguage.om]) {
    testWidgets('${language.englishName}: home, lobby and sidebar fit a 360×740 phone', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 740);
      addTearDown(tester.view.reset);
      await _showHub(tester, hub: _Hub(_catalog), socket: FakeSocket(), language: language);
      expect(tester.takeException(), isNull, reason: 'home');
      expect(find.text(lookupAppLocalizations(language.locale).playNow), findsOneWidget);

      final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
      await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true, language: language);
      expect(tester.takeException(), isNull, reason: 'lobby');
      await tester.tap(find.text(lookupAppLocalizations(language.locale).commonChange));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'lobby panel');

      await _showHub(tester, hub: _Hub(_catalog), socket: FakeSocket(), language: language);
      await tester.tap(find.byTooltip(lookupAppLocalizations(language.locale).navProfile));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'sidebar');
      expect(find.text(lookupAppLocalizations(language.locale).navGames), findsWidgets);
    });
  }

  testWidgets('refresh reloads the lobby gently; taps in a row count once', (tester) async {
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    final joins = socket.sent.where((e) => e == 'lobby:join_game').length;

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(socket.sent.where((e) => e == 'lobby:join_game').length, joins + 1);
    expect(socket.reconnects, 0); // the connection was fine: left alone

    await tester.tap(find.byTooltip('Refresh')); // within 3 s: ignored
    await tester.pumpAndSettle();
    expect(socket.sent.where((e) => e == 'lobby:join_game').length, joins + 1);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('refresh makes one fresh connection when the server does not answer', (tester) async {
    var silent = false;
    final socket = FakeSocket()
      ..reply = (event, _) {
        if (event != 'lobby:join_game') return {'ok': true};
        if (silent) throw TimeoutException('no answer');
        return _lobbyReply;
      };
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    silent = true;
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(socket.reconnects, 1);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('the title switches games: idle, it goes straight there and leaves Ludo once', (tester) async {
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);

    await tester.tap(find.bySemanticsLabel('Ludo, switch game'));
    await tester.pumpAndSettle();
    expect(find.text('Switch game'), findsOneWidget);
    expect(find.text('Here'), findsOneWidget);
    expect(find.text('Karta Lat Lat'), findsOneWidget);

    await tester.tap(find.text('Dama'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing); // nothing to give up
    expect(find.bySemanticsLabel('Dama, switch game'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    // Left Ludo exactly once: the closing Ludo screen does not leave Dama.
    expect(socket.sent.where((e) => e == 'lobby:leave').length, 1);
  });

  testWidgets('switching while ready asks first; Stay keeps me in Ludo', (tester) async {
    final ready = {
      'ok': true,
      'data': {...(_lobbyReply['data']! as Map<String, Object>), 'myState': 'READY'},
    };
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? ready : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true, settle: false);

    await tester.tap(find.bySemanticsLabel('Ludo, switch game'));
    await _frames(tester);
    await tester.tap(find.text('Dama'));
    await _frames(tester);
    expect(find.text('Leave Ludo?'), findsOneWidget);
    expect(find.textContaining("You're ready at 10"), findsOneWidget);

    await tester.tap(find.text('Stay'));
    await _frames(tester);
    expect(find.bySemanticsLabel('Ludo, switch game'), findsOneWidget);
    expect(socket.sent, isNot(contains('lobby:leave')));

    await tester.tap(find.bySemanticsLabel('Ludo, switch game'));
    await _frames(tester);
    await tester.tap(find.text('Dama'));
    await _frames(tester);
    await tester.tap(find.text('Leave and play Dama'));
    await _frames(tester);
    expect(socket.sent, contains('lobby:leave'));
    expect(find.bySemanticsLabel('Dama, switch game'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Ludo colour: Random by default; picking Red is sent when I get ready', (tester) async {
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Random colour'), findsOneWidget);
    expect(find.text('Random: colours are drawn when the game starts.'), findsOneWidget);

    await tester.ensureVisible(find.bySemanticsLabel('Red'));
    await tester.tap(find.bySemanticsLabel('Red'));
    await tester.pumpAndSettle();
    expect(find.text('You play'), findsOneWidget);
    expect(find.text('Yellow'), findsOneWidget); // the rival's corner

    await tester.tap(find.textContaining("I'm ready"));
    await tester.pump(const Duration(milliseconds: 300));
    expect(socket.lastPayload['lobby:ready']?['color'], 'RED');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets("a waiting player's colour shows on their row with the corner I'd get", (tester) async {
    final reply = {
      'ok': true,
      'data': {
        'gameModeId': 'ludo-10',
        'myState': 'ONLINE',
        'players': [
          {'userId': 'opponent', 'displayName': 'Dawit G', 'gameModeId': 'ludo-10', 'state': 'READY', 'color': 'GREEN'},
        ],
      },
    };
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? reply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    expect(find.bySemanticsLabel(RegExp('plays Green, you would play Blue')), findsOneWidget);
  });

  testWidgets('a room shows one person per seat in the colour each player plays', (tester) async {
    const reply = {
      'ok': true,
      'data': {
        'gameModeId': 'ludo-4p',
        'myState': 'ONLINE',
        'players': [
          {'userId': 'p1', 'displayName': 'Dawit G', 'gameModeId': 'ludo-4p', 'state': 'READY', 'tokensToWin': 4, 'color': 'RED', 'readyAt': '2026-12-04T10:00:00Z'},
          {'userId': 'p2', 'displayName': 'Abel T', 'gameModeId': 'ludo-4p', 'state': 'READY', 'tokensToWin': 4, 'color': 'BLUE', 'readyAt': '2026-12-04T10:01:00Z'},
          {'userId': 'p3', 'displayName': 'Sara M', 'gameModeId': 'ludo-4p', 'state': 'READY', 'tokensToWin': 4, 'readyAt': '2026-12-04T10:02:00Z'},
        ],
      },
    };
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? reply : {'ok': true};
    await _showHub(
      tester,
      hub: _Hub(const GameHubState(modesByGame: {
        'LUDO': [_mode, _mode4]
      })),
      socket: socket,
      lobby: true,
    );
    // Red, blue, then a random player in grey, and one empty seat.
    expect(find.bySemanticsLabel(RegExp('3 of 4 players in: Red, Blue, Random')), findsWidgets);
    final people = tester.widgetList<Icon>(find.byIcon(Icons.person_rounded)).map((icon) => icon.color).toList();
    expect(people, containsAll([const Color(0xFFE53935), const Color(0xFF1E88E5)]));
    expect(find.byIcon(Icons.person_outline_rounded), findsWidgets);
  });
}
