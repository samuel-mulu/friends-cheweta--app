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

/// Ludo has one set of turn rules (one roll per turn, only a six brings a
/// token out); the app only explains and shows what the server decided.
void main() {
  group('the rules shown', () {
    testWidgets('How to Play states one roll per turn, on a small phone', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showGameTypes(context, GameCodes.ludo),
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('One roll per turn', skipOffstage: false), findsOneWidget);
      expect(find.textContaining('three', findRichText: true, skipOffstage: false), findsNothing);
    });

    test('practice never asks the server for other rules', () async {
      final socket = FakeSocket();
      Map<String, dynamic>? payload;
      socket.reply = (_, data) {
        payload = data;
        return {'ok': true, 'data': {'matchId': 'pm-1', 'gameCode': GameCodes.ludo}};
      };
      final container = ProviderContainer(overrides: [gameSocketServiceProvider.overrideWithValue(socket)]);
      addTearDown(container.dispose);
      await container.read(practiceLauncherProvider).start(PracticeLevel.easy);
      expect(payload!.containsKey('ruleset'), isFalse);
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
