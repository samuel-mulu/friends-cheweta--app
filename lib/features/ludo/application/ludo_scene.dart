import 'package:friends_game_app/core/socket/realtime_event.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_match_models.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_motion.dart';

enum LudoNoticeKind {
  noLegalMove,
  thirdSix,

  /// Skipped a possible capture (መመለስ የረሳ ይሸነፋል): out of the match.
  missedCapture,

  /// Resigned or forfeited (timeouts, left).
  out;

  /// A player leaves the board: their tokens stay until the message ends.
  bool get removesPlayer => this == missedCapture || this == out;
}

/// One thing the board shows, in order. Server events become scenes; the
/// timeline plays them one at a time and advances the *presented* snapshot as
/// each scene starts (or, for moves and captures, when it ends), so nothing on
/// the board ever jumps ahead of what the player is watching.
sealed class LudoScene {
  const LudoScene(this.event);

  final RealtimeEvent event;

  String? get playerId => event.data['playerId']?.toString();

  /// Input waits for blocking scenes (dice, walks, captures, home bursts).
  bool get blocking => false;

  /// The presented snapshot is reduced when this scene *ends* (the token is
  /// still at its old square while it walks).
  bool get appliesAtEnd => false;

  /// A widget reports completion; the timer is only a safety net.
  bool get widgetDriven => false;

  /// Stage time at normal speed (before any catch-up factor).
  Duration get nominal;
}

/// State-only event (legal moves, resignation, tie…): applied in order, no stage time.
final class LudoApplyScene extends LudoScene {
  const LudoApplyScene(super.event);
  @override
  Duration get nominal => Duration.zero;
}

final class LudoMatchStartedScene extends LudoScene {
  const LudoMatchStartedScene(super.event);
  @override
  Duration get nominal => const Duration(milliseconds: 250);
}

final class LudoDiceScene extends LudoScene {
  const LudoDiceScene(super.event, {required this.value, required this.startRoll});
  final int value;
  final bool startRoll;
  @override
  bool get blocking => true;
  @override
  bool get widgetDriven => true;
  @override
  Duration get nominal => LudoMotion.diceRoll;
}

final class LudoMoveScene extends LudoScene {
  const LudoMoveScene(super.event, {required this.move, required this.includeCaptures});
  final LudoMoveResolution move;

  /// False when a [LudoCaptureScene] follows: captured tokens stay on the
  /// square until their own flight home.
  final bool includeCaptures;

  List<int> get path => LudoMotion.path(move);
  @override
  bool get blocking => true;
  @override
  bool get appliesAtEnd => true;
  @override
  bool get widgetDriven => true;
  @override
  Duration get nominal => LudoMotion.moveDuration(move);
}

final class LudoCaptureScene extends LudoScene {
  const LudoCaptureScene(super.event, {required this.attackerTokenId, required this.capturedTokenIds});
  final String attackerTokenId;
  final List<String> capturedTokenIds;
  @override
  bool get blocking => true;
  @override
  bool get appliesAtEnd => true;
  @override
  bool get widgetDriven => true;
  /// The hit (the captured token shakes), then its flight home.
  @override
  Duration get nominal => LudoMotion.captureHit + LudoMotion.captureFlight;
}

final class LudoFinishScene extends LudoScene {
  const LudoFinishScene(super.event, {required this.tokenId});
  final String tokenId;
  @override
  bool get blocking => true;
  @override
  Duration get nominal => LudoMotion.home;
}

/// Another roll: a six (a reward), or a try in the yard (no six yet and
/// nothing on the board: up to three tries per turn).
final class LudoExtraRollScene extends LudoScene {
  const LudoExtraRollScene(super.event);

  /// A try in the yard rather than a reward.
  bool get isYardTry => event.data['reason']?.toString() == 'YARD_TRY';

  /// This roll's number in the yard (2 or 3), and the tries per turn.
  int get tryNumber => int.tryParse(event.data['tryNumber']?.toString() ?? '') ?? 2;
  int get tries => int.tryParse(event.data['tries']?.toString() ?? '') ?? 3;

  @override
  Duration get nominal => LudoMotion.extraRoll;
}

final class LudoTurnScene extends LudoScene {
  const LudoTurnScene(super.event);
  @override
  Duration get nominal => LudoMotion.turn;
}

final class LudoNoticeScene extends LudoScene {
  const LudoNoticeScene(super.event, {required this.kind});
  final LudoNoticeKind kind;

  /// A player out keeps their tokens on the board while the message shows.
  @override
  bool get appliesAtEnd => kind.removesPlayer;

  /// Messages are read, so they never speed up (see the timeline).
  @override
  Duration get nominal => kind.removesPlayer ? LudoMotion.out : LudoMotion.notice;
}

final class LudoMatchEndScene extends LudoScene {
  const LudoMatchEndScene(super.event, {required this.winnerOrder});
  final List<String> winnerOrder;
  @override
  Duration get nominal => const Duration(milliseconds: 900);
}

/// Server event → scenes. A move carries its capture and home burst as
/// follow-up scenes, so `ludo:token_captured` / `ludo:token_finished` add
/// nothing (they repeat what the move already said).
List<LudoScene> scenesForEvent(RealtimeEvent event) {
  final data = event.data;
  switch (event.name) {
    case 'ludo:starting_roll':
    case 'ludo:dice_rolled':
      final value = int.tryParse(data['diceValue']?.toString() ?? '');
      if (value == null) return [LudoApplyScene(event)];
      return [LudoDiceScene(event, value: value, startRoll: event.name == 'ludo:starting_roll')];
    case 'ludo:token_moved':
      final raw = data['move'];
      if (raw is! Map) return [LudoApplyScene(event)];
      final move = LudoMoveResolution.fromJson(Map<String, dynamic>.from(raw));
      return [
        LudoMoveScene(event, move: move, includeCaptures: !move.captures),
        if (move.captures)
          LudoCaptureScene(event, attackerTokenId: move.tokenId, capturedTokenIds: move.capturedTokenIds),
        if (move.finishes) LudoFinishScene(event, tokenId: move.tokenId),
      ];
    case 'ludo:token_captured':
    case 'ludo:token_finished':
      return const [];
    case 'match:started':
      return [LudoMatchStartedScene(event)];
    case 'ludo:turn_started':
      return [LudoTurnScene(event)];
    case 'ludo:extra_roll_granted':
      return [LudoExtraRollScene(event)];
    case 'ludo:no_legal_move':
      return [LudoNoticeScene(event, kind: LudoNoticeKind.noLegalMove)];
    case 'ludo:third_six_forfeited':
      return [LudoNoticeScene(event, kind: LudoNoticeKind.thirdSix)];
    case 'ludo:capture_missed':
      return [LudoNoticeScene(event, kind: LudoNoticeKind.missedCapture)];
    case 'ludo:player_resigned':
      return [LudoNoticeScene(event, kind: LudoNoticeKind.out)];
    case 'match:finished':
      return [
        LudoMatchEndScene(
          event,
          winnerOrder: (data['winnerOrder'] as List? ?? const []).map((e) => e.toString()).toList(growable: false),
        ),
      ];
    default:
      return [LudoApplyScene(event)];
  }
}
