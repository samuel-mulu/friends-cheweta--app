import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/socket/realtime_event.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';

/// One player's connection: signal bars 1–4 (0 when offline).
class NetSignal {
  const NetSignal({required this.bars, required this.online});
  final int bars;
  final bool online;

  static const offline = NetSignal(bars: 0, online: false);

  @override
  bool operator ==(Object other) => other is NetSignal && other.bars == bars && other.online == online;

  @override
  int get hashCode => Object.hash(bars, online);
}

/// Bars from a round trip, as the server counts them.
int netBars(int rttMs) => rttMs <= 150
    ? 4
    : rttMs <= 300
        ? 3
        : rttMs <= 600
            ? 2
            : 1;

/// Everyone's connection in the match on screen (Ludo, Dama, Karta), keyed by
/// user id. Mine is measured here: a ping every few seconds, timed; the next
/// ping tells the server what I measured, and the server tells the others
/// when my bars change (`match:net`). Theirs arrive the same way, and someone
/// whose last connection drops shows offline at once.
class MatchNetController extends Notifier<Map<String, NetSignal>> {
  static const interval = Duration(seconds: 3);
  static const _timeout = Duration(seconds: 3);

  StreamSubscription<RealtimeEvent>? _events;
  StreamSubscription<GameSocketStatus>? _statuses;
  Timer? _timer;
  Timer? _reload;
  String? _matchId;
  int? _lastRtt;
  bool _pinging = false;

  @override
  Map<String, NetSignal> build() {
    ref.onDispose(_stop);
    return const {};
  }

  String? get _me => ref.read(authControllerProvider).user?.id;

  /// The match screen opened: start measuring and listening.
  void attach(String matchId) {
    if (_matchId == matchId) return;
    _stop();
    _matchId = matchId;
    _lastRtt = null;
    state = const {};
    final socket = ref.read(gameSocketServiceProvider);
    _events = socket.events.listen(_onEvent);
    _statuses = socket.statuses.listen((status) {
      if (status == GameSocketStatus.connected) {
        unawaited(_ping());
        unawaited(_load());
      } else {
        _setMine(NetSignal.offline);
      }
    });
    unawaited(_load());
    unawaited(_ping());
    // The first load can run before the server put us in the match room
    // (it then answers nobody): load again once the match has joined.
    _reload = Timer(const Duration(milliseconds: 2500), () => unawaited(_load()));
    _timer = Timer.periodic(interval, (_) => _ping());
  }

  /// The match screen closed.
  void detach(String matchId) {
    if (_matchId != matchId) return;
    _stop();
    _matchId = null;
    state = const {};
  }

  void _stop() {
    _reload?.cancel();
    _reload = null;
    _timer?.cancel();
    _events?.cancel();
    _statuses?.cancel();
    _timer = null;
    _events = null;
    _statuses = null;
  }

  Future<void> _ping() async {
    final matchId = _matchId;
    if (matchId == null || _pinging) return;
    _pinging = true;
    final watch = Stopwatch()..start();
    try {
      final ack = await ref.read(gameSocketServiceProvider).sendCommand(
        'net:ping',
        {'matchId': matchId, if (_lastRtt != null) 'rttMs': _lastRtt},
        timeout: _timeout,
      );
      if (_matchId != matchId) return;
      if (ack['ok'] == true) {
        _lastRtt = watch.elapsedMilliseconds;
        _setMine(NetSignal(bars: netBars(_lastRtt!), online: true));
      } else {
        // No answer in time (or not connected): as weak as it gets.
        final connected = ref.read(gameSocketServiceProvider).isConnected;
        _setMine(connected ? const NetSignal(bars: 1, online: true) : NetSignal.offline);
      }
    } catch (_) {
      if (_matchId == matchId) _setMine(const NetSignal(bars: 1, online: true));
    } finally {
      _pinging = false;
    }
  }

  /// Everyone's bars when the screen opens (or after a reconnect).
  Future<void> _load() async {
    final matchId = _matchId;
    if (matchId == null) return;
    try {
      final ack = await ref.read(gameSocketServiceProvider).sendCommand('net:state', {'matchId': matchId}, timeout: _timeout);
      final data = ack['data'];
      if (_matchId != matchId || ack['ok'] != true || data is! Map) return;
      _apply(data['players']);
    } catch (_) {}
  }

  void _onEvent(RealtimeEvent event) {
    if (event.name != 'match:net' || event.data['matchId']?.toString() != _matchId) return;
    _apply(event.data['players']);
  }

  /// Others' bars from the server (mine I measure myself).
  void _apply(Object? raw) {
    if (raw is! List) return;
    final me = _me;
    final next = {...state};
    for (final item in raw.whereType<Map>()) {
      final userId = item['userId']?.toString();
      if (userId == null || userId == me) continue;
      final online = item['online'] != false;
      final bars = item['bars'] is num ? (item['bars'] as num).toInt().clamp(0, 4) : 0;
      next[userId] = NetSignal(bars: online ? bars : 0, online: online);
    }
    state = next;
  }

  void _setMine(NetSignal signal) {
    final me = _me;
    if (me == null || state[me] == signal) return;
    state = {...state, me: signal};
  }
}

final matchNetProvider = NotifierProvider<MatchNetController, Map<String, NetSignal>>(MatchNetController.new);
