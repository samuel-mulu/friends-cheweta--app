import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/socket/realtime_event.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/live_lobby/domain/lobby_challenge.dart';
import 'package:friends_game_app/features/live_lobby/presentation/controllers/live_lobby_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Game requests, app-wide: someone asking me to play (from a lobby or a
/// rematch), or me waiting for an answer. One place holds the request, so it
/// is shown and answered the same way on every screen. Invites (a code shared
/// outside the app) stay in the lobby that created them.
class RequestCenterState {
  const RequestCenterState({this.request, this.busy = false, this.error, this.notice, this.openMatch});

  /// The open request, if any.
  final LobbyChallenge? request;
  final bool busy;
  final String? error;

  /// One-off message after a request ends ("Abel declined").
  final String? notice;

  /// Set when a request became a match: the app opens it.
  final ({String matchId, String? gameCode})? openMatch;

  /// The request waits for [userId]'s answer (1v1: the one asked; a 3–4
  /// player rematch: anyone who has not said yes yet).
  bool isIncomingFor(String? userId) {
    final open = request;
    if (open == null) return false;
    return open.isGroup ? !open.hasAccepted(userId) : open.opponentId == userId;
  }

  RequestCenterState copyWith({
    LobbyChallenge? request,
    bool clearRequest = false,
    bool? busy,
    String? error,
    bool clearError = false,
    String? notice,
    ({String matchId, String? gameCode})? openMatch,
  }) =>
      RequestCenterState(
        request: clearRequest ? null : request ?? this.request,
        busy: busy ?? this.busy,
        error: clearError ? null : error ?? this.error,
        notice: notice,
        openMatch: openMatch,
      );
}

class RequestCenter extends Notifier<RequestCenterState> {
  final _uuid = const Uuid();
  StreamSubscription<RealtimeEvent>? _events;

  @override
  RequestCenterState build() {
    final socket = ref.watch(gameSocketServiceProvider);
    ref.watch(authControllerProvider.select((auth) => auth.user?.id));
    _events?.cancel();
    _events = socket.events.listen(_onEvent);
    ref.onDispose(() => _events?.cancel());
    return const RequestCenterState();
  }

  String? get _me => ref.read(authControllerProvider).user?.id;

  void _onEvent(RealtimeEvent event) {
    final data = event.data;
    switch (event.name) {
      case 'challenge:received':
      case 'challenge:created':
        final challenge = LobbyChallenge.fromJson(data);
        if (challenge.isInvite) return;
        // My own rematch offer is shown on the result screen, where I made it.
        if (challenge.isRematch && challenge.challengerId == _me) return;
        state = RequestCenterState(request: challenge);
      case 'challenge:updated':
        // One more yes to a 3–4 player rematch.
        final challenge = LobbyChallenge.fromJson(data);
        if (state.request?.id == challenge.id) state = state.copyWith(request: challenge, busy: false);
      case 'challenge:accepted':
        final challenge = LobbyChallenge.fromJson(data);
        if (state.request?.id != challenge.id) return;
        final matchId = challenge.matchId;
        state = RequestCenterState(
          openMatch: matchId == null ? null : (matchId: matchId, gameCode: challenge.matchGameCode),
        );
      case 'challenge:rejected':
      case 'challenge:cancelled':
      case 'challenge:expired':
        final challenge = LobbyChallenge.fromJson(data);
        final open = state.request;
        if (open == null || open.id != challenge.id) return;
        final mine = open.challengerId == _me;
        final by = challenge.endedBy;
        // Who ended it (a 3–4 player rematch names them; else the other player).
        final other = by != null && by != _me
            ? challenge.nameOf(by).split(' ').first
            : mine
                ? open.opponentName
                : open.challengerName;
        state = RequestCenterState(
          notice: switch (event.name) {
            'challenge:rejected' when by != _me && (mine || open.isGroup) => appL10n.reqDeclined(other ?? appL10n.thePlayer),
            'challenge:cancelled' when by != _me && !mine => appL10n.reqCancelledBy(other ?? appL10n.thePlayer),
            'challenge:expired' => appL10n.errRequestExpired,
            _ => null,
          },
        );
    }
  }

  Future<void> accept() => _command('challenge:accept');
  Future<void> decline() => _command('challenge:reject');
  Future<void> cancel() => _command('challenge:cancel');

  /// The sheet was closed by the app (match opened, notice shown).
  void consumed() {
    if (state.openMatch != null || state.notice != null) state = state.copyWith();
  }

  Future<void> _command(String event) async {
    final request = state.request;
    if (request == null || state.busy) return;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final ack = await ref.read(gameSocketServiceProvider).emitWithAck(event, {
        'commandId': _uuid.v4(),
        'challengeId': request.id,
      });
      if (ack['ok'] != true) {
        state = state.copyWith(busy: false, error: lobbyErrorText(ack['code']?.toString(), ack['message']?.toString()));
        return;
      }
      // The accept ack carries the match, so a lost event cannot strand the player.
      final data = ack['data'];
      final accepted = event == 'challenge:accept' && data is Map ? LobbyChallenge.fromJson(Map<String, dynamic>.from(data)) : null;
      final matchId = accepted?.matchId;
      state = matchId != null
          ? RequestCenterState(openMatch: (matchId: matchId, gameCode: accepted!.matchGameCode))
          : event == 'challenge:accept'
              // The match arrives as an event; a 3–4 player rematch shows my yes.
              ? state.copyWith(busy: false, request: accepted != null && accepted.id == request.id ? accepted : null)
              : const RequestCenterState();
    } catch (_) {
      state = state.copyWith(busy: false, error: appL10n.errSlowConnection);
    }
  }
}

final requestCenterProvider = NotifierProvider<RequestCenter, RequestCenterState>(RequestCenter.new);
