import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/match/presentation/match_info.dart';

const _json = {
  'source': 'AUTO',
  'stakeAmountMinor': '5000',
  'platformFeeBps': 750,
  'sessionCode': 'LD-7',
  'gameMode': {'turnDurationSeconds': 30},
  'participants': [{}, {}, {}],
};

Future<void> _open(WidgetTester tester, Future<MatchTerms> Function() load) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [matchTermsProvider.overrideWith((ref, id) => load())],
    child: MaterialApp(
      theme: AppTheme.dark(),
      home: Builder(
        builder: (context) => Scaffold(
          body: MatchInfoButton(
            onTap: () => showMatchInfo(
              context,
              matchId: 'm1',
              variant: GameVariants.find('LUDO_MISSED_CAPTURE_V1'),
              tokensToWin: 2,
              maxStrikes: 3,
              players: const [
                (name: 'You', color: Colors.red, colorName: 'Red'),
                (name: 'Samuel', color: Colors.yellow, colorName: 'Yellow'),
              ],
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.byType(MatchInfoButton));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  test('money is worked out like the server: pot, fee rounded down, winner', () {
    final terms = MatchTerms.fromJson(_json);
    expect((terms.potMinor, terms.feeMinor, terms.winnerMinor, terms.feePercent), (15000, 1125, 13875, '7.5%'));
    expect(MatchTerms.fromJson({..._json, 'platformFeeBps': 1000}).feePercent, '10%');
    expect(MatchTerms.fromJson({..._json, 'platformFeeBps': 0}).feePercent, '0%');
  });

  testWidgets('shows the type, goal, money, time, players and game number', (tester) async {
    await _open(tester, () async => MatchTerms.fromJson(_json));
    for (final text in ['Miss a hit, lose', 'First to 2 home', '50 ETB', '150 ETB', '11.25 ETB', '138.75 ETB', '30 seconds', 'Samuel', 'Game LD-7']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('practice shows no money', (tester) async {
    await _open(tester, () async => MatchTerms.fromJson({..._json, 'source': 'PRACTICE', 'stakeAmountMinor': '0'}));
    expect(find.text('Free practice'), findsOneWidget);
    expect(find.textContaining('ETB'), findsNothing);
  });

  testWidgets('without the money details the rest still shows, and it can be tried again', (tester) async {
    var calls = 0;
    await _open(tester, () async => calls++ == 0 ? throw StateError('offline') : MatchTerms.fromJson(_json));
    expect(find.text('First to 2 home'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('138.75 ETB'), findsOneWidget);
  });
}
