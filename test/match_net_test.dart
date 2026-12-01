import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/match/application/match_net_controller.dart';
import 'package:friends_game_app/features/match/presentation/widgets/signal_bars.dart';

import 'support/fake_socket.dart';

void main() {
  late FakeSocket socket;
  late ProviderContainer container;
  final pings = <Map<String, dynamic>>[];

  setUp(() {
    pings.clear();
    socket = FakeSocket()
      ..reply = (event, payload) {
        if (event == 'net:ping') pings.add(payload);
        if (event == 'net:state') {
          return {
            'ok': true,
            'data': {
              'matchId': 'm1',
              'players': [
                {'userId': 'opponent', 'bars': 3, 'online': true},
                {'userId': 'me', 'bars': 1, 'online': true}, // mine is measured here, not taken from the server
              ],
            },
          };
        }
        return {'ok': true};
      };
    container = ProviderContainer(overrides: [
      gameSocketServiceProvider.overrideWithValue(socket),
      authControllerProvider.overrideWith(SignedInAs.new),
    ]);
  });
  tearDown(() => container.dispose());

  test('bars from a round trip', () {
    expect([90, 150, 200, 300, 500, 600, 900].map(netBars), [4, 4, 3, 3, 2, 2, 1]);
  });

  test('measures my bars, loads everyone\'s, follows changes and drops; stops on detach', () async {
    final net = container.read(matchNetProvider.notifier);
    net.attach('m1');
    await flush();
    await flush();

    final players = container.read(matchNetProvider);
    expect(players['opponent'], const NetSignal(bars: 3, online: true));
    // A local ack is instant: mine is full.
    expect(players['me'], const NetSignal(bars: 4, online: true));
    expect(pings.first, {'matchId': 'm1'}); // nothing measured yet on the first ping

    socket.push('match:net', {
      'matchId': 'm1',
      'players': [
        {'userId': 'opponent', 'bars': 0, 'online': false},
      ],
    });
    await flush();
    expect(container.read(matchNetProvider)['opponent'], NetSignal.offline);

    // Another match's news is ignored.
    socket.push('match:net', {
      'matchId': 'other',
      'players': [
        {'userId': 'opponent', 'bars': 4, 'online': true},
      ],
    });
    await flush();
    expect(container.read(matchNetProvider)['opponent'], NetSignal.offline);

    // My socket dropped: I show offline at once.
    socket.statuses$.add(GameSocketStatus.disconnected);
    await flush();
    expect(container.read(matchNetProvider)['me'], NetSignal.offline);

    net.detach('m1');
    expect(container.read(matchNetProvider), isEmpty);
  });

  testWidgets('bars: green when good, offline all dim, nothing for an unknown player', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Row(children: [
        SignalBars(signal: NetSignal(bars: 4, online: true)),
        SignalBars(signal: NetSignal.offline),
      ]),
    ));
    expect(find.bySemanticsLabel('Connection strong'), findsOneWidget);
    expect(find.bySemanticsLabel('Offline'), findsOneWidget);

    await tester.pumpWidget(ProviderScope(
      overrides: [gameSocketServiceProvider.overrideWithValue(socket), authControllerProvider.overrideWith(SignedInAs.new)],
      child: const MaterialApp(home: PlayerSignal(userId: 'bot')),
    ));
    expect(find.byType(SignalBars), findsNothing);
  });
}
