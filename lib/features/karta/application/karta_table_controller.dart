import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/socket/realtime_event.dart';
import 'package:friends_game_app/features/karta/domain/karta_table.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// The Karta room I sit at, live from the server.
class KartaTableViewState {
  const KartaTableViewState({
    this.table,
    this.loading = false,
    this.busy = false,
    this.error,
    this.endedReason,
    this.stakes = const [],
    this.stakesRound = 0,
  });

  final KartaTable? table;

  /// Side stakes of [stakesRound] (the next round between rounds, else the one in play).
  final List<KartaSideStake> stakes;
  final int stakesRound;
  final bool loading;
  final bool busy;
  final String? error;

  /// Set when I am no longer at the table (closed, removed, or I left): why.
  final String? endedReason;

  KartaTableViewState copyWith({
    KartaTable? table,
    bool? loading,
    bool? busy,
    String? error,
    bool clearError = false,
    String? endedReason,
    List<KartaSideStake>? stakes,
    int? stakesRound,
  }) =>
      KartaTableViewState(
        table: table ?? this.table,
        loading: loading ?? this.loading,
        busy: busy ?? this.busy,
        error: clearError ? null : error ?? this.error,
        endedReason: endedReason ?? this.endedReason,
        stakes: stakes ?? this.stakes,
        stakesRound: stakesRound ?? this.stakesRound,
      );
}

class KartaTableController extends Notifier<KartaTableViewState> {
  StreamSubscription<RealtimeEvent>? _events;
  StreamSubscription<GameSocketStatus>? _statuses;

  @override
  KartaTableViewState build() {
    final socket = ref.watch(gameSocketServiceProvider);
    _events?.cancel();
    _statuses?.cancel();
    _events = socket.events.listen(_onEvent);
    _statuses = socket.statuses.listen((status) {
      if (status == GameSocketStatus.connected && state.table != null) unawaited(load());
    });
    ref.onDispose(() {
      _events?.cancel();
      _statuses?.cancel();
    });
    return const KartaTableViewState();
  }

  /// The table I sit at (after opening the screen, a reconnect or a resume).
  Future<void> load() async {
    state = state.copyWith(loading: state.table == null, clearError: true);
    try {
      final socket = ref.read(gameSocketServiceProvider);
      if (!socket.isConnected) await socket.connect();
      final ack = await socket.emitWithAck('karta:table:mine', const {});
      final data = ack['data'];
      if (ack['ok'] != true) {
        state = state.copyWith(loading: false, error: serverText(ack['message']?.toString()) ?? appL10n.tableOpenFailed);
      } else if (data is Map) {
        state = KartaTableViewState(table: KartaTable.fromJson(Map<String, dynamic>.from(data)));
        unawaited(refreshStakes());
      } else {
        state = state.copyWith(loading: false, endedReason: 'CLOSED');
      }
    } catch (_) {
      state = state.copyWith(loading: false, error: appL10n.tableOpenFailedConnection);
    }
  }

  /// Leave the table (in a round: that round is lost).
  Future<bool> leave() => _send('karta:table:leave', const {}, ended: 'LEFT');

  /// Make a room: I host it and deal its first round; it waits for others.
  Future<bool> create({required int stakeMinor, required int maxSeats}) async {
    state = const KartaTableViewState();
    return _send('karta:table:create', {'stakeMinor': stakeMinor, 'maxSeats': maxSeats});
  }

  /// The host starts the room (it also starts by itself when full).
  Future<bool> start() => _send('karta:table:start', const {});

  /// "Who's in at [amountMinor]?" (up or down): everyone else answers In or Out.
  Future<bool> callStake(int amountMinor) => _send('karta:table:call', {'amountMinor': amountMinor});

  /// In (play at the called stake) or Out (sit out if it passes).
  Future<bool> answerCall(bool isIn) => _send('karta:table:call_answer', {'answer': isIn ? 'IN' : 'OUT'});

  /// Keep my seat but leave the line (free).
  Future<bool> sitOut() => _send('karta:table:sit_out', const {});

  /// Back in the line at the current stake.
  Future<bool> sitIn() => _send('karta:table:sit_in', const {});

  /// Back a player of the next round for [amountMinor]; someone on the other side matches it.
  Future<bool> offerStake(String backedId, int amountMinor) =>
      _sendStakes('karta:table:bet', {'backedId': backedId, 'amountMinor': amountMinor});

  Future<bool> takeStake(String stakeId) => _sendStakes('karta:table:bet_take', {'stakeId': stakeId});

  Future<bool> withdrawStake(String stakeId) => _sendStakes('karta:table:bet_withdraw', {'stakeId': stakeId});

  /// The side stakes of the next round (or of the round in play).
  Future<void> refreshStakes() async {
    final table = state.table;
    if (table == null || table.practice || table.isOpen) return;
    try {
      final ack = await ref.read(gameSocketServiceProvider).emitWithAck('karta:table:stakes', const {});
      if (ack['ok'] == true && ack['data'] is Map) _applyStakes(Map<String, dynamic>.from(ack['data'] as Map));
    } catch (_) {
      // The next table change brings them again.
    }
  }

  Future<bool> _sendStakes(String event, Map<String, dynamic> payload) async {
    if (state.busy) return false;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final ack = await ref.read(gameSocketServiceProvider).emitWithAck(event, payload);
      if (ack['ok'] == true) {
        state = state.copyWith(busy: false);
        if (ack['data'] is Map) _applyStakes(Map<String, dynamic>.from(ack['data'] as Map));
        return true;
      }
      state = state.copyWith(busy: false, error: tableErrorText(ack['code']?.toString(), ack['message']?.toString()));
    } catch (_) {
      state = state.copyWith(busy: false, error: appL10n.slowConnectionTryAgain);
    }
    return false;
  }

  void _applyStakes(Map<String, dynamic> data) {
    final current = state.table;
    if (current != null && data['tableId'] != null && data['tableId'] != current.id) return;
    state = state.copyWith(stakes: KartaSideStake.listOf(data['stakes']), stakesRound: KartaTable.intOf(data['round']));
  }

  Future<bool> _send(String event, Map<String, dynamic> payload, {String? ended}) async {
    if (state.busy) return false;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final ack = await ref.read(gameSocketServiceProvider).emitWithAck(event, payload);
      final data = ack['data'];
      if (ack['ok'] == true) {
        state = state.copyWith(
          busy: false,
          table: data is Map ? KartaTable.fromJson(Map<String, dynamic>.from(data)) : null,
          endedReason: ended,
        );
        return true;
      }
      state = state.copyWith(busy: false, error: tableErrorText(ack['code']?.toString(), ack['message']?.toString()));
    } catch (_) {
      state = state.copyWith(busy: false, error: appL10n.slowConnectionTryAgain);
    }
    return false;
  }

  void clearError() {
    if (state.error != null) state = state.copyWith(clearError: true);
  }

  void _onEvent(RealtimeEvent event) {
    final data = event.data;
    final current = state.table;
    switch (event.name) {
      case 'karta:table:state':
        final table = KartaTable.fromJson(data);
        if (current == null || table.id == current.id) {
          final roundChanged = current == null || current.status != table.status || current.round != table.round;
          state = state.copyWith(table: table, loading: false);
          if (roundChanged) unawaited(refreshStakes());
        }
      case 'karta:table:stakes':
        _applyStakes(data);
      case 'karta:table:removed':
        if (current == null || data['tableId'] == current.id) state = state.copyWith(endedReason: data['reason']?.toString() ?? 'REMOVED');
      case 'karta:table:closed':
        if (current == null || data['tableId'] == current.id) state = state.copyWith(endedReason: 'CLOSED');
    }
  }
}

/// Why the table ended for me, in words.
String tableEndedText(String reason) => switch (reason) {
      'INSUFFICIENT_BALANCE' => appL10n.tableEndedBalance,
      'OFFLINE' => appL10n.tableEndedOffline,
      'LEFT' => appL10n.tableEndedLeft,
      _ => appL10n.tableEndedClosed,
    };

String tableErrorText(String? code, String? fallback) {
  final server = serverText(fallback);
  final l = appL10n;
  return switch (code) {
    'TABLE_STAKE_INVALID' => server ?? l.tableErrStake,
    'TABLE_NOT_FOUND' => l.tableErrClosed,
    'TABLE_CANNOT_START' => server ?? l.tableErrCannotStart,
    'TABLE_SEATS_INVALID' => l.tableErrSeats,
    'TABLE_ALREADY_SEATED' => l.errAlreadySeated,
    'TABLE_FULL' => l.tableErrFull,
    'CUSTOM_STAKE_INVALID' => server ?? l.tableErrWholeBirr,
    'INSUFFICIENT_BALANCE_FOR_MATCH' || 'INSUFFICIENT_BALANCE' => l.tableErrBalance,
    'LOBBY_ACTIVE_MATCH' => l.tableErrActiveMatch,
    'APP_UPDATE_REQUIRED' => l.tableErrUpdateApp,
    'TABLE_CALL_OPEN' => l.tableErrCallOpen,
    'TABLE_CALL_USED' => l.tableErrCallUsed,
    'TABLE_SITTING_OUT' => l.tableErrSittingOut,
    'TABLE_NO_CALL' => l.tableErrNoCall,
    'TABLE_IN_ROUND' => l.tableErrInRound,
    'TABLE_NEED_TWO' => l.tableErrNeedTwo,
    'TABLE_NOT_STARTED' => l.tableErrNotStarted,
    'TABLE_PRACTICE' => l.tableErrPractice,
    'SIDE_STAKE_CLOSED' => l.tableErrSideClosed,
    'SIDE_STAKE_GONE' => l.tableErrSideGone,
    'SIDE_STAKE_SAME_SIDE' => l.tableErrSideSameSide,
    'SIDE_STAKE_ONE_OFFER' => l.tableErrSideOneOffer,
    'SIDE_STAKE_AMOUNT' || 'SIDE_STAKE_PLAYER' || 'SIDE_STAKE_NOT_SEATED' || 'SIDE_STAKE_NOT_HERE' => server ?? l.tableErrSideInvalid,
    _ => server ?? l.errorTryAgain,
  };
}

final kartaTableControllerProvider = NotifierProvider<KartaTableController, KartaTableViewState>(KartaTableController.new);
