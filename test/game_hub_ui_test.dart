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
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_grid.dart';
import 'package:friends_game_app/features/home/presentation/screens/home_screen.dart';
import 'package:friends_game_app/features/shell/presentation/main_shell.dart';
import 'package:friends_game_app/features/wallet/domain/wallet.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';

import 'support/fake_socket.dart';
import 'support/fake_communications.dart';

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
}) async {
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
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  ));
  await tester.pumpAndSettle();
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
    expect(find.textContaining('FRIENDS', findRichText: true), findsOneWidget);
    // Narrow: every live game is one full-width card.
    final cards = find.byType(LiveGameCard);
    expect(tester.getSize(cards.at(2)).width, tester.getSize(cards.first).width);

    await tester.tap(find.text('Ludo'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Lobby chat'), findsOneWidget);
    // The stake grid sits in the thumb zone; "Other amount" opens the custom stake.
    expect(find.text('Play for any amount'), findsNothing);
    await tester.tap(find.text('Other amount'));
    await tester.pumpAndSettle();
    expect(find.text('Play for any amount'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('after "I\'m ready" I am listed with Edit; the panel is one status line', (tester) async {
    final readies = <Map<String, dynamic>>[];
    final socket = FakeSocket()
      ..reply = (event, payload) {
        if (event == 'lobby:ready') readies.add(payload);
        return event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
      };
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);

    // Ludo: the goal is chosen in the panel (crowns); auto-match is in the sidebar.
    expect(find.text('Auto-match'), findsNothing);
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
    await tester.tap(find.text('Edit'));
    await tester.pump();
    expect(socket.sent, ['lobby:unready']);
    await tester.pumpWidget(const SizedBox()); // stop the waiting loader
  });

  testWidgets('the arrow hides and shows the panel; "I\'m ready" stays in reach', (tester) async {
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    expect(find.text('Other amount'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Hide the panel'));
    await tester.pumpAndSettle();
    expect(find.text('Other amount'), findsNothing);
    expect(find.textContaining("I'm ready", findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.bySemanticsLabel('Show the panel'));
    await tester.pumpAndSettle();
    expect(find.text('Other amount'), findsOneWidget);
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

    // One list: the room, with its size badge; no sections or stake filter.
    expect(find.text('3–4 players'), findsOneWidget);
    expect(find.text('All stakes'), findsNothing);
    expect(find.text('Dawit'), findsOneWidget);
    expect(find.text('3 more players to start'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
    // The bottom panel is 1v1 only: no size chips, plain "I'm ready".
    expect(find.bySemanticsLabel('Players'), findsNothing);
    expect(find.textContaining("I'm ready  10", findRichText: true), findsOneWidget);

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
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Auto-match'), 80,
        scrollable: find.descendant(of: find.byType(Drawer), matching: find.byType(Scrollable)));
    expect(find.text('Auto-match'), findsOneWidget);
    final toggle = find.byType(Switch);
    expect(tester.widget<Switch>(toggle).value, isTrue);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(toggle).value, isFalse);
  });

  testWidgets('the lobby opens the sidebar too: grouped, with auto-match', (tester) async {
    final socket = FakeSocket()..reply = (event, _) => event == 'lobby:join_game' ? _lobbyReply : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    expect(find.byTooltip('Back'), findsOneWidget);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('Games'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Auto-match'), 80,
        scrollable: find.descendant(of: find.byType(Drawer), matching: find.byType(Scrollable)));
    expect(find.text('LOBBY'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
