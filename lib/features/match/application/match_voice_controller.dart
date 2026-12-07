import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/audio/game_sound_service.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/features/match/application/voice_room.dart';
import 'package:friends_game_app/l10n/l10n.dart';

enum VoiceStatus {
  /// No voice here (admin turned it off, not set up, practice): nothing shows.
  off,
  connecting,
  live,

  /// Voice exists but the connection failed; the controls let you retry.
  failed,
}

/// Live voice in the match on screen.
class MatchVoiceState {
  const MatchVoiceState({
    this.status = VoiceStatus.off,
    this.canSpeak = false,
    this.micOn = false,
    this.allMuted = false,
    this.muted = const {},
    this.speaking = const {},
    this.error,
  });

  final VoiceStatus status;

  /// False for a Karta table watcher (listens only).
  final bool canSpeak;
  final bool micOn;

  /// I hear nobody.
  final bool allMuted;

  /// Players I chose not to hear.
  final Set<String> muted;

  /// Who is talking right now (user ids, me included).
  final Set<String> speaking;

  /// Something to tell the player once (e.g. the microphone was refused).
  final String? error;

  bool get available => status != VoiceStatus.off;

  bool hears(String userId) => !allMuted && !muted.contains(userId);

  MatchVoiceState copyWith({
    VoiceStatus? status,
    bool? canSpeak,
    bool? micOn,
    bool? allMuted,
    Set<String>? muted,
    Set<String>? speaking,
    String? error,
    bool clearError = false,
  }) =>
      MatchVoiceState(
        status: status ?? this.status,
        canSpeak: canSpeak ?? this.canSpeak,
        micOn: micOn ?? this.micOn,
        allMuted: allMuted ?? this.allMuted,
        muted: muted ?? this.muted,
        speaking: speaking ?? this.speaking,
        error: clearError ? null : error ?? this.error,
      );
}

/// Joins the match's voice room when the match screen opens: listening only,
/// the mic stays off until the player taps it. Mute all and per-player mute
/// only change what this phone hears. Leaves when the screen closes.
class MatchVoiceController extends Notifier<MatchVoiceState> {
  String? _matchId;
  VoiceRoom? _room;
  StreamSubscription<Set<String>>? _speakers;
  StreamSubscription<void>? _ended;

  @override
  MatchVoiceState build() {
    ref.onDispose(() => unawaited(_close()));
    return const MatchVoiceState();
  }

  /// The match screen opened.
  Future<void> attach(String matchId) async {
    if (_matchId == matchId) return;
    await _close();
    _matchId = matchId;
    state = const MatchVoiceState();
    await _join(matchId);
  }

  /// The match screen closed.
  Future<void> detach(String matchId) async {
    if (_matchId != matchId) return;
    _matchId = null;
    await _close();
    state = const MatchVoiceState();
  }

  /// Try again after a failed connection.
  Future<void> retry() async {
    final matchId = _matchId;
    if (matchId == null || state.status != VoiceStatus.failed) return;
    await _close();
    await _join(matchId);
  }

  /// Tries for the ticket: the screen asks as it opens, often before the
  /// server has put this socket in the match room, so "not in the match"
  /// (or no answer) is asked again a few times.
  static const _ticketTries = 6;

  /// Longest voice waits for the game sounds to finish loading.
  static const soundsWait = Duration(seconds: 5);
  static const _ticketRetry = Duration(milliseconds: 1500);

  Future<void> _join(String matchId) async {
    Map<String, dynamic>? ack;
    for (var attempt = 1; attempt <= _ticketTries; attempt++) {
      try {
        ack = await ref.read(gameSocketServiceProvider).emitWithAck('voice:ticket', {'matchId': matchId});
      } catch (_) {
        ack = const {'ok': false, 'code': 'NO_ANSWER'};
      }
      if (_matchId != matchId) return;
      final code = ack['code']?.toString();
      final early = code == 'PLAYER_NOT_IN_MATCH' || code == 'NO_ANSWER';
      if (ack['ok'] == true || !early || attempt == _ticketTries) break;
      await Future<void>.delayed(_ticketRetry);
      if (_matchId != matchId) return;
    }
    final data = ack?['data'];
    if (ack?['ok'] != true || data is! Map) {
      // Why voice is off here (debug builds): VOICE_OFF, VOICE_NOT_CONFIGURED, …
      debugPrint('voice: off for match $matchId (${ack?['code']}: ${ack?['message']})');
      return;
    }
    final url = data['url']?.toString();
    final token = data['token']?.toString();
    if (url == null || token == null) return;

    state = state.copyWith(status: VoiceStatus.connecting, canSpeak: data['canSpeak'] == true);
    // Game sounds set the phone to normal mode and the speaker off when they
    // load: let them finish first, so they never undo voice's loudspeaker.
    await ref.read(gameSoundServiceProvider).whenLoaded().timeout(soundsWait, onTimeout: () {});
    if (_matchId != matchId) return;
    final room = ref.read(voiceRoomFactoryProvider)();
    _room = room;
    _speakers = room.speakers.listen((ids) => state = state.copyWith(speaking: ids));
    _ended = room.ended.listen((_) {
      if (_room == room) state = state.copyWith(status: VoiceStatus.failed, micOn: false, speaking: const {});
    });
    try {
      await room.connect(url, token);
      if (_room != room) return;
      room.setMuted(muted: state.muted, all: state.allMuted);
      state = state.copyWith(status: VoiceStatus.live);
    } catch (_) {
      if (_room == room) state = state.copyWith(status: VoiceStatus.failed);
    }
  }

  /// My microphone on/off (asks for the permission the first time).
  Future<void> toggleMic() async {
    final room = _room;
    if (room == null || state.status != VoiceStatus.live || !state.canSpeak) return;
    final on = !state.micOn;
    try {
      await room.setMicrophone(on);
      state = state.copyWith(micOn: on, clearError: true);
    } catch (_) {
      state = state.copyWith(micOn: false, error: appL10n.voiceMicDenied);
    }
  }

  /// Hear nobody / everybody again.
  void toggleMuteAll() {
    state = state.copyWith(allMuted: !state.allMuted);
    _room?.setMuted(muted: state.muted, all: state.allMuted);
  }

  /// Stop / start hearing one player.
  void toggleMute(String userId) {
    final muted = {...state.muted};
    if (!muted.remove(userId)) muted.add(userId);
    state = state.copyWith(muted: muted);
    _room?.setMuted(muted: muted, all: state.allMuted);
  }

  void clearError() {
    if (state.error != null) state = state.copyWith(clearError: true);
  }

  Future<void> _close() async {
    await _speakers?.cancel();
    await _ended?.cancel();
    _speakers = null;
    _ended = null;
    final room = _room;
    _room = null;
    if (room != null) {
      try {
        await room.dispose();
      } catch (_) {}
    }
  }
}

final matchVoiceProvider = NotifierProvider<MatchVoiceController, MatchVoiceState>(MatchVoiceController.new);
