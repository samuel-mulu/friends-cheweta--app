import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/audio/game_sound_service.dart';
import 'package:friends_game_app/core/storage/preferences_storage.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/history/application/replay_track.dart';
import 'package:friends_game_app/features/history/data/match_history_repository.dart';
import 'package:friends_game_app/features/history/domain/match_history.dart';
import 'package:friends_game_app/features/history/presentation/screens/history_screen.dart';
import 'package:friends_game_app/features/history/presentation/screens/match_replay_screen.dart';
import 'package:friends_game_app/features/karta/domain/karta_models.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_match_models.dart';
import 'package:friends_game_app/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fake_socket.dart';

/// Matches played by the server's own engines, as `GET /matches/:id/replay` sends them.
MatchReplay load(String name) => MatchReplay.fromJson(jsonDecode(File('test/support/replays/$name.json').readAsStringSync()) as Map<String, dynamic>);

/// Every step replayed on the phone must end exactly where the server ended.
void expectSameEnd(MatchReplay replay) {
  final track = ReplayTrack.from(replay)!;
  final end = replay.finalGame!;
  switch (track) {
    case LudoReplayTrack():
      final server = LudoGameState.fromJson(end);
      String places(LudoGameState g) => [for (final p in g.players) for (final t in p.tokens) '${t.id}:${t.progress}:${t.state.name}'].join(' ');
      expect(places(track.snapshots.last.game), places(server));
      expect(track.snapshots.last.game.winnerOrder, server.winnerOrder);
      expect(track.snapshots.first.game.players.expand((p) => p.tokens).every((t) => t.progress == -1), isTrue);
    case DamaReplayTrack():
      expect(track.games.last.board, end['board']);
      expect(track.games.last.winnerOrder, end['winnerOrder']);
      expect(track.games.last.plyCount, end['plyCount']);
      // Who moves first is right as well.
      expect(track.games.first.currentPlayerId, track.steps.first.first.data['playerId']);
    case KartaReplayTrack():
      final server = KartaGame.fromJson(end);
      expect(track.games.last.scores, server.scores);
      expect(track.games.last.dealt.map((d) => d.card), server.dealt.map((d) => d.card));
      expect(track.games.last.winnerOrder, server.winnerOrder);
      expect(track.games.first.callerId, track.steps.expand((s) => s).firstWhere((e) => e.name == 'karta:rank_called').data['playerId']);
  }
}

late PreferencesStorage _storage;

Widget app(Widget child, {List<Override> overrides = const []}) => ProviderScope(
      overrides: [
        preferencesStorageProvider.overrideWithValue(_storage),
        gameSoundServiceProvider.overrideWithValue(GameSoundService(null)),
        authControllerProvider.overrideWith(SignedInAs.new),
        ...overrides,
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

class _Repository implements MatchHistoryRepository {
  final asked = <MatchFilters>[];
  @override
  Future<MatchHistoryPage> mine({int limit = 20, String? cursor, MatchFilters filters = const MatchFilters()}) async {
    asked.add(filters);
    return const MatchHistoryPage(items: []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'sound_enabled': false});
    _storage = await PreferencesStorage.create();
  });

  const games = ['ludo_2_resign', 'dama', 'karta'];

  for (final game in games) {
    test('$game: the replay ends where the server ended', () => expectSameEnd(load(game)));

    testWidgets('$game: next, previous and play to the end', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 700)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final track = ReplayTrack.from(load(game))!;
      final total = track.length;
      await tester.pumpWidget(app(ReplayPlayer(track: track, me: 'a')));
      expect(find.text('0 / $total'), findsOneWidget);

      // It starts by itself; next pauses it and goes on by one.
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('1 / $total'), findsOneWidget);
      await tester.tap(find.byTooltip('Next move'));
      await tester.pump(const Duration(seconds: 8));
      expect(find.text('2 / $total'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous move'));
      await tester.pump(const Duration(seconds: 8));
      expect(find.text('1 / $total'), findsOneWidget);

      // Next faster than the animation: no step is lost.
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.byTooltip('Next move'));
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(find.text('11 / $total'), findsOneWidget);

      // At 4× it plays by itself to the end and stops there.
      await tester.tap(find.byTooltip('Speed'));
      await tester.tap(find.byTooltip('Speed'));
      await tester.tap(find.byTooltip('Play'));
      for (var i = 0; i < 6000 && find.text('$total / $total').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('$total / $total'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(find.byTooltip('Play'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('no moves left: no replay', () {
    final replay = load('dama');
    expect(ReplayTrack.from(MatchReplay(match: replay.match, events: const [], finalGame: replay.finalGame)), isNull);
  });

  testWidgets('history opens on matches against people; filters are asked of the server', (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(app(const Scaffold(body: HistoryScreen()), overrides: [matchHistoryRepositoryProvider.overrideWithValue(repository)]));
    await tester.pumpAndSettle();
    expect(repository.asked.single.toQuery(), {'players': 'human'});
    await tester.tap(find.text('Dama'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Won'));
    await tester.pumpAndSettle();
    expect(repository.asked.last.toQuery(), {'players': 'human', 'game': 'DAMA', 'result': 'won'});
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(repository.asked.last.toQuery(), {'game': 'DAMA', 'result': 'won'});
    expect(find.text('No matches for this filter'), findsOneWidget);
  });
}
