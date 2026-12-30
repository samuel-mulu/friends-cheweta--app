import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/history/domain/match_history.dart';
import 'package:friends_game_app/features/history/presentation/controllers/match_history_controller.dart';
import 'package:friends_game_app/features/match/presentation/screens/match_result_screen.dart';
import 'support/fake_socket.dart';

/// A 3-player Ludo room that just finished (a won, me second, b third).
final _room = MatchHistoryItem(
  id: 'room-1',
  status: 'FINISHED',
  gameName: 'Ludo',
  modeName: 'Ludo 10 · 3 players',
  stakeAmountMinor: 1000,
  createdAt: DateTime(2026, 12, 4),
  gameCode: 'LUDO',
  participants: const [
    MatchParticipantSummary(userId: 'a', fullName: 'Abel T', seat: 0, resultPosition: 1),
    MatchParticipantSummary(userId: 'me', fullName: 'Me', seat: 1, resultPosition: 2),
    MatchParticipantSummary(userId: 'b', fullName: 'Bethel K', seat: 2, resultPosition: 3),
  ],
  winnerOrder: const ['a', 'me', 'b'],
  settlement: const MatchSettlementSummary(winnerUserId: 'a', potAmountMinor: 3000, platformFeeMinor: 300, payoutAmountMinor: 2700),
);

Map<String, dynamic> _offer(List<String> accepted) => {
      'id': 'r1',
      'kind': 'REMATCH',
      'sourceMatchId': 'room-1',
      'challengerId': 'a',
      'opponentId': 'me',
      'status': 'PENDING',
      'playerIds': ['a', 'me', 'b'],
      'acceptedIds': accepted,
      'colorWishes': ['GREEN', 'YELLOW', 'BLUE'],
      'playerNames': {'a': 'Abel T', 'me': 'Me', 'b': 'Bethel K'},
    };

Future<void> _show(WidgetTester tester, FakeSocket socket) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 1800);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      gameSocketServiceProvider.overrideWithValue(socket),
      authControllerProvider.overrideWith(SignedInAs.new),
      matchDetailProvider('room-1').overrideWith((ref) async => _room),
    ],
    child: MaterialApp(theme: AppTheme.light(), home: const MatchResultScreen(gameCode: 'LUDO', matchId: 'room-1')),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

/// A drawn Dama match at 10 ETB, with [fee] taken in all.
Future<void> _showDraw(WidgetTester tester, int fee) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 1800);
  addTearDown(tester.view.resetPhysicalSize);
  final match = MatchHistoryItem(
    id: 'draw-1',
    status: 'FINISHED',
    gameName: 'Dama',
    modeName: 'Dama 10',
    stakeAmountMinor: 1000,
    createdAt: DateTime(2026, 12, 24),
    gameCode: 'DAMA',
    isDraw: true,
    participants: const [
      MatchParticipantSummary(userId: 'a', fullName: 'Abel T', seat: 0, resultPosition: 1),
      MatchParticipantSummary(userId: 'me', fullName: 'Me', seat: 1, resultPosition: 1),
    ],
    settlement: MatchSettlementSummary(winnerUserId: '', potAmountMinor: 2000, platformFeeMinor: fee, payoutAmountMinor: 0),
  );
  await tester.pumpWidget(ProviderScope(
    overrides: [
      gameSocketServiceProvider.overrideWithValue(FakeSocket()),
      authControllerProvider.overrideWith(SignedInAs.new),
      matchDetailProvider('draw-1').overrideWith((ref) async => match),
    ],
    child: MaterialApp(theme: AppTheme.light(), home: const MatchResultScreen(gameCode: 'DAMA', matchId: 'draw-1')),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('a draw with a shared fee shows my share and what I get back', (tester) async {
    await _showDraw(tester, 200);
    expect(find.text('Your share of the fee'), findsOneWidget);
    expect(find.text(MoneyFormatter.minorToEtb(BigInt.from(100))), findsOneWidget);
    expect(find.text('You get back'), findsOneWidget);
    expect(find.text(MoneyFormatter.minorToEtb(BigInt.from(900))), findsOneWidget);
    expect(find.text('Returned'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a draw without a fee says the stakes are returned', (tester) async {
    await _showDraw(tester, 0);
    expect(find.text('Returned'), findsOneWidget);
    expect(find.text('You get back'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a finished 3-player room offers a rematch to all three', (tester) async {
    await _show(tester, FakeSocket());
    expect(find.text('Rematch · all 3 players'), findsOneWidget);
    expect(find.text('Same stake and goal. Everyone moves one colour clockwise.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox()); // stop the screen's poller
  });

  testWidgets('an offer lists everyone, their next colour and answer; my yes then waits', (tester) async {
    final socket = FakeSocket()
      ..reply = (event, _) => switch (event) {
            'challenge:active' => {'ok': true, 'data': _offer(['a'])},
            'challenge:accept' => {'ok': true, 'data': _offer(['a', 'me'])},
            _ => {'ok': true},
          };
    await _show(tester, socket);

    expect(find.text('Abel wants a rematch'), findsOneWidget);
    expect(find.text('Next game you play'), findsOneWidget);
    expect(find.text('Yellow'), findsOneWidget); // one corner on from last game
    expect(find.bySemanticsLabel(RegExp('Abel T, in, plays Green')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('You, waiting, plays Yellow')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Bethel K, waiting, plays Blue')), findsWidgets);

    await tester.tap(find.text('Accept · play again'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.bySemanticsLabel(RegExp('You, in, plays Yellow')), findsWidgets);
    expect(find.text('Waiting for 1 more player…'), findsOneWidget);
    expect(find.text('Back out'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
