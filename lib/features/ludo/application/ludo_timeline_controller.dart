import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/socket/realtime_event.dart';
import 'package:friends_game_app/features/ludo/application/ludo_event_reducer.dart';
import 'package:friends_game_app/features/ludo/application/ludo_scene.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_match_models.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_motion.dart';

/// What the board is showing right now.
///
/// [presented] trails the controller's authoritative snapshot by exactly the
/// scenes still to play; once the timeline is idle the two are equal.
class LudoTimelineState {
  const LudoTimelineState({
    this.presented,
    this.current,
    this.sequence = 0,
    this.pendingCount = 0,
    this.pendingBlocking = false,
    this.speedFactor = 1.0,
    this.epoch = 0,
    this.presentedDice = const {},
    this.diceKeys = const {},
    this.rollHistory = const {},
    this.spinningPlayerId,
    this.currentFromOptimisticTap = false,
    this.localTokenId,
  });

  /// The snapshot the board draws. Null until the match is joined.
  final LudoRuntimeSnapshot? presented;

  /// Scene on stage, or null when idle.
  final LudoScene? current;

  /// Increases every time a new scene starts (widgets key their animations on it).
  final int sequence;
  final int pendingCount;
  final bool pendingBlocking;

  /// > 1 while catching up after a backlog: every scene plays this much faster.
  final double speedFactor;

  /// Bumped by [LudoTimelineController.seed]; screens reset local effects on a change.
  final int epoch;

  /// Last die face shown per player, the sequence it was shown at, and recent faces.
  final Map<String, int> presentedDice;
  final Map<String, int> diceKeys;
  final Map<String, List<int>> rollHistory;

  /// Player whose die spins from their tap until their roll is shown.
  final String? spinningPlayerId;

  /// The current dice scene follows the owner's own tap (its sound already played).
  final bool currentFromOptimisticTap;

  /// My token whose walk started at the tap, until the server confirms it.
  final String? localTokenId;

  bool get busy => current != null;
  bool get idle => current == null && pendingCount == 0;
  bool get blocking => (current?.blocking ?? false) || pendingBlocking;
  bool get isCatchingUp => speedFactor > 1;

  Duration scale(Duration nominal) => LudoMotion.scaled(nominal, speedFactor);

  LudoTimelineState copyWith({
    LudoRuntimeSnapshot? presented,
    LudoScene? current,
    bool clearCurrent = false,
    int? sequence,
    int? pendingCount,
    bool? pendingBlocking,
    double? speedFactor,
    int? epoch,
    Map<String, int>? presentedDice,
    Map<String, int>? diceKeys,
    Map<String, List<int>>? rollHistory,
    String? spinningPlayerId,
    bool clearSpinning = false,
    bool? currentFromOptimisticTap,
    String? localTokenId,
    bool clearLocal = false,
  }) =>
      LudoTimelineState(
        presented: presented ?? this.presented,
        current: clearCurrent ? null : current ?? this.current,
        sequence: sequence ?? this.sequence,
        pendingCount: pendingCount ?? this.pendingCount,
        pendingBlocking: pendingBlocking ?? this.pendingBlocking,
        speedFactor: speedFactor ?? this.speedFactor,
        epoch: epoch ?? this.epoch,
        presentedDice: presentedDice ?? this.presentedDice,
        diceKeys: diceKeys ?? this.diceKeys,
        rollHistory: rollHistory ?? this.rollHistory,
        spinningPlayerId: clearSpinning ? null : spinningPlayerId ?? this.spinningPlayerId,
        currentFromOptimisticTap: currentFromOptimisticTap ?? this.currentFromOptimisticTap,
        localTokenId: clearLocal ? null : localTokenId ?? this.localTokenId,
      );
}

/// Plays scenes one at a time and advances the presented snapshot with them.
///
/// Completion comes from the widget that animates the scene (walker, capture
/// flight, die); a timer at twice the nominal time is the safety net so a
/// missed callback can never freeze the board. When more than
/// [LudoMotion.catchUpAfter] of stage time is queued (reconnect, app resume)
/// everything plays at [LudoMotion.catchUpSpeed] until the queue drains; moves
/// and captures are never skipped, and messages always show for their full
/// time. A normal opponent turn (dice, walk, send-back) stays below the limit,
/// so it plays at normal speed.
class LudoTimelineController extends Notifier<LudoTimelineState> {
  static Duration get fastForwardThreshold => LudoMotion.catchUpAfter;
  static double get fastForwardFactor => LudoMotion.catchUpSpeed;
  static const optimisticSpinCap = Duration(milliseconds: 1500);
  static const _safetyMargin = Duration(milliseconds: 300);

  /// A replay plays every scene at this speed; null for live matches, which
  /// only speed up to catch up.
  double? fixedSpeed;

  final List<LudoScene> _queue = [];
  Timer? _safety;
  Timer? _spinCap;
  int _sequence = 0;
  int _epoch = 0;

  /// The move I tapped, walking before the server's answer, and the board
  /// before it (to go back to if the server says otherwise).
  LudoMoveScene? _local;
  LudoRuntimeSnapshot? _beforeLocal;

  @override
  LudoTimelineState build() {
    ref.onDispose(() {
      _safety?.cancel();
      _spinCap?.cancel();
    });
    return const LudoTimelineState();
  }

  /// Join / recovery: drop every pending scene and show [snapshot] as is.
  /// [dice] are the last faces to show, when the caller knows them (replays).
  void seed(LudoRuntimeSnapshot? snapshot, {Map<String, int>? dice}) {
    _safety?.cancel();
    _spinCap?.cancel();
    _queue.clear();
    _local = null;
    _beforeLocal = null;
    _epoch++;
    _sequence++;
    state = LudoTimelineState(
      presented: snapshot,
      sequence: _sequence,
      epoch: _epoch,
      presentedDice: dice ?? (snapshot == null ? const {} : _diceFromSnapshot(snapshot)),
    );
  }

  /// Leaving the screen: no scene goes on by itself.
  void stop() {
    _safety?.cancel();
    _spinCap?.cancel();
    _queue.clear();
  }

  void enqueue(RealtimeEvent event) {
    if (state.presented == null) return;
    var scenes = scenesForEvent(event);
    if (scenes.isEmpty) return;
    if (_local case final local?) {
      final scene = scenes.first;
      if (scene is LudoMoveScene && _sameMove(scene.move, local.move)) {
        // Confirmed: the walk is playing or done, so only its state follows.
        scenes = [LudoLandedScene(event, move: scene.move), ...scenes.skip(1)];
        _local = null;
        _beforeLocal = null;
        state = state.copyWith(clearLocal: true);
      } else {
        cancelLocalMove(); // something else happened first: the server is right
      }
    }
    _queue.addAll(scenes);
    if (state.current == null) {
      _startNext();
    } else {
      state = state.copyWith(
        pendingCount: _queue.length,
        pendingBlocking: _queue.any((scene) => scene.blocking),
        speedFactor: _speedFactor(),
      );
    }
  }

  /// My tap: walk at once, before the server answers. The board must be quiet.
  void startLocalMove(LudoMoveResolution move) {
    final presented = state.presented;
    if (presented == null || !state.idle || _local != null) return;
    final event = RealtimeEvent(name: 'ludo:token_moved', payload: {
      'data': {'playerId': move.playerId, 'tokenId': move.tokenId},
    });
    _beforeLocal = presented;
    _local = LudoMoveScene(event, move: move, includeCaptures: false);
    state = state.copyWith(localTokenId: move.tokenId);
    _queue.add(_local!);
    _startNext();
  }

  /// The server refused my move (or something else came first): back to the
  /// board before it. Does nothing once the move is confirmed.
  void cancelLocalMove() {
    final before = _beforeLocal;
    if (_local == null || before == null) return;
    _safety?.cancel();
    _queue.remove(_local);
    _local = null;
    _beforeLocal = null;
    _sequence++; // a late report from the walker is ignored
    state = state.copyWith(
      presented: before,
      clearCurrent: true,
      clearLocal: true,
      sequence: _sequence,
      pendingCount: 0,
      pendingBlocking: false,
    );
  }

  static bool _sameMove(LudoMoveResolution a, LudoMoveResolution b) =>
      a.tokenId == b.tokenId && a.tokenAfter.progress == b.tokenAfter.progress;

  /// A widget finished animating the scene that started at [sequence].
  void completeScene(int sequence) {
    if (sequence != _sequence || state.current == null) return;
    _finishCurrent();
  }

  /// The owner tapped their die: spin at once, for at most [optimisticSpinCap].
  void startOptimisticSpin(String playerId) {
    _spinCap?.cancel();
    state = state.copyWith(spinningPlayerId: playerId);
    _spinCap = Timer(optimisticSpinCap, stopOptimisticSpin);
  }

  void stopOptimisticSpin() {
    _spinCap?.cancel();
    if (state.spinningPlayerId != null) state = state.copyWith(clearSpinning: true);
  }

  void _startNext() {
    _safety?.cancel();
    if (_queue.isEmpty) {
      state = state.copyWith(
        clearCurrent: true,
        pendingCount: 0,
        pendingBlocking: false,
        speedFactor: 1.0,
        currentFromOptimisticTap: false,
      );
      return;
    }

    final speed = _speedFactor();
    final scene = _queue.removeAt(0);
    var presented = state.presented!;
    if (!scene.appliesAtEnd) presented = reducePresented(presented, scene);

    _sequence++;
    var presentedDice = state.presentedDice;
    var diceKeys = state.diceKeys;
    var rollHistory = state.rollHistory;
    var spinning = state.spinningPlayerId;
    var fromTap = false;
    if (scene is LudoDiceScene && scene.playerId != null) {
      final player = scene.playerId!;
      presentedDice = {...presentedDice, player: scene.value};
      diceKeys = {...diceKeys, player: _sequence};
      rollHistory = {...rollHistory, player: [scene.value, ...?rollHistory[player]].take(3).toList(growable: false)};
      if (spinning == player) {
        fromTap = true;
        spinning = null;
        _spinCap?.cancel();
      }
    }

    state = LudoTimelineState(
      presented: presented,
      current: scene,
      sequence: _sequence,
      pendingCount: _queue.length,
      pendingBlocking: _queue.any((item) => item.blocking),
      speedFactor: speed,
      epoch: _epoch,
      presentedDice: presentedDice,
      diceKeys: diceKeys,
      rollHistory: rollHistory,
      spinningPlayerId: spinning,
      currentFromOptimisticTap: fromTap,
      localTokenId: state.localTokenId,
    );

    // Messages are read: catch-up never shortens them.
    final duration = scene is LudoNoticeScene && fixedSpeed == null ? scene.nominal : state.scale(scene.nominal);
    if (duration == Duration.zero) {
      _finishCurrent();
      return;
    }
    final safety = scene.widgetDriven ? duration * 2 + _safetyMargin : duration;
    final sequence = _sequence;
    _safety = Timer(safety, () {
      if (sequence == _sequence) _finishCurrent();
    });
  }

  void _finishCurrent() {
    _safety?.cancel();
    final scene = state.current;
    if (scene == null) return;
    var presented = state.presented!;
    if (scene.appliesAtEnd) presented = reducePresented(presented, scene);
    state = state.copyWith(presented: presented);
    _startNext();
  }

  double _speedFactor() {
    if (fixedSpeed case final speed?) return speed;
    if (state.speedFactor > 1 && _queue.isNotEmpty) return state.speedFactor; // stay fast until drained
    var total = Duration.zero;
    for (final scene in _queue) {
      total += scene.nominal;
    }
    return total > fastForwardThreshold ? fastForwardFactor : 1.0;
  }

  static Map<String, int> _diceFromSnapshot(LudoRuntimeSnapshot snapshot) {
    final dice = Map<String, int>.from(snapshot.startingRoll.rolls);
    final roller = snapshot.game.currentPlayerId;
    final value = snapshot.game.diceValue;
    if (roller != null && value != null) dice[roller] = value;
    return dice;
  }
}

/// Advance the presented snapshot by one scene.
LudoRuntimeSnapshot reducePresented(LudoRuntimeSnapshot snapshot, LudoScene scene) => switch (scene) {
      LudoMoveScene(:final event, :final move, :final includeCaptures) =>
        applyMoveToPresented(snapshot, event, move, includeCaptures: includeCaptures),
      LudoLandedScene(:final event, :final move) =>
        applyMoveToPresented(snapshot, event, move, includeCaptures: !move.captures),
      LudoCaptureScene(:final capturedTokenIds) => applyCapturesToPresented(snapshot, capturedTokenIds),
      _ => reduceLudoEvent(snapshot, scene.event, scene.event.version ?? snapshot.game.version),
    };

final ludoTimelineProvider = NotifierProvider<LudoTimelineController, LudoTimelineState>(LudoTimelineController.new);

/// The replay's own timeline: watching an old match never touches a live one.
final ludoReplayTimelineProvider = NotifierProvider<LudoTimelineController, LudoTimelineState>(LudoTimelineController.new);
