import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/audio/game_sound_service.dart';
import 'package:friends_game_app/features/dama/domain/dama_models.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_board.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_paint.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_seat.dart';
import 'package:friends_game_app/features/history/application/replay_track.dart';
import 'package:friends_game_app/features/karta/presentation/screens/karta_match_screen.dart';
import 'package:friends_game_app/features/karta/presentation/widgets/karta_cards.dart';
import 'package:friends_game_app/features/ludo/application/ludo_feedback.dart';
import 'package:friends_game_app/features/ludo/application/ludo_match_controller.dart';
import 'package:friends_game_app/features/ludo/application/ludo_timeline_controller.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_seats.dart';
import 'package:friends_game_app/features/ludo/presentation/match_presenter.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_board.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_seat.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/turn_banner.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// The game's own table showing one position of a replay. When [index] goes up
/// by one within the same [epoch] the step is played with its animation, and
/// [onSettled] tells when it is over; any other change simply shows [index].
class ReplayStage extends StatelessWidget {
  const ReplayStage({
    super.key,
    required this.track,
    required this.index,
    required this.epoch,
    required this.speed,
    required this.me,
    required this.onSettled,
  });

  final ReplayTrack track;

  /// Steps already played (0 = the start).
  final int index;

  /// Changes on every jump.
  final int epoch;
  final double speed;
  final String? me;
  final VoidCallback onSettled;

  @override
  Widget build(BuildContext context) => switch (track) {
        final LudoReplayTrack track => _LudoStage(track: track, stage: this),
        final DamaReplayTrack track => _DamaStage(track: track, stage: this),
        final KartaReplayTrack track => _KartaStage(track: track, stage: this),
      };
}

const _gold = Color(0xFFFFC83D);

/// "ABEBE'S TURN", or how it ended.
TurnBannerData _turnBanner(ReplayTrack track, {required String? me, required String? turn, required bool finished, String? winner}) {
  String name(String? id) => (track.names[id] ?? appL10n.commonPlayer).toUpperCase();
  if (finished) {
    if (winner == null) return TurnBannerData(appL10n.outcomeDraw, _gold);
    return TurnBannerData(winner == me ? appL10n.bannerYouWon : appL10n.bannerNameWon(name(winner)), _gold);
  }
  return TurnBannerData(turn == me ? appL10n.bannerYourTurn : appL10n.bannerNameTurn(name(turn)), _gold);
}

// ---- Ludo

class _LudoStage extends ConsumerStatefulWidget {
  const _LudoStage({required this.track, required this.stage});
  final LudoReplayTrack track;
  final ReplayStage stage;

  @override
  ConsumerState<_LudoStage> createState() => _LudoStageState();
}

class _LudoStageState extends ConsumerState<_LudoStage> {
  late final LudoTimelineController _timeline = ref.read(ludoReplayTimelineProvider.notifier);

  /// The timeline shows this replay (not what an earlier one left behind).
  bool _ready = false;
  bool _feeding = false;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _show());
  }

  @override
  void didUpdateWidget(_LudoStage old) {
    super.didUpdateWidget(old);
    final from = old.stage;
    final to = widget.stage;
    if (from.epoch == to.epoch && from.index == to.index) return;
    final step = from.epoch == to.epoch && to.index == from.index + 1;
    // Providers may not change while widgets build.
    WidgetsBinding.instance.addPostFrameCallback((_) => step ? _play() : _show());
  }

  @override
  void dispose() {
    _timeline.stop();
    super.dispose();
  }

  void _show([int? index]) {
    if (!mounted) return;
    final at = index ?? widget.stage.index;
    _playing = false;
    _timeline.seed(widget.track.snapshots[at], dice: widget.track.dice[at]);
    if (!_ready) setState(() => _ready = true);
  }

  void _play() {
    if (!mounted) return;
    final index = widget.stage.index;
    // The previous step was still moving: finish it at once.
    if (_playing || !_ready) _show(index - 1);
    _timeline.fixedSpeed = widget.stage.speed;
    _playing = true;
    _feeding = true;
    widget.track.steps[index - 1].forEach(_timeline.enqueue);
    _feeding = false;
    _checkSettled(ref.read(ludoReplayTimelineProvider));
  }

  void _checkSettled(LudoTimelineState timeline) {
    if (!_playing || _feeding || !timeline.idle) return;
    _playing = false;
    widget.stage.onSettled();
  }

  void _sound(LudoFeedback feedback) {
    if (feedback.sound case final sound?) ref.read(gameSoundServiceProvider).play(sound, volume: feedback.volume);
  }

  @override
  Widget build(BuildContext context) {
    final me = widget.stage.me;
    ref.listen(ludoReplayTimelineProvider, (previous, next) {
      if (_ready && next.current != null && previous?.sequence != next.sequence) _sound(sceneStartFeedback(next.current!, me: me));
      _checkSettled(next);
    });
    final live = ref.watch(ludoReplayTimelineProvider);
    final timeline = _ready && live.presented != null
        ? live
        : LudoTimelineState(presented: widget.track.snapshots[widget.stage.index], presentedDice: widget.track.dice[widget.stage.index]);
    final snapshot = timeline.presented!;

    MatchPresenter present(LudoTimelineState timeline) => MatchPresenter(
          match: LudoMatchViewState(snapshot: snapshot, participants: widget.track.participants),
          timeline: timeline,
          me: me,
          // Nothing here can be played: no token or die invites a tap.
          connected: false,
        );
    final view = present(timeline);
    final seats = view.seats(reactions: const {}, onRoll: (_) {}, onDiceSettled: _timeline.completeScene);
    LudoSeatView? seatAt(LudoCorner corner) => seats.where((seat) => seat.corner == corner).firstOrNull;
    final walking = view.walking;
    final capturing = view.capturing;
    final sequence = timeline.sequence;
    final owners = {
      for (final player in snapshot.game.players)
        for (final token in player.tokens) token.id: token.ownerId,
    };

    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: LudoSeatRow(
                // A jump drops a die that was still rolling.
                key: ValueKey('top-${widget.stage.epoch}'),
                left: seatAt(LudoCorner.topLeft),
                right: seatAt(LudoCorner.topRight),
              ),
          ),
          const SizedBox(height: 4),
          // At 2× or 4× the banner still says whose turn it is, not "catching up".
          TurnBanner(banner: present(timeline.copyWith(speedFactor: 1)).banner),
          const SizedBox(height: 6),
          Expanded(
            child: Center(
              child: LudoBoard(
                tokens: view.tokens(onMove: (_) {}),
                board: view.board,
                orientation: view.orientation,
                walk: walking == null
                    ? null
                    : LudoWalkPresentation(
                        move: walking.move,
                        path: walking.path,
                        sequence: sequence,
                        duration: timeline.scale(walking.nominal),
                        onStep: (_) => _sound(stepFeedback(walking, me: me)),
                        onCompleted: () {
                          _sound(landingFeedback(walking, me: me, board: view.board, tokenOwners: owners));
                          _timeline.completeScene(sequence);
                        },
                      ),
                capture: capturing == null
                    ? null
                    : LudoCapturePresentation(
                        tokenIds: capturing.capturedTokenIds,
                        sequence: sequence,
                        duration: timeline.scale(capturing.nominal),
                        onCompleted: () => _timeline.completeScene(sequence),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: LudoSeatRow(
                key: ValueKey('bottom-${widget.stage.epoch}'),
                left: seatAt(LudoCorner.bottomLeft),
                right: seatAt(LudoCorner.bottomRight),
              ),
          ),
        ]),
      ),
    );
  }
}

// ---- Dama and Karta: each step takes a known time.

mixin _TimedStage<T extends StatefulWidget> on State<T> {
  Timer? _timer;

  /// The step at the current index is being played (not just shown).
  bool animated = false;

  Duration stepDuration();
  void onStepStart() {}

  void changed(ReplayStage from, ReplayStage to) {
    if (from.epoch == to.epoch && from.index == to.index) return;
    _timer?.cancel();
    animated = from.epoch == to.epoch && to.index == from.index + 1;
    if (!animated) return;
    onStepStart();
    _timer = Timer(stepDuration() * (1 / to.speed), to.onSettled);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class _DamaStage extends ConsumerStatefulWidget {
  const _DamaStage({required this.track, required this.stage});
  final DamaReplayTrack track;
  final ReplayStage stage;

  @override
  ConsumerState<_DamaStage> createState() => _DamaStageState();
}

class _DamaStageState extends ConsumerState<_DamaStage> with _TimedStage {
  static const _hopMs = 280;

  @override
  void didUpdateWidget(_DamaStage old) {
    super.didUpdateWidget(old);
    changed(old.stage, widget.stage);
  }

  @override
  Duration stepDuration() {
    final moved = widget.track.stepHas(widget.stage.index, 'dama:piece_moved');
    final hops = moved ? widget.track.games[widget.stage.index].lastMove!.path.length - 1 : 0;
    final claim = widget.track.claimedAt(widget.stage.index) == null ? 0 : 900;
    return Duration(milliseconds: _hopMs * hops + claim + 550);
  }

  @override
  Widget build(BuildContext context) {
    final track = widget.track;
    final stage = widget.stage;
    final game = track.games[stage.index];
    final mine = game.colorOf(stage.me) ?? DamaColor.light;
    final promoted = stage.index > 0 && track.steps[stage.index - 1].any((e) => e.data['promoted'] == true);

    Widget seat(DamaColor color) {
      final id = game.playerOf(color);
      return DamaSeat(
        name: track.names[id] ?? context.l10n.commonPlayer,
        color: color,
        isMe: id != null && id == stage.me,
        active: !game.finished && game.currentPlayerId == id,
        captured: game.capturedBy(color),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        seat(mine.opponent),
        const SizedBox(height: 10),
        TurnBanner(
          banner: track.claimedAt(stage.index) != null && !game.finished
              ? TurnBannerData(context.l10n.damaClaimButton, _gold) // why a piece is going
              : _turnBanner(track, me: stage.me, turn: game.currentPlayerId, finished: game.finished, winner: game.winnerId),
        ),
        const SizedBox(height: 10),
        Flexible(
          child: AspectRatio(
            aspectRatio: 1,
            child: DamaBoard(
              key: ValueKey(stage.epoch), // a jump drops the move being drawn
              board: game.board,
              version: stage.index,
              flipped: mine == DamaColor.dark,
              lastMove: game.lastMove,
              lastMovePromoted: promoted,
              claimed: track.claimedAt(stage.index),
              hopMs: (_hopMs / stage.speed).round(),
              onHop: (capture) =>
                  ref.read(gameSoundServiceProvider).play(capture ? GameSound.capture : GameSound.step, volume: capture ? 1 : 0.5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        seat(mine),
      ]),
    );
  }
}

class _KartaStage extends ConsumerStatefulWidget {
  const _KartaStage({required this.track, required this.stage});
  final KartaReplayTrack track;
  final ReplayStage stage;

  @override
  ConsumerState<_KartaStage> createState() => _KartaStageState();
}

class _KartaStageState extends ConsumerState<_KartaStage> with _TimedStage {
  final _deckKey = GlobalKey();
  int _shuffles = 0;

  bool _has(String event) => widget.track.stepHas(widget.stage.index, 'karta:$event');

  @override
  void didUpdateWidget(_KartaStage old) {
    super.didUpdateWidget(old);
    changed(old.stage, widget.stage);
  }

  @override
  Duration stepDuration() => Duration(
        milliseconds: _has('round_won')
            ? 2200
            : _has('card_flipped')
                ? 850
                : 1200,
      );

  @override
  void onStepStart() {
    final sounds = ref.read(gameSoundServiceProvider);
    if (_has('card_flipped')) sounds.play(GameSound.cardThrow);
    if (_has('deck_shuffled')) {
      _shuffles++;
      sounds.play(GameSound.cardShuffle);
    }
  }

  Offset? _deckCenter() {
    final box = _deckKey.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box.localToGlobal(box.size.center(Offset.zero)) : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final track = widget.track;
    final me = widget.stage.me;
    final game = track.games[widget.stage.index];
    final bottom = game.playerIds.contains(me) ? me : game.playerIds.firstOrNull;
    final top = game.otherThan(bottom);
    String name(String? id) => track.names[id] ?? l.commonPlayer;
    // The matching card fell; the next step starts the new round.
    final won = !game.calling && game.lastRound?.round == game.round ? game.lastRound : null;

    Widget seat(String? id) => KartaSeat(
          name: id == me ? l.commonYou : name(id),
          score: game.scoreOf(id),
          target: game.targetScore,
          role: won != null || game.finished ? null : (game.starterId == id ? l.seatStarter : l.seatChooser),
          active: won == null && !game.finished && game.currentPlayerId == id,
          turnEndsAt: null,
          turnSeconds: 1,
          strikes: 0,
        );
    Widget lane(String? id) => KartaLane(
          cards: [
            for (final (i, d) in game.dealt.indexed)
              if (d.playerId == id) (i, d.card),
          ],
          thrownIndex: animated && _has('card_flipped') ? game.dealt.length - 1 : null,
          deckCenter: _deckCenter,
          winning: won?.winnerId == id ? won!.card : null,
        );

    final text = won != null
        ? (won.winnerId == me ? l.youTakeRound(won.round) : l.nameTakesRound(name(won.winnerId).toUpperCase(), won.round))
        : game.finished
            ? (game.winnerId == me ? l.bannerYouWon : l.bannerNameWon(name(game.winnerId).toUpperCase()))
            : game.calling
                ? l.kartaChoosingRank(name(game.callerId))
                : game.receiverId == me
                    ? l.kartaDealsForYou(name(game.starterId))
                    : l.kartaDealsFor(name(game.starterId), name(game.receiverId));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(children: [
        seat(top),
        const SizedBox(height: 8),
        lane(top),
        Expanded(
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: KartaDeck(key: _deckKey, cardsLeft: game.cardsLeft, enabled: false, onTap: () {}, shuffleSeq: _shuffles),
            ),
            const SizedBox(width: 22),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 170),
                  child: KartaCalledRank(
                    rank: game.calledRank,
                    caller: game.calledRank == null ? null : (game.callerId == me ? l.commonYou : name(game.callerId)),
                    left: won == null ? game.calledLeft : null,
                    round: game.round,
                  ),
                ),
              ),
            ),
          ]),
        ),
        lane(bottom),
        const SizedBox(height: 8),
        seat(bottom),
        const SizedBox(height: 10),
        Text(
          text,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: TextStyle(
            color: won != null || game.finished ? KartaPalette.gold : Colors.white.withValues(alpha: 0.8),
            fontSize: won != null || game.finished ? 17 : 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ]),
    );
  }
}

/// The table's colour under each game, as in the match itself.
Color replayTable(ReplayTrack track) => switch (track) {
      LudoReplayTrack() => const Color(0xFF0B1120),
      DamaReplayTrack() => DamaPalette.tableBottom,
      KartaReplayTrack() => KartaPalette.feltBottom,
    };
