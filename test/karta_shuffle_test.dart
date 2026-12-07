import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/audio/game_sound_service.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/chat/application/match_chat_controller.dart';
import 'package:friends_game_app/features/karta/application/karta_match_controller.dart';
import 'package:friends_game_app/features/karta/presentation/screens/karta_match_screen.dart';
import 'package:friends_game_app/features/karta/presentation/widgets/karta_cards.dart';
import 'support/fake_socket.dart';
import 'package:friends_game_app/l10n/l10n.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';

/// A live Karta state: [starter] deals, the other player calls.
Map<String, dynamic> _state({
  String starter = 'me',
  bool calling = true,
  int? shuffles = 0,
  int version = 4,
  String commitment = 'c0',
}) {
  final caller = starter == 'me' ? 'op' : 'me';
  return {
    'matchId': 'k1',
    'rulesVersion': 'KARTA_LATLAT_V1',
    'version': version,
    'phase': 'PLAYING',
    'players': [
      {'userId': 'me'},
      {'userId': 'op'},
    ],
    'targetScore': 3,
    'scores': {'me': 0, 'op': 0},
    'round': 1,
    'starterId': starter,
    'callerId': caller,
    'calledRank': calling ? null : 'K',
    'roundPhase': calling ? 'CALLING' : 'FLIPPING',
    'currentPlayerId': calling ? caller : starter,
    'receiverId': calling ? null : caller,
    'dealt': const [],
    'deckCommitment': commitment,
    if (shuffles != null) 'shuffles': shuffles,
    'lastRound': null,
    'winnerOrder': const [],
  };
}

class _QuietChat extends MatchChatController {
  @override
  Future<void> load(String matchId) async {}
}

FakeSocket _socket(Map<String, dynamic> game) => FakeSocket()
  ..reply = (event, payload) => event == 'karta:join'
      ? {
          'ok': true,
          'state': {'game': game},
          'participants': [
            {'userId': 'me', 'fullName': 'Me Myself'},
            {'userId': 'op', 'fullName': 'Opponent Player'},
          ],
        }
      : {'ok': true};

Future<ProviderContainer> _pump(WidgetTester tester, FakeSocket socket, {Size size = const Size(360, 740), AppLanguage language = AppLanguage.en}) async {
  AppLanguage.current = language;
  addTearDown(() => AppLanguage.current = AppLanguage.en);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      gameSocketServiceProvider.overrideWithValue(socket),
      authControllerProvider.overrideWith(SignedInAs.new),
      matchChatControllerProvider.overrideWith(_QuietChat.new),
      gameSoundServiceProvider.overrideWithValue(GameSoundService(null)),
    ],
    child: MaterialApp(
      locale: language.locale,
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: AppL10n.delegates,
      home: const KartaMatchScreen(matchId: 'k1'),
    ),
  ));
  await tester.pump();
  await tester.pump();
  return ProviderScope.containerOf(tester.element(find.byType(KartaMatchScreen)));
}

void main() {
  group('shuffle', () {
    testWidgets('the dealer gets a Shuffle button while the chooser picks; it sends karta:shuffle', (tester) async {
      final socket = _socket(_state());
      await _pump(tester, socket);
      expect(find.text('Shuffle · 3'), findsOneWidget);
      expect(find.text('Tap to LAT'), findsNothing);

      await tester.tap(find.text('Shuffle · 3'));
      await tester.pump();
      expect(socket.sent, contains('karta:shuffle'));
      expect(socket.lastPayload['karta:shuffle'], containsPair('expectedVersion', 4));
    });

    testWidgets('a shuffle event riffles the deck, updates the sealed deck, and keeps the clock', (tester) async {
      final socket = _socket(_state());
      final container = await _pump(tester, socket);
      final clock = container.read(kartaMatchControllerProvider).timing.turnEndsAt;

      socket.push('karta:deck_shuffled', {'playerId': 'me', 'round': 1, 'deckCommitment': 'c1', 'shuffles': 1},
          matchId: 'k1', version: 5);
      await tester.pump();
      final match = container.read(kartaMatchControllerProvider);
      expect(match.game!.deckCommitment, 'c1');
      expect(match.game!.shuffles, 1);
      expect(match.game!.version, 5);
      expect(match.shuffleSeq, 1);
      expect(match.timing.turnEndsAt, clock);

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Shuffling…'), findsOneWidget);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text('Shuffle · 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the button goes when the rank is called, and when none are left', (tester) async {
      final socket = _socket(_state(shuffles: 2));
      await _pump(tester, socket);
      expect(find.text('Shuffle · 1'), findsOneWidget);

      socket.push('karta:rank_called', {'playerId': 'op', 'rank': 'K', 'round': 1}, matchId: 'k1', version: 5);
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Shuffle ·'), findsNothing);
      expect(find.text('Tap to LAT'), findsOneWidget);

      final used = _socket(_state(shuffles: 3));
      await _pump(tester, used);
      expect(find.textContaining('Shuffle ·'), findsNothing);
    });

    testWidgets('only the dealer sees it, and not against an older server', (tester) async {
      await _pump(tester, _socket(_state(starter: 'op')));
      expect(find.textContaining('Shuffle ·'), findsNothing);

      await _pump(tester, _socket(_state(shuffles: null)));
      expect(find.textContaining('Shuffle ·'), findsNothing);
    });

    test('a round won after shuffles is verified against the last sealed deck', () async {
      final socket = _socket(_state(starter: 'op'));
      final container = ProviderContainer(overrides: [
        gameSocketServiceProvider.overrideWithValue(socket),
        authControllerProvider.overrideWith(SignedInAs.new),
      ]);
      addTearDown(container.dispose);
      final controller = container.read(kartaMatchControllerProvider.notifier);
      await controller.join('k1');
      final seed = 'secret-after-shuffle';
      final commitment = sha256.convert(utf8.encode(seed)).toString();
      socket.push('karta:deck_shuffled', {'playerId': 'op', 'deckCommitment': commitment, 'shuffles': 1},
          matchId: 'k1', version: 5);
      await flush();
      socket.push('karta:rank_called', {'playerId': 'me', 'rank': 'K'}, matchId: 'k1', version: 6);
      await flush();
      socket.push('karta:card_flipped', {'playerId': 'me', 'card': 'KH', 'index': 0}, matchId: 'k1', version: 7);
      socket.push(
          'karta:round_won',
          {
            'playerId': 'me',
            'result': {'round': 1, 'winnerId': 'me', 'rank': 'K', 'card': 'KH', 'flips': 1, 'seed': seed},
            'scores': {'me': 1, 'op': 0},
          },
          matchId: 'k1',
          version: 7);
      await flush();
      expect(container.read(kartaMatchControllerProvider).roundEnd?.verified, isTrue);
    });

    test('a call that crosses a shuffle is sent again once the table is synced', () async {
      var calls = 0;
      final socket = _socket(_state(starter: 'op'));
      final join = socket.reply;
      socket.reply = (event, payload) {
        if (event != 'karta:call') return join(event, payload);
        calls++;
        return calls == 1 ? {'ok': false, 'code': 'MATCH_VERSION_CONFLICT'} : {'ok': true};
      };
      final container = ProviderContainer(overrides: [
        gameSocketServiceProvider.overrideWithValue(socket),
        authControllerProvider.overrideWith(SignedInAs.new),
      ]);
      addTearDown(container.dispose);
      final controller = container.read(kartaMatchControllerProvider.notifier);
      await controller.join('k1');
      expect(await controller.call('7'), isTrue);
      expect(calls, 2);
      expect(socket.lastPayload['karta:call'], containsPair('rank', '7'));
    });
  });

  for (final language in [AppLanguage.am, AppLanguage.ti, AppLanguage.om]) {
    testWidgets('${language.englishName}: the Karta table fits a short phone while I deal', (tester) async {
      await _pump(tester, _socket(_state(calling: false)), size: const Size(360, 600), language: language);
      expect(tester.takeException(), isNull);
      expect(find.text(lookupAppLocalizations(language.locale).tapToLat), findsOneWidget);
    });

    testWidgets('${language.englishName}: the Karta table fits a short phone while I choose a rank', (tester) async {
      await _pump(tester, _socket(_state(starter: 'op')), size: const Size(360, 600), language: language);
      expect(tester.takeException(), isNull);
      expect(find.text(lookupAppLocalizations(language.locale).kartaRuleChoose), findsOneWidget);
    });

    testWidgets('${language.englishName}: the shuffle button fits for the dealer', (tester) async {
      await _pump(tester, _socket(_state()), size: const Size(360, 600), language: language);
      expect(tester.takeException(), isNull);
      expect(find.text(lookupAppLocalizations(language.locale).shuffleChip(3)), findsOneWidget);
    });
  }

  group('throw from the deck', () {
    testWidgets('on my deal the deck says Tap to LAT and a tap throws', (tester) async {
      final socket = _socket(_state(calling: false));
      await _pump(tester, socket);
      expect(find.text('Tap to LAT'), findsOneWidget);

      await tester.tap(find.byType(KartaCardBack).first);
      await tester.pump();
      expect(socket.sent, contains('karta:flip'));
    });

    testWidgets('a flick on the deck throws too', (tester) async {
      final socket = _socket(_state(calling: false));
      await _pump(tester, socket);
      await tester.fling(find.byType(KartaCardBack).first, const Offset(0, -120), 900);
      await tester.pump();
      expect(socket.sent, contains('karta:flip'));
    });

    testWidgets('not my deal: no invitation, and the deck does nothing', (tester) async {
      final socket = _socket(_state(starter: 'op', calling: false));
      await _pump(tester, socket);
      expect(find.text('Tap to LAT'), findsNothing);
      await tester.tap(find.byType(KartaCardBack).first, warnIfMissed: false);
      await tester.pump();
      expect(socket.sent, isNot(contains('karta:flip')));
    });

    testWidgets('fits a short screen without overflow (a room strip takes height)', (tester) async {
      await _pump(tester, _socket(_state(calling: false)), size: const Size(360, 560));
      expect(tester.takeException(), isNull);
      expect(find.text('Tap to LAT'), findsOneWidget);
    });
  });

  testWidgets('KartaShuffle plays once per seq and settles back on the deck', (tester) async {
    Widget shuffle(int seq) => MaterialApp(
          home: Center(child: KartaShuffle(seq: seq, child: const KartaCardBack(width: 70, key: ValueKey('deck')))),
        );
    await tester.pumpWidget(shuffle(0));
    expect(find.byKey(const ValueKey('deck')), findsOneWidget);
    await tester.pumpWidget(shuffle(1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('deck')), findsNothing);
    expect(find.byType(KartaCardBack), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('deck')), findsOneWidget);
  });
}
