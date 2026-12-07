import 'dart:async';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/audio/game_sound_service.dart';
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

/// Game sounds that finish loading when the test says so.
class FakeSounds extends GameSoundService {
  FakeSounds() : super(null);
  Completer<void> loaded = Completer<void>()..complete();

  @override
  Future<void> whenLoaded() => loaded.future;
}

void main() {
  late FakeSocket socket;
  late FakeVoiceRoom room;
  late ProviderContainer container;
  late FakeSounds sounds;
  var ticket = <String, dynamic>{
    'ok': true,
    'data': {'url': 'wss://voice.test', 'token': 't', 'room': 'match-m1', 'canSpeak': true},
  };

  setUp(() {
    sounds = FakeSounds();
    room = FakeVoiceRoom();
    socket = FakeSocket()..reply = (event, _) => event == 'voice:ticket' ? ticket : {'ok': true};
    container = ProviderContainer(overrides: [
      gameSocketServiceProvider.overrideWithValue(socket),
      authControllerProvider.overrideWith(SignedInAs.new),
      voiceRoomFactoryProvider.overrideWithValue(() => room),
      gameSoundServiceProvider.overrideWithValue(sounds),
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

  test('asked before the server joined us to the match: it asks again and connects', () async {
    var asks = 0;
    socket.reply = (event, _) {
      if (event != 'voice:ticket') return {'ok': true};
      asks++;
      return asks == 1 ? {'ok': false, 'code': 'PLAYER_NOT_IN_MATCH'} : ticket;
    };
    await voice().attach('m1');
    expect(asks, 2);
    expect(state().status, VoiceStatus.live);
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

  test('voice starts only after the game sounds loaded (they would switch voice to the earpiece)', () async {
    sounds.loaded = Completer<void>();
    final joining = voice().attach('m1');
    await flush();
    await flush();
    expect(room.url, isNull, reason: 'waits while the game sounds load');
    sounds.loaded.complete();
    await joining;
    expect(room.url, 'wss://voice.test');
    expect(state().status, VoiceStatus.live);
  });

  test('sounds that never finish loading delay voice by at most a few seconds', () {
    fakeAsync((async) {
      sounds.loaded = Completer<void>(); // never completes
      voice().attach('m1');
      async.flushMicrotasks();
      expect(room.url, isNull);
      async.elapse(MatchVoiceController.soundsWait);
      async.flushMicrotasks();
      expect(room.url, 'wss://voice.test');
    });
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
