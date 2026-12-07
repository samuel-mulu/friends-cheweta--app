import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/features/match/application/practice_launcher.dart';
import 'support/fake_socket.dart';

void main() {
  late FakeSocket socket;
  late ProviderContainer container;

  setUp(() {
    socket = FakeSocket();
    container = ProviderContainer(overrides: [gameSocketServiceProvider.overrideWithValue(socket)]);
  });
  tearDown(() => container.dispose());

  test('starting practice returns the match and remembers the level for "Play again"', () async {
    socket.reply = (event, payload) => event == 'practice:start' && payload['level'] == 'HARD'
        ? {'ok': true, 'data': {'matchId': 'pm-1', 'level': 'HARD'}}
        : {'ok': false};

    expect((await container.read(practiceLauncherProvider).start(PracticeLevel.hard)).matchId, 'pm-1');
    expect(container.read(lastPracticeLevelProvider), PracticeLevel.hard);
  });

  test('Karta 1v1 practice opens the match', () async {
    Map<String, dynamic>? sent;
    socket.reply = (event, payload) {
      sent = payload;
      return {'ok': true, 'data': {'matchId': 'km-1', 'gameCode': 'KARTA'}};
    };
    final started = await container.read(practiceLauncherProvider).start(PracticeLevel.normal, gameCode: GameCodes.karta);
    expect(sent?['game'], 'KARTA');
    expect(sent?.containsKey('players'), isFalse);
    expect(started, (matchId: 'km-1', gameCode: 'KARTA', tableId: null));
  });

  test('Karta practice with 4 players opens a practice room', () async {
    Map<String, dynamic>? sent;
    socket.reply = (event, payload) {
      sent = payload;
      return {'ok': true, 'data': {'matchId': null, 'tableId': 't-1', 'gameCode': 'KARTA'}};
    };
    final started = await container.read(practiceLauncherProvider).start(PracticeLevel.easy, gameCode: GameCodes.karta, players: 4);
    expect(sent?['players'], 4);
    expect(sent?.containsKey('tokensToWin'), isFalse);
    expect(started.tableId, 't-1');
    expect(started.matchId, '');
  });

  test('a Karta table seat blocks practice with a clear message', () async {
    socket.reply = (_, __) => {'ok': false, 'code': 'TABLE_ALREADY_SEATED', 'message': 'x'};
    expect(
      () => container.read(practiceLauncherProvider).start(PracticeLevel.easy, gameCode: GameCodes.karta),
      throwsA(isA<PracticeStartException>().having((e) => e.message, 'message', 'Leave your Karta table first.')),
    );
  });

  test('a paid match in progress gives a clear message', () async {
    socket.reply = (_, __) => {'ok': false, 'code': 'LOBBY_ACTIVE_MATCH', 'message': 'x'};
    expect(
      () => container.read(practiceLauncherProvider).start(PracticeLevel.easy),
      throwsA(isA<PracticeStartException>().having((e) => e.message, 'message', 'Finish your current match first.')),
    );
  });
}
