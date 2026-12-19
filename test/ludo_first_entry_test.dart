import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/variant_picker.dart';
import 'package:friends_game_app/features/ludo/application/ludo_event_reducer.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_match_models.dart';
import 'package:friends_game_app/features/match/application/practice_launcher.dart';

import 'support/fake_socket.dart';
import 'support/ludo_fixtures.dart';

/// FIRST_ENTRY_V1 (a free-practice test on the server) and the choices after
/// someone leaves: the app only explains and shows what the server decided.
void main() {
  LudoGameState game(Map<String, dynamic> extra) => LudoGameState.fromJson({
        'rulesVersion': 'LUDO_CLASSIC_V3',
        'matchId': 'm1',
        'version': 1,
        'phase': 'PLAYING',
        'turnPhase': 'WAITING_FOR_ROLL',
        'players': const [],
        ...extra,
      });

  group('the rule shown is the rule played', () {
    test('the match rule set is read and kept; older matches have none', () {
      final first = game({'yardTries': 1, 'turnRules': {'ruleset': 'FIRST_ENTRY_V1'}, 'entryMisses': {'me': 3}});
      expect(first.ruleset, ludoFirstEntryRuleset);
      expect(first.copyWith(version: 2).ruleset, ludoFirstEntryRuleset);
      expect(game({'yardTries': 3}).ruleset, isNull);
    });

    test('LEGACY, TRADITIONAL and the test each get their own text', () {
      expect(ludoEntryRule(3).title, 'Three tries for a six');
      expect(ludoEntryRule(null).title, 'Three tries for a six');
      final traditional = ludoEntryRule(1, ruleset: 'TRADITIONAL');
      expect(traditional.text, contains('One roll per turn'));
      expect(traditional.text, isNot(contains('%')));
      final test = ludoEntryRule(1, ruleset: ludoFirstEntryRuleset).text;
      expect(test, contains('not ordinary equal dice'));
      expect(test, contains('never certain'));
    });

    test('every language states all the odds', () {
      for (final lang in ['en', 'am', 'ti', 'om']) {
        final arb = jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map;
        final text = arb['ludoFirstEntryText'] as String;
        expect(
          RegExp(r'\d+(\.\d+)?%').allMatches(text).map((m) => m.group(0)).toList(),
          ['16.7%', '20%', '25%', '30%', '35%', '40%'],
          reason: lang,
        );
      }
    });

    testWidgets('the existing How to Play sheet shows it on a small phone', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showGameTypes(context, GameCodes.ludo, yardTries: 1, ruleset: ludoFirstEntryRuleset),
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('16.7%', skipOffstage: false), findsOneWidget);
    });
  });

  group('asking for the test', () {
    Future<Map<String, dynamic>?> sent({required bool testBuild, String gameCode = GameCodes.ludo}) async {
      final socket = FakeSocket();
      Map<String, dynamic>? payload;
      socket.reply = (_, data) {
        payload = data;
        return {'ok': true, 'data': {'matchId': 'pm-1', 'gameCode': gameCode}};
      };
      final container = ProviderContainer(overrides: [
        gameSocketServiceProvider.overrideWithValue(socket),
        if (testBuild) practiceLauncherProvider.overrideWith((ref) => PracticeLauncher(ref, firstEntryTest: true)),
      ]);
      addTearDown(container.dispose);
      await container.read(practiceLauncherProvider).start(PracticeLevel.easy, gameCode: gameCode);
      return payload;
    }

    test('a normal build never asks', () async {
      expect((await sent(testBuild: false))!.containsKey('ruleset'), isFalse);
    });

    test('a test build asks, for Ludo only', () async {
      expect((await sent(testBuild: true))!['ruleset'], 'FIRST_ENTRY_V1');
      expect((await sent(testBuild: true, gameCode: GameCodes.dama))!.containsKey('ruleset'), isFalse);
    });

    test('a refusal is an error, not another game', () async {
      final socket = FakeSocket()
        ..reply = (_, __) => {'ok': false, 'code': 'LUDO_RULESET_NOT_AVAILABLE', 'message': 'This Ludo test is not open now.'};
      final container = ProviderContainer(overrides: [gameSocketServiceProvider.overrideWithValue(socket)]);
      addTearDown(container.dispose);
      await expectLater(
        container.read(practiceLauncherProvider).start(PracticeLevel.easy),
        throwsA(isA<PracticeStartException>()),
      );
    });
  });

  group('someone leaves while I choose a token', () {
    final choosing = snapshotWith(red: [1, 10, 20, -1], turnPhase: 'WAITING_FOR_MOVE', dice: 3, legal: ['RED-2', 'RED-3']);
    Map<String, dynamic> preview(String id, int to) => {'tokenId': id, 'toProgress': to, 'captures': const [], 'safe': false};

    test('the server sent new choices: they replace the old ones, and the clock stays', () {
      final event = ludoEvent('ludo:player_resigned', {
        'playerId': 'p2',
        'tokenIds': const ['YELLOW-1'],
        'legalMoves': [preview('RED-1', 4), preview('RED-2', 13), preview('RED-3', 23)],
      }, serverTime: '2026-12-17T10:00:20Z');
      final next = reduceLudoEvent(choosing, event, 8);
      expect(next.game.legalTokenIds, ['RED-1', 'RED-2', 'RED-3']);
      expect(next.game.turnPhase, LudoTurnPhase.waitingForMove);
      expect(next.game.diceValue, 3);

      final deadline = DateTime.utc(2026, 12, 17, 10, 0, 30);
      final timing = LudoTimingState(
        matchId: 'm1',
        version: 7,
        playerId: 'me',
        turnPhase: LudoTurnPhase.waitingForMove,
        turnEndsAt: deadline,
        consecutiveTimeoutsByPlayer: const {},
      );
      expect(estimateTimingAfterEvent(timing, next, event, turnSeconds: 30)!.turnEndsAt, deadline);
    });

    test('an older server sends none: nothing changes', () {
      final next = reduceLudoEvent(choosing, ludoEvent('ludo:player_resigned', {'playerId': 'p2', 'tokenIds': const []}), 8);
      expect(next.game.legalTokenIds, ['RED-2', 'RED-3']);
    });
  });
}
