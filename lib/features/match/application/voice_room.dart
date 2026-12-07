import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' as lk;

/// One match's voice room (what the voice controller needs from LiveKit).
abstract class VoiceRoom {
  Future<void> connect(String url, String token);

  /// My microphone on/off. Throws when the phone refuses the microphone.
  Future<void> setMicrophone(bool on);

  /// Who I do not hear: [muted] players, or everyone when [all].
  void setMuted({required Set<String> muted, required bool all});

  /// User ids of whoever is talking right now.
  Stream<Set<String>> get speakers;

  /// The room closed for good (LiveKit already retried reconnecting).
  Stream<void> get ended;

  Future<void> dispose();
}

/// The real room, on our LiveKit server. Each player sends their voice once;
/// LiveKit passes it to the others. A muted player's voice is not even sent
/// to this phone (saves data).
class LiveKitVoiceRoom implements VoiceRoom {
  lk.Room? _room;
  lk.EventsListener<lk.RoomEvent>? _listener;
  final _speakers = StreamController<Set<String>>.broadcast();
  final _ended = StreamController<void>.broadcast();
  Set<String> _muted = const {};
  bool _allMuted = false;

  @override
  Future<void> connect(String url, String token) async {
    final room = lk.Room(
      roomOptions: const lk.RoomOptions(
        // Silence costs nothing: no packets while nobody talks.
        defaultAudioPublishOptions: lk.AudioPublishOptions(dtx: true),
      ),
    );
    _listener = room.createListener()
      ..on<lk.ActiveSpeakersChangedEvent>((event) => _speakers.add({for (final p in event.speakers) p.identity}))
      ..on<lk.TrackSubscribedEvent>((event) => _apply(event.participant))
      ..on<lk.RoomDisconnectedEvent>((_) => _ended.add(null));
    _room = room;
    await room.connect(url, token);
    await _loudspeaker();
  }

  /// Voice plays out loud on the phone's loudspeaker by default, like the
  /// game sounds, never on the earpiece. Connected earphones or Bluetooth
  /// still take over (not forced).
  static Future<void> _loudspeaker() async {
    try {
      await lk.AudioManager.instance.setSpeakerOutputPreferred(true);
    } catch (_) {}
  }

  @override
  Future<void> setMicrophone(bool on) async {
    await _room?.localParticipant?.setMicrophoneEnabled(on);
    // Publishing the mic can restart the phone's audio session.
    if (on) await _loudspeaker();
  }

  @override
  void setMuted({required Set<String> muted, required bool all}) {
    _muted = muted;
    _allMuted = all;
    for (final participant in _room?.remoteParticipants.values ?? const <lk.RemoteParticipant>[]) {
      _apply(participant);
    }
  }

  void _apply(lk.RemoteParticipant participant) {
    final off = _allMuted || _muted.contains(participant.identity);
    for (final publication in participant.audioTrackPublications) {
      unawaited(off ? publication.disable() : publication.enable());
    }
  }

  @override
  Stream<Set<String>> get speakers => _speakers.stream;

  @override
  Stream<void> get ended => _ended.stream;

  @override
  Future<void> dispose() async {
    await _listener?.dispose();
    final room = _room;
    _room = null;
    if (room != null) {
      await room.disconnect();
      await room.dispose();
    }
    await _speakers.close();
    await _ended.close();
  }
}

/// A new room for each match (tests replace it).
final voiceRoomFactoryProvider = Provider<VoiceRoom Function()>((ref) => LiveKitVoiceRoom.new);
