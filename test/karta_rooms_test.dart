import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/game_hub/domain/game_mode.dart';
import 'package:friends_game_app/features/karta/application/karta_table_controller.dart';
import 'package:friends_game_app/features/karta/domain/karta_table.dart';
import 'package:friends_game_app/features/karta/presentation/screens/karta_table_screen.dart';
import 'package:friends_game_app/features/live_lobby/presentation/controllers/live_lobby_controller.dart';
import 'support/fake_socket.dart';

final _players = [
  {'userId': 'a', 'fullName': 'Abebe Kebede'},
  {'userId': 'b', 'fullName': 'Bethlehem Alemu'},
  {'userId': 'c', 'fullName': 'Chala Tesfaye'},
  {'userId': 'd', 'fullName': 'Dawit Gebremariam'},
];

Map<String, dynamic> _json({
  String status = 'BETWEEN',
  List<String> queue = const ['b', 'c', 'd'],
  String hostId = 'a',
  bool practice = false,
}) =>
    {
      'id': 't1',
      'gameModeId': 'karta-room',
      'stakeMinor': '5000',
      'maxSeats': 4,
      'freeSeats': 4 - 1 - queue.length,
      'status': status,
      'starterId': 'a',
      'receiverId': null,
      'queue': queue,
      'round': status == 'OPEN' ? 0 : 2,
      'matchId': null,
      'hostId': hostId,
      'practice': practice,
      'players': _players.where((p) => p['userId'] == 'a' || queue.contains(p['userId'])).toList(),
    };

KartaTable _table({String status = 'BETWEEN', List<String> queue = const ['b', 'c', 'd'], bool practice = false}) =>
    KartaTable.fromJson(_json(status: status, queue: queue, practice: practice));

KartaSideStake _stake(String status, {String backer = 'c', String backed = 'b', String? taker, String? winner}) => KartaSideStake.fromJson({
      'id': 's-$backer',
      'round': 3,
      'starterId': 'a',
      'receiverId': 'b',
      'backerId': backer,
      'backedId': backed,
      'takerId': taker,
      'amountMinor': '5000',
      'status': status,
      'winnerId': winner,
    });

Future<void> _show(WidgetTester tester, Widget child) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 800);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(theme: AppTheme.dark(), home: Scaffold(body: child)));
}

void main() {
  group('room model', () {
    test('BETWEEN: the next pair is the dealer and the first in line', () {
      final table = _table();
      expect(table.isBetween, isTrue);
      expect(table.nextReceiverId, 'b');
      expect(table.inNextRound('a'), isTrue);
      expect(table.inNextRound('b'), isTrue);
      expect(table.inNextRound('c'), isFalse);
      expect(table.stakesOpen, isTrue);
    });

    test('OPEN: only the host starts, and only once someone joined', () {
      expect(_table(status: 'OPEN', queue: const ['b']).canStart('a'), isTrue);
      expect(_table(status: 'OPEN', queue: const ['b']).canStart('b'), isFalse);
      expect(_table(status: 'OPEN', queue: const []).canStart('a'), isFalse);
      expect(_table(status: 'OPEN').stakesOpen, isFalse);
    });

    test('practice rooms have no stake calls or side stakes', () {
      final table = _table(practice: true);
      expect(table.canCall('a'), isFalse);
      expect(table.stakesOpen, isFalse);
    });

    test('side stake results: the side that backed the winner takes the other side’s amount', () {
      final settled = _stake('SETTLED', taker: 'd', winner: 'b');
      expect(settled.opposedId, 'a');
      expect(settled.resultFor('c'), 5000);
      expect(settled.resultFor('d'), -5000);
      expect(settled.resultFor('a'), 0);
      final offer = _stake('OFFERED');
      expect(offer.canTake('d'), isTrue);
      expect(offer.canTake('a'), isTrue);
      expect(offer.canTake('b'), isFalse, reason: 'the backed player cannot bet against themself');
      expect(offer.canTake('c'), isFalse);
    });
  });

  group('open room panel', () {
    testWidgets('the host starts once someone joined', (tester) async {
      var started = 0;
      await _show(
        tester,
        OpenRoomPanel(table: _table(status: 'OPEN', queue: const ['b']), me: 'a', busy: false, onStart: () => started++, onLeave: () {}),
      );
      expect(find.text('Waiting for players · 2/4'), findsOneWidget);
      await tester.tap(find.text('Start'));
      expect(started, 1);
    });

    testWidgets('the host alone cannot start yet', (tester) async {
      await _show(tester, OpenRoomPanel(table: _table(status: 'OPEN', queue: const []), me: 'a', busy: false, onStart: () {}, onLeave: () {}));
      final button = tester.widget<ButtonStyleButton>(find.ancestor(of: find.text('Start'), matching: find.bySubtype<ButtonStyleButton>()));
      expect(button.onPressed, isNull);
    });

    testWidgets('a guest waits for the host', (tester) async {
      await _show(tester, OpenRoomPanel(table: _table(status: 'OPEN', queue: const ['b']), me: 'b', busy: false, onStart: () {}, onLeave: () {}));
      expect(find.text('Start'), findsNothing);
      expect(find.textContaining('Waiting for Abebe Kebede to start'), findsOneWidget);
      expect(find.text('Leave the room'), findsOneWidget);
    });
  });

  group('side stakes panel', () {
    Future<(List<String>, List<String>, List<int>)> show(WidgetTester tester, String me, List<KartaSideStake> stakes) async {
      final taken = <String>[], withdrawn = <String>[], offers = <int>[];
      await _show(
        tester,
        SideStakesPanel(
          table: _table(),
          me: me,
          stakes: stakes,
          stakesRound: 3,
          busy: false,
          onOffer: () => offers.add(1),
          onTake: (s) => taken.add(s.id),
          onWithdraw: (s) => withdrawn.add(s.id),
        ),
      );
      return (taken, withdrawn, offers);
    }

    testWidgets('anyone on the other side can match an offer', (tester) async {
      final (taken, _, offers) = await show(tester, 'd', [_stake('OFFERED')]);
      expect(find.text('Stakes on Abebe vs Bethlehem'), findsOneWidget);
      expect(find.text('Chala backs Bethlehem · 50 ETB'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Match on Abebe'));
      expect(taken, ['s-c']);
      await tester.tap(find.text('Offer a stake'));
      expect(offers, [1]);
    });

    testWidgets('the offerer withdraws; the backed player cannot match', (tester) async {
      final (_, withdrawn, _) = await show(tester, 'c', [_stake('OFFERED')]);
      await tester.tap(find.text('Withdraw'));
      expect(withdrawn, ['s-c']);
      await show(tester, 'b', [_stake('OFFERED')]);
      expect(find.textContaining('Match'), findsNothing);
    });

    testWidgets('my result shows after the round', (tester) async {
      await show(tester, 'd', [_stake('SETTLED', taker: 'd', winner: 'b')]);
      expect(find.text('Your side stakes: −50 ETB'), findsOneWidget);
      expect(find.text('you lost 50 ETB'), findsOneWidget);
    });
  });

  group('table controller', () {
    late FakeSocket socket;
    late ProviderContainer container;
    setUp(() {
      socket = FakeSocket();
      container = ProviderContainer(overrides: [gameSocketServiceProvider.overrideWithValue(socket)]);
      container.read(kartaTableControllerProvider);
    });
    tearDown(() => container.dispose());

    test('create sends the stake and seats, and opens the new room', () async {
      socket.reply = (event, payload) => {'ok': true, 'data': _json(status: 'OPEN', queue: const [])};
      expect(await container.read(kartaTableControllerProvider.notifier).create(stakeMinor: 5000, maxSeats: 3), isTrue);
      expect(socket.lastPayload['karta:table:create'], {'stakeMinor': 5000, 'maxSeats': 3});
      expect(container.read(kartaTableControllerProvider).table?.isOpen, isTrue);
    });

    test('offer, match and withdraw side stakes; the ack brings the list', () async {
      socket.reply = (event, payload) => {'ok': true, 'data': _json()};
      await container.read(kartaTableControllerProvider.notifier).start();
      expect(socket.sent, contains('karta:table:start'));

      socket.reply = (event, payload) => {
            'ok': true,
            'data': {
              'tableId': 't1',
              'round': 3,
              'stakes': [
                {'id': 's-c', 'round': 3, 'starterId': 'a', 'receiverId': 'b', 'backerId': 'c', 'backedId': 'b', 'amountMinor': '5000', 'status': 'OFFERED'},
              ],
            },
          };
      final controller = container.read(kartaTableControllerProvider.notifier);
      expect(await controller.offerStake('b', 5000), isTrue);
      expect(socket.lastPayload['karta:table:bet'], {'backedId': 'b', 'amountMinor': 5000});
      expect(container.read(kartaTableControllerProvider).stakes.single.backedId, 'b');
      expect(container.read(kartaTableControllerProvider).stakesRound, 3);
      await controller.takeStake('s-c');
      expect(socket.lastPayload['karta:table:bet_take'], {'stakeId': 's-c'});
      await controller.withdrawStake('s-c');
      expect(socket.lastPayload['karta:table:bet_withdraw'], {'stakeId': 's-c'});
    });

    test('server events replace the stakes of the table', () async {
      socket.reply = (event, payload) => {'ok': true, 'data': _json()};
      await container.read(kartaTableControllerProvider.notifier).start();
      socket.push('karta:table:stakes', {
        'tableId': 't1',
        'round': 3,
        'stakes': [
          {'id': 's-d', 'round': 3, 'starterId': 'a', 'receiverId': 'b', 'backerId': 'd', 'backedId': 'a', 'amountMinor': '1000', 'status': 'MATCHED', 'takerId': 'c'},
        ],
      });
      await Future<void>.delayed(Duration.zero);
      expect(container.read(kartaTableControllerProvider).stakes.single.isMatched, isTrue);
    });
  });

  group('Karta lobby: live rooms', () {
    GameMode mode(String id, String rules) => GameMode(
          id: id,
          gameId: 'karta',
          code: id,
          name: id,
          playerCount: 2,
          stakeAmountMinor: 5000,
          platformFeeBps: 0,
          turnDurationSeconds: 30,
          rulesVersion: rules,
          enabled: true,
        );

    late FakeSocket socket;
    late ProviderContainer container;
    setUp(() {
      socket = FakeSocket();
      socket.reply = (event, payload) => event == 'lobby:join_game'
          ? {
              'ok': true,
              'data': {
                'gameModeId': 'k1',
                'myState': 'ONLINE',
                'players': const [],
                'stakes': [
                  {'id': 'k1', 'gameId': 'karta', 'code': 'K1', 'name': 'k1', 'playerCount': 2, 'stakeAmountMinor': '5000', 'platformFeeBps': 0, 'turnDurationSeconds': 30, 'rulesVersion': 'KARTA_LATLAT_V1', 'enabled': true},
                ],
                // A room at another stake, on the hidden room mode.
                'tables': [_json(status: 'OPEN', queue: const ['b'])..['gameModeId'] = 'karta-room'],
              },
            }
          : {'ok': true};
      container = ProviderContainer(overrides: [
        gameSocketServiceProvider.overrideWithValue(socket),
        authControllerProvider.overrideWith(SignedInAs.new),
      ]);
    });
    tearDown(() => container.dispose());

    LiveLobbyState state() => container.read(liveLobbyControllerProvider);

    test('every live room shows, whatever its stake', () async {
      await container.read(liveLobbyControllerProvider.notifier).open('KARTA', stakes: [mode('k1', 'KARTA_LATLAT_V1')]);
      expect(state().stakes.map((s) => s.id), ['k1']);
      expect(state().tablesHere.map((t) => t.id), ['t1']);
    });

    test('rooms on the hidden room mode arrive, update and close by event', () async {
      await container.read(liveLobbyControllerProvider.notifier).open('KARTA', stakes: [mode('k1', 'KARTA_LATLAT_V1')]);
      socket.push('lobby:table', {'gameId': 'karta', 'gameModeId': 'karta-room', 'table': {..._json(status: 'OPEN', queue: const []), 'id': 't2'}});
      await flush();
      expect(state().tablesHere.map((t) => t.id), containsAll(['t1', 't2']));

      socket.push('lobby:table', {'gameId': 'karta', 'gameModeId': 'karta-room', 'table': {'id': 't2', 'status': 'CLOSED'}});
      await flush();
      expect(state().tablesHere.map((t) => t.id), ['t1']);

      // Another game's rooms are ignored.
      socket.push('lobby:table', {'gameId': 'ludo', 'gameModeId': 'x', 'table': {..._json(), 'id': 't9'}});
      await flush();
      expect(state().tablesHere.map((t) => t.id), ['t1']);
    });
  });

  group('stake call', () {
    /// A deals, B chooses next; C and D wait. B called 100 ETB: A is in, C not yet, D out.
    KartaTable calling({String status = 'BETWEEN', List<String> bench = const []}) => KartaTable.fromJson({
          ..._json(status: status, queue: const ['b', 'c', 'd']),
          'players': _players,
          'bench': bench,
          'call': {
            'amountMinor': '10000',
            'byUserId': 'b',
            'answers': {'a': 'IN', 'd': 'OUT'},
            'endsAt': DateTime.now().add(const Duration(seconds: 15)).millisecondsSinceEpoch,
          },
        });

    test('the model reads the call, answers, and who must answer', () {
      final table = calling();
      expect(table.call?.amountMinor, 10000);
      expect(table.call?.answerOf('a'), isTrue);
      expect(table.call?.answerOf('b'), isTrue, reason: 'the caller is in');
      expect(table.call?.answerOf('c'), isNull);
      expect(table.call?.answerOf('d'), isFalse);
      expect(table.mustAnswer('c'), isTrue);
      expect(table.mustAnswer('b'), isFalse);
      expect(table.canCall('c'), isFalse, reason: 'one call at a time');
    });

    test('sitting out: who may, and the result of a call', () {
      final table = KartaTable.fromJson({
        ..._json(queue: const ['b', 'c']),
        'bench': ['d'],
        'players': _players,
        'lastCall': {'amountMinor': '10000', 'byUserId': 'b', 'passed': true, 'inIds': ['a', 'b', 'c'], 'outIds': ['d']},
      });
      expect(table.roleOf('d'), KartaSeatRole.sittingOut);
      expect(table.canCall('d'), isFalse);
      expect(table.canSitOut('c'), isTrue);
      expect(table.canSitOut('d'), isFalse);
      expect(table.lastCall?.passed, isTrue);
      final two = KartaTable.fromJson({..._json(queue: const ['b']), 'bench': ['c', 'd'], 'players': _players});
      expect(two.canSitOut('b'), isFalse, reason: 'two must stay in');
    });

    Future<List<bool>> showStrip(WidgetTester tester, KartaTable table, String me, {List<String>? actions}) async {
      final answers = <bool>[];
      await _show(
        tester,
        TableStrip(
          table: table,
          me: me,
          busy: false,
          onCall: () => actions?.add('call'),
          onCallAnswer: answers.add,
          onSitOut: () => actions?.add('out'),
          onSitIn: () => actions?.add('in'),
        ),
      );
      return answers;
    }

    testWidgets('someone who has not answered sees In and Out', (tester) async {
      final answers = await showStrip(tester, calling(), 'c');
      expect(find.text('Bethlehem calls 100 ETB ↑'), findsOneWidget);
      expect(find.textContaining('Are you in from the next round?'), findsOneWidget);
      await tester.tap(find.text("I'm in · 100 ETB"));
      await tester.tap(find.text('Out'));
      expect(answers, [true, false]);
      expect(find.text('Sit out'), findsNothing, reason: 'answer the call instead');
      expect(tester.takeException(), isNull);
    });

    testWidgets('the caller sees how many answered; someone Out can change their mind', (tester) async {
      await showStrip(tester, calling(), 'b');
      expect(find.text('You call 100 ETB ↑'), findsOneWidget);
      expect(find.textContaining('2 of 3 answered'), findsOneWidget);
      expect(find.text('Out'), findsNothing);

      final answers = await showStrip(tester, calling(), 'd');
      expect(find.textContaining("You're out"), findsOneWidget);
      await tester.tap(find.text("I'm in · 100 ETB"));
      expect(answers, [true]);
    });

    testWidgets('a call during a round is decided after it', (tester) async {
      await showStrip(tester, calling(status: 'PLAYING'), 'c');
      expect(find.textContaining('Decided after this round'), findsOneWidget);
    });

    testWidgets('every seat shows its room result, in view; a tap explains it', (tester) async {
      final table = KartaTable.fromJson({
        ..._json(status: 'PLAYING', queue: const ['c', 'd']),
        'receiverId': 'b',
        'stakeMinor': '50000',
        'players': _players,
        'results': {
          'a': {'netMinor': '90000', 'sideMinor': '0', 'won': 2, 'lost': 0},
          'b': {'netMinor': '-59050', 'sideMinor': '-9050', 'won': 0, 'lost': 1},
        },
      });
      await showStrip(tester, table, 'c');
      expect(find.text('+900'), findsOneWidget);
      expect(find.text('−590.50'), findsOneWidget);
      expect(find.text('0'), findsNWidgets(2)); // nothing played yet
      expect(tester.getRect(find.text('Dawit')).right, lessThan(400)); // the last seat too

      await tester.tap(find.text('−590.50'));
      await tester.pumpAndSettle();
      expect(find.text('−500'), findsOneWidget);
      expect(find.text('−90.50'), findsOneWidget);
      expect(find.textContaining('Wallets are never shown'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the winner line says what they gained; an older server shows no results', (tester) async {
      Map<String, dynamic> last(Object? won) => {
            ..._json(),
            'last': {'round': 2, 'winnerId': 'a', 'loserId': 'b', 'payoutMinor': '95000', 'wonMinor': won},
          };
      await showStrip(tester, KartaTable.fromJson(last('45000')), 'c');
      expect(find.text('Abebe Kebede won round 2 · +450 ETB'), findsOneWidget);
      expect(find.byType(RoomResultText), findsNothing);
    });

    testWidgets('call button, sit out and back in', (tester) async {
      final actions = <String>[];
      await showStrip(tester, _table(), 'c', actions: actions);
      await tester.tap(find.byTooltip('Call a new stake'));
      await tester.tap(find.text('Sit out'));

      final sitting = KartaTable.fromJson({..._json(queue: const ['b', 'c']), 'bench': ['d'], 'players': _players});
      await showStrip(tester, sitting, 'd', actions: actions);
      expect(find.text('SITTING OUT'), findsOneWidget);
      expect(find.byTooltip('Call a new stake'), findsNothing);
      await tester.tap(find.text("I'm in · 50 ETB"));
      expect(actions, ['call', 'out', 'in']);
    });

    testWidgets('the result line says who sits out, or that it did not pass', (tester) async {
      final passed = KartaTable.fromJson({
        ..._json(queue: const ['b', 'c']),
        'stakeMinor': '10000',
        'bench': ['d'],
        'players': _players,
        'lastCall': {'amountMinor': '10000', 'byUserId': 'b', 'passed': true, 'inIds': ['a', 'b', 'c'], 'outIds': ['d']},
      });
      await showStrip(tester, passed, 'a');
      expect(find.text('Stake is now 100 ETB · Dawit sits out'), findsOneWidget);

      final failed = KartaTable.fromJson({
        ..._json(),
        'players': _players,
        'lastCall': {'amountMinor': '10000', 'byUserId': 'b', 'passed': false, 'inIds': ['b'], 'outIds': ['a', 'c', 'd']},
      });
      await showStrip(tester, failed, 'a');
      expect(find.text("The call for 100 ETB didn't pass · the stake stays 50 ETB"), findsOneWidget);
    });

    test('the controller sends call, answers, sit out and sit in', () async {
      final socket = FakeSocket()..reply = (event, payload) => {'ok': true, 'data': _json()};
      final container = ProviderContainer(overrides: [gameSocketServiceProvider.overrideWithValue(socket)]);
      addTearDown(container.dispose);
      final controller = container.read(kartaTableControllerProvider.notifier);
      await controller.callStake(10000);
      await controller.answerCall(false);
      await controller.sitOut();
      await controller.sitIn();
      expect(socket.lastPayload['karta:table:call'], {'amountMinor': 10000});
      expect(socket.lastPayload['karta:table:call_answer'], {'answer': 'OUT'});
      expect(socket.sent, containsAll(['karta:table:sit_out', 'karta:table:sit_in']));
    });
  });
}
