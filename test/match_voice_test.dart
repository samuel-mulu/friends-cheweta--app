import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/match/application/match_voice_controller.dart';
import 'package:friends_game_app/features/match/application/voice_room.dart';
import 'package:friends_game_app/features/match/presentation/widgets/voice_controls.dart';

import 'support/fake_socket.dart';

class FakeVoiceRoom implements VoiceRoom {
  final speakers$ = StreamController<Set<String>>.broadcast();
  final ended$ = StreamController<void>.broadcast();
  String? url;
  bool? mic;
  bool refuseMic = false;
  Set<String> muted = const {};
  bool allMuted = false;
  bool disposed = false;

  @override
  Future<void> connect(String url, String token) async => this.url = url;
  @override
  Future<void> setMicrophone(bool on) async {
    if (refuseMic) throw StateError('permission denied');
    mic = on;
  }

  @override
  void setMuted({required Set<String> muted, required bool all}) {
    this.muted = muted;
    allMuted = all;
  }

  @override
  Stream<Set<String>> get speakers => speakers$.stream;
  @override
  Stream<void> get ended => ended$.stream;
  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  late FakeSocket socket;
  late FakeVoiceRoom room;
  late ProviderContainer container;
  var ticket = <String, dynamic>{
    'ok': true,
    'data': {'url': 'wss://voice.test', 'token': 't', 'room': 'match-m1', 'canSpeak': true},
  };

  setUp(() {
    room = FakeVoiceRoom();
    socket = FakeSocket()..reply = (event, _) => event == 'voice:ticket' ? ticket : {'ok': true};
    container = ProviderContainer(overrides: [
      gameSocketServiceProvider.overrideWithValue(socket),
      authControllerProvider.overrideWith(SignedInAs.new),
      voiceRoomFactoryProvider.overrideWithValue(() => room),
    ]);
  });
  tearDown(() => container.dispose());

  MatchVoiceController voice() => container.read(matchVoiceProvider.notifier);
  MatchVoiceState state() => container.read(matchVoiceProvider);

  test('joins listening only; mic, mute one and mute everyone work; leaving closes the room', () async {
    await voice().attach('m1');
    expect(state().status, VoiceStatus.live);
    expect(room.url, 'wss://voice.test');
    expect(state().micOn, isFalse);
    expect(room.mic, isNull); // nothing sent until the player taps the mic

    await voice().toggleMic();
    expect(room.mic, isTrue);
    expect(state().micOn, isTrue);

    voice().toggleMute('p2');
    expect(room.muted, {'p2'});
    expect(state().hears('p2'), isFalse);
    voice().toggleMute('p2');
    expect(state().hears('p2'), isTrue);

    voice().toggleMuteAll();
    expect(room.allMuted, isTrue);
    expect(state().hears('p3'), isFalse);

    room.speakers$.add({'p2'});
    await flush();
    expect(state().speaking, {'p2'});

    await voice().detach('m1');
    expect(room.disposed, isTrue);
    expect(state().available, isFalse);
  });

  test('no voice for this match (admin off, not set up, practice): nothing shows, the game goes on', () async {
    ticket = {'ok': false, 'code': 'VOICE_OFF'};
    await voice().attach('m1');
    expect(state().available, isFalse);
    expect(room.url, isNull);
    ticket = {
      'ok': true,
      'data': {'url': 'wss://voice.test', 'token': 't', 'room': 'match-m1', 'canSpeak': true},
    };
  });

  test('a refused microphone explains how to allow it; a lost room offers a retry', () async {
    await voice().attach('m1');
    room.refuseMic = true;
    await voice().toggleMic();
    expect(state().micOn, isFalse);
    expect(state().error, contains('Allow the microphone'));

    room.ended$.add(null);
    await flush();
    expect(state().status, VoiceStatus.failed);
  });

  testWidgets('top-bar pill and seat marks: tap my mark to talk, tap theirs to mute', (tester) async {
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Column(children: [
            VoicePill(),
            PlayerVoice(userId: 'me', isMe: true),
            PlayerVoice(userId: 'p2', isMe: false),
          ]),
        ),
      ),
    ));
    expect(find.byType(Icon), findsNothing); // no voice yet: nothing shows

    await voice().attach('m1');
    await tester.pump();
    expect(find.byTooltip('Talk: turn your mic on'), findsOneWidget);
    expect(find.byTooltip('Mute everyone'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Tap to mute this player'));
    await tester.pump();
    expect(state().hears('p2'), isFalse);
    expect(find.bySemanticsLabel('Muted. Tap to hear this player'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Your mic is off. Tap to talk'));
    await tester.pump();
    expect(room.mic, isTrue);
    expect(find.byTooltip('Turn your mic off'), findsOneWidget);
  });
}
