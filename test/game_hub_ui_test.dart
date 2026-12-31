import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:friends_game_app/core/storage/preferences_storage.dart';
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
  _Wallet(this.balanceMinor);
  final int balanceMinor;

  @override
  WalletViewState build() => WalletViewState(
          wallet: Wallet(
        availableBalance: BigInt.from(balanceMinor),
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

/// The server's answer to joining: at a custom amount it makes that stake.
Map<String, dynamic> _join(Map<String, dynamic> payload, {GameMode base = _mode}) {
  final custom = payload['customStakeMinor'];
  final data = {...(_lobbyReply['data']! as Map<String, Object>)};
  if (custom != null) {
    data['gameModeId'] = 'custom-$custom';
    data['stakes'] = [base.toJson(), {...base.toJson(), 'id': 'custom-$custom', 'stakeAmountMinor': '$custom', 'custom': true}];
  } else {
    data['gameModeId'] = payload['gameModeId'] ?? base.id;
  }
  return {'ok': true, 'data': data};
}

GameMode _stake(String game, String rules, int amountMinor) => GameMode(
      id: '$game-$rules-$amountMinor',
      gameId: game,
      code: '${game}_$amountMinor',
      name: '$game $amountMinor',
      playerCount: 2,
      stakeAmountMinor: amountMinor,
      platformFeeBps: 500,
      turnDurationSeconds: 40,
      rulesVersion: rules,
      enabled: true,
    );

const _grid = ['50', '100', '200', '300', '400', '500', '700', '1000', '2000', '3000', '4000', '5000', '7000', '10000'];

Future<void> _showHub(
  WidgetTester tester, {
  required _Hub hub,
  required FakeSocket socket,
  bool lobby = false,
  double textScale = 1,
  bool settle = true,
  AppLanguage language = AppLanguage.en,
  String at = '/ludo',
  int balanceMinor = 24550,
  PreferencesStorage? storage,
}) async {
  AppLanguage.current = language;
  addTearDown(() => AppLanguage.current = AppLanguage.en);
  final router = GoRouter(initialLocation: lobby ? at : '/home', routes: [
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
    GoRoute(
        path: '/karta',
        builder: (_, __) => const GameLobbyScreen(gameCode: 'KARTA')),
  ]);
  addTearDown(router.dispose);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(SignedInAs.new),
      communicationsRepositoryProvider.overrideWithValue(EmptyCommunications()),
      gameHubControllerProvider.overrideWith(() => hub),
      gameSocketServiceProvider.overrideWithValue(socket),
      walletControllerProvider.overrideWith(() => _Wallet(balanceMinor)),
      if (storage != null) preferencesStorageProvider.overrideWithValue(storage),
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
        ..reply = (event, payload) =>
            event == 'lobby:join_game' ? _join(payload) : {'ok': true};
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
      ..reply = (event, payload) {
        if (event != 'lobby:join_game') return {'ok': true};
        if (++attempts == 1) {
          return {
            'ok': false,
            'message': 'The lobby is temporarily unavailable.'
          };
        }
        return _join(payload);
      };
    await _showHub(tester, hub: hub, socket: socket, lobby: true);
    expect(find.text('The lobby is temporarily unavailable.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Dawit Gebremariam'), findsOneWidget);
  });

  testWidgets(
      'narrow hub and lobby fit larger text and show every stake of the grid',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final socket = FakeSocket()
      ..reply =
          (event, payload) => event == 'lobby:join_game' ? _join(payload) : {'ok': true};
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
    // The panel opens with every choice; the amounts are fixed.
    for (final amount in _grid) {
      expect(find.text(amount), findsOneWidget);
    }
    expect(find.text('Other amount'), findsNothing);
  });

  testWidgets('after "I\'m ready" I am listed with my stake; the panel says so, with a small Stop', (tester) async {
    final readies = <Map<String, dynamic>>[];
    final socket = FakeSocket()
      ..reply = (event, payload) {
        if (event == 'lobby:ready') readies.add(payload);
        return event == 'lobby:join_game' ? _join(payload) : {'ok': true};
      };
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);

    // Ludo: the goal is chosen in the panel (crowns); auto-match is in the sidebar.
    expect(find.text('Auto-match'), findsNothing);
    await tester.tap(find.textContaining("I'm ready", findRichText: true));
    await tester.pump();
    expect(readies.single, allOf(containsPair('tokensToWin', 2), containsPair('autoMatch', true)));

    // The server confirms: I'm ready → my row in the list, the panel one line.
    socket.push('lobby:player_ready', {
      'gameModeId': 'custom-5000',
      'player': {'userId': 'me', 'displayName': 'Me', 'state': 'READY', 'gameModeId': 'custom-5000', 'tokensToWin': 2, 'autoMatch': true},
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Looking for a player…'), findsOneWidget);
    expect(find.text('Me (you)'), findsOneWidget);
    expect(find.text('10000'), findsNothing);
    expect(tester.takeException(), isNull);

    socket.sent.clear();
    expect(find.byTooltip('Stop looking'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(socket.sent, ['lobby:unready']);
    await tester.pumpWidget(const SizedBox()); // stop the waiting loader
  });

  testWidgets('the panel opens with every choice; the arrow folds it, Change opens it; "I\'m ready" stays in reach', (tester) async {
    final socket = FakeSocket()..reply = (event, payload) => event == 'lobby:join_game' ? _join(payload) : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    expect(find.text('10000'), findsOneWidget);
    expect(find.textContaining("I'm ready", findRichText: true), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Hide the panel'));
    await tester.pumpAndSettle();
    expect(find.text('10000'), findsNothing);
    expect(find.textContaining("I'm ready", findRichText: true), findsOneWidget);

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.text('10000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  const damaRules = ['DAMA_ET_FORWARD_V1', 'DAMA_ET_V1'];
  for (final (game, path, rules) in [('DAMA', '/dama', damaRules), ('KARTA', '/karta', ['KARTA_LATLAT_V1'])]) {
    GameHubState catalog(List<int> amounts) => GameHubState(modesByGame: {
          game: [for (final r in rules) for (final a in amounts) _stake(game, r, a)],
        });

    testWidgets('$game has the same fixed stakes as Ludo and opens once on 50', (tester) async {
      final joins = <Map<String, dynamic>>[];
      final socket = FakeSocket()
        ..reply = (event, payload) {
          if (event != 'lobby:join_game') return {'ok': true};
          joins.add(payload);
          return _join(payload, base: _stake(game, rules.last, 1000));
        };
      await _showHub(tester, hub: _Hub(catalog([1000, 2000, 5000])), socket: socket, lobby: true, at: path);
      expect(joins.single['gameModeId'], endsWith('-5000'));
      for (final amount in _grid) {
        expect(find.text(amount), findsOneWidget);
      }
      expect(find.text('10'), findsNothing);
      expect(find.text('Other amount'), findsNothing);
      expect(find.textContaining("I'm ready · 50", findRichText: true), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$game without a 50 stake makes it in the one join', (tester) async {
      final joins = <Map<String, dynamic>>[];
      final socket = FakeSocket()
        ..reply = (event, payload) {
          if (event != 'lobby:join_game') return {'ok': true};
          joins.add(payload);
          return _join(payload, base: _stake(game, rules.last, 1000));
        };
      await _showHub(tester, hub: _Hub(catalog([1000])), socket: socket, lobby: true, at: path);
      expect(joins.single['customStakeMinor'], 5000);
      expect(find.textContaining("I'm ready · 50", findRichText: true), findsOneWidget);
    });

    testWidgets('$game with less than 50 ETB: one join, then "Add funds", never ready at 10', (tester) async {
      final joins = <Map<String, dynamic>>[];
      final socket = FakeSocket()
        ..reply = (event, payload) {
          if (event != 'lobby:join_game') return {'ok': true};
          joins.add(payload);
          return _join(payload, base: _stake(game, rules.last, 1000));
        };
      await _showHub(tester, hub: _Hub(catalog([1000])), socket: socket, lobby: true, at: path, balanceMinor: 3000);
      expect(joins, hasLength(1));
      expect(joins.single, isNot(contains('customStakeMinor')));
      expect(find.text('Add funds'), findsOneWidget);
      expect(find.textContaining("I'm ready", findRichText: true), findsNothing);
    });
  }

  testWidgets('Dama: "Capture optional" plays the same amount and type with free capture', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final joins = <Map<String, dynamic>>[];
    final socket = FakeSocket()
      ..reply = (event, payload) {
        if (event != 'lobby:join_game') return {'ok': true};
        joins.add(payload);
        final ack = _join(payload, base: _stake('DAMA', payload['rulesVersion']?.toString() ?? 'DAMA_ET_V1', 1000));
        return {...ack, 'data': {...ack['data'] as Map, 'freeCapture': true, 'captureClaim': true}};
      };
    final hub = GameHubState(modesByGame: {
      'DAMA': [for (final r in damaRules) _stake('DAMA', r, 5000)],
    });
    await _showHub(tester, hub: _Hub(hub), socket: socket, lobby: true, at: '/dama', storage: await PreferencesStorage.create());
    expect(find.text('Must capture'), findsOneWidget);

    await tester.tap(find.text('Capture optional'));
    await tester.pumpAndSettle();
    expect(joins.last, containsPair('rulesVersion', 'DAMA_ET_FREE_V1'));
    expect(joins.last, containsPair('customStakeMinor', 5000));

    // The claim rule explains itself the first time.
    await tester.tap(find.text('Forget and lose it'));
    await tester.pumpAndSettle();
    expect(find.textContaining('tap that piece'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(joins.last, containsPair('rulesVersion', 'DAMA_ET_CLAIM_V1'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dama: a server without free capture shows no choice', (tester) async {
    final socket = FakeSocket()..reply = (event, payload) => event == 'lobby:join_game' ? _join(payload, base: _stake('DAMA', 'DAMA_ET_V1', 1000)) : {'ok': true};
    final hub = GameHubState(modesByGame: {
      'DAMA': [for (final r in damaRules) _stake('DAMA', r, 5000)],
    });
    await _showHub(tester, hub: _Hub(hub), socket: socket, lobby: true, at: '/dama');
    expect(find.text('Capture optional'), findsNothing);
  });

  testWidgets('the server refuses the 50 for my balance: the usual stake is joined instead', (tester) async {
    final joins = <Map<String, dynamic>>[];
    final socket = FakeSocket()
      ..reply = (event, payload) {
        if (event != 'lobby:join_game') return {'ok': true};
        joins.add(payload);
        if (joins.length == 1) return {'ok': false, 'code': 'INSUFFICIENT_BALANCE_FOR_MATCH', 'message': 'no'};
        return _join(payload);
      };
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
    expect(joins[1], isNot(contains('customStakeMinor')));
    expect(find.text('Dawit Gebremariam'), findsOneWidget);
  });

  testWidgets('chat is a header icon with the unread count; it opens over the list', (tester) async {
    final socket = FakeSocket()..reply = (event, payload) => event == 'lobby:join_game' ? _join(payload) : {'ok': true};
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
    expect(find.textContaining("I'm ready · 50", findRichText: true), findsOneWidget);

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
          'code': 'LUDO_${players}P_CUSTOM_5000',
          'name': 'Ludo $players players - 50 ETB',
          'playerCount': players,
          'stakeAmountMinor': '5000',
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
        final made = payload['playerCount'] == 3;
        return {
          'ok': true,
          'data': {
            'gameModeId': made ? 'ludo-3p-new' : payload['gameModeId'] ?? 'ludo-50',
            'myState': 'ONLINE',
            'stakes': [_mode.toJson(), _stake('LUDO', 'LUDO_CLASSIC_V3', 5000).toJson()..['id'] = 'ludo-50', roomStake('ludo-4p-c', 4), if (made) roomStake('ludo-3p-new', 3)],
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
    // Dawit waits at 4 players, first to 2, 50 ETB (what the sheet opens on): join his room.
    expect(find.textContaining("Join Dawit's room 1/4", findRichText: true), findsOneWidget);
    // 3 players: a new room, made from the 1v1 stake by the server.
    await tester.tap(find.bySemanticsLabel('3 players'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Create room', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.textContaining('Create room', findRichText: true));
    await tester.pumpAndSettle();
    expect(joins.last, allOf(containsPair('customStakeMinor', 5000), containsPair('playerCount', 3)));
    expect(readies.single, allOf(containsPair('tokensToWin', 2), containsPair('autoMatch', true)));
  });

  testWidgets('the sidebar turns auto-match off', (tester) async {
    final socket = FakeSocket()..reply = (event, payload) => event == 'lobby:join_game' ? _join(payload) : {'ok': true};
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
    final socket = FakeSocket()..reply = (event, payload) => event == 'lobby:join_game' ? _join(payload) : {'ok': true};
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

      final socket = FakeSocket()..reply = (event, payload) => event == 'lobby:join_game' ? _join(payload) : {'ok': true};
      await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true, language: language);
      expect(tester.takeException(), isNull, reason: 'lobby');
      await _showHub(tester, hub: _Hub(_catalog), socket: FakeSocket(), language: language);
      await tester.tap(find.byTooltip(lookupAppLocalizations(language.locale).navProfile));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'sidebar');
      expect(find.text(lookupAppLocalizations(language.locale).navGames), findsWidgets);
    });
  }

  testWidgets('refresh reloads the lobby gently; taps in a row count once', (tester) async {
    final socket = FakeSocket()..reply = (event, payload) => event == 'lobby:join_game' ? _join(payload) : {'ok': true};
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
    final socket = FakeSocket()..reply = (event, payload) => event == 'lobby:join_game' ? _join(payload) : {'ok': true};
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
    final socket = FakeSocket()..reply = (event, payload) => event == 'lobby:join_game' ? _join(payload) : {'ok': true};
    await _showHub(tester, hub: _Hub(_catalog), socket: socket, lobby: true);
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
