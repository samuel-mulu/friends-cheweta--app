import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_motion.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_board_spec.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_match_models.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_seats.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_board_geometry.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_board_painter.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_token.dart';

/// A token walking its path, one hop per square.
class LudoWalkPresentation {
  const LudoWalkPresentation({
    required this.move,
    required this.path,
    required this.sequence,
    required this.duration,
    this.onStep,
    this.onCompleted,
  });

  final LudoMoveResolution move;
  final List<int> path;

  /// Timeline sequence of the scene; keys the animation so a new scene always
  /// gets a fresh walker.
  final int sequence;
  final Duration duration;

  /// Called when the token lands on each square (1-based hop index).
  final void Function(int hop)? onStep;
  final VoidCallback? onCompleted;
}

/// Captured tokens flying from their square back to the yard.
class LudoCapturePresentation {
  const LudoCapturePresentation({
    required this.tokenIds,
    required this.sequence,
    required this.duration,
    this.onCompleted,
  });

  final List<String> tokenIds;
  final int sequence;
  final Duration duration;
  final VoidCallback? onCompleted;
}

/// The playfield. Renders the *presented* snapshot only: tokens sit where the
/// timeline says they are, the current walk is drawn by [walk], and captured
/// tokens fly home with [capture]. Nothing else on the board animates
/// position, so a token can never slide ahead of what the player is watching.
class LudoBoard extends StatelessWidget {
  const LudoBoard({
    super.key,
    this.tokens = const [],
    this.board = LudoBoardSpec.standard,
    this.walk,
    this.capture,
    this.orientation = LudoBoardOrientation.identity,
    this.onBoardTap,
    this.headroom = false,
  });

  /// Leaves room above the board for the pins on its top row, so the whole pin
  /// can be tapped (nothing outside a widget's own box gets a tap).
  final bool headroom;
  static const _headroomCells = 0.9;

  final List<LudoBoardTokenView> tokens;
  final LudoBoardSpec board;
  final LudoWalkPresentation? walk;
  final LudoCapturePresentation? capture;
  final LudoBoardOrientation orientation;

  /// A tap that hit no movable token (so the screen can explain why).
  final VoidCallback? onBoardTap;

  /// Smallest comfortable touch target for a movable token.
  static const minHit = 44.0;

  /// Tokens are pins: place them so the tip (not the middle) sits on the cell.
  static const pinAnchor = 0.72;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final above = headroom ? _headroomCells / LudoBoardGeometry.gridSize : 0.0;
    return AspectRatio(
      aspectRatio: 1 / (1 + above),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = math.min(constraints.maxWidth, constraints.maxHeight / (1 + above));
          final top = Offset(0, size * above);
          final cell = size / LudoBoardGeometry.gridSize;
          final tokenSize = cell * LudoBoardGeometry.token;
          final walk = this.walk;
          final capture = this.capture;

          Offset centerOf(LudoColor color, int progress, int baseIndex) =>
              top +
              orientation.rotate(
                LudoBoardGeometry.tokenCenter(
                  color: color,
                  progress: progress,
                  baseIndex: baseIndex,
                  board: board,
                  boardSize: size,
                ),
                size,
              );

          final hidden = <String>{
            if (walk != null) walk.move.tokenId,
            ...?capture?.tokenIds,
          };
          final byId = {for (final token in tokens) token.id: token};

          // One pin per colour on a square (with its number), side by side.
          String squareOf(LudoBoardTokenView t) =>
              LudoBoardGeometry.occupancyKey(color: t.color, progress: t.progress, tokenId: t.id, board: board);
          final squares = <String, Map<LudoColor, List<LudoBoardTokenView>>>{};
          for (final token in tokens) {
            if (hidden.contains(token.id)) continue;
            squares.putIfAbsent(squareOf(token), () => {}).putIfAbsent(token.color, () => []).add(token);
          }

          /// Where a pin of [color] stands among [colors] on one square.
          ({Offset center, double scale, bool left}) spotOf(LudoColor color, int progress, int baseIndex, Iterable<LudoColor> colors) {
            final order = {...colors, color}.toList()..sort((a, b) => a.index.compareTo(b.index));
            final spot = LudoBoardGeometry.pinSpot(order.indexOf(color), order.length);
            return (center: centerOf(color, progress, baseIndex) + spot.offset * cell, scale: spot.scale, left: spot.offset.dx < 0);
          }

          final pins = [
            for (final square in squares.values)
              for (final MapEntry(key: color, value: group) in square.entries)
                // The one that can move speaks for its group: they stand on the
                // same square, so which of them moves makes no difference.
                if (group.firstWhere((t) => t.isSelectable, orElse: () => group.firstWhere((t) => t.pending, orElse: () => group.first))
                    case final token)
                  (token: token, count: group.length, spot: spotOf(color, token.progress, token.baseIndex, square.keys)),
          ]..sort((a, b) {
              // Lower pins in front, so on a shared square every head still shows.
              final byRow = a.spot.center.dy.compareTo(b.spot.center.dy);
              return byRow != 0 ? byRow : a.spot.center.dx.compareTo(b.spot.center.dx);
            });

          Widget placed(({LudoBoardTokenView token, int count, ({Offset center, double scale, bool left}) spot}) pin) => _PlacedToken(
                // Keys keep each token's element attached to the right token,
                // even when paint order changes.
                key: ValueKey(pin.token.id),
                token: pin.token,
                count: pin.count,
                countLeft: pin.spot.left,
                scale: pin.spot.scale,
                center: pin.spot.center,
                tokenSize: tokenSize,
                onColor: _onColor(pin.token),
              );

          final crowded = LudoBoardGeometry.pinSpot(0, 3).scale;
          bool onTop(LudoBoardTokenView token, double scale) => token.isSelectable && scale > crowded;

          // A walk starts from, and lands on, the spot its pin has there.
          Iterable<LudoColor> colorsAt(LudoColor color, int progress, String tokenId) =>
              squares[LudoBoardGeometry.occupancyKey(color: color, progress: progress, tokenId: tokenId, board: board)]?.keys ?? const [];
          ({Offset center, double scale, bool left}) walkSpot(int progress) {
            final mover = walk!.move.tokenAfter;
            return spotOf(mover.color, progress, byId[mover.id]?.baseIndex ?? _baseIndex(mover.id), colorsAt(mover.color, progress, mover.id));
          }

          List<Offset> walkCells() {
            final mover = walk!.move.tokenAfter;
            final baseIndex = byId[mover.id]?.baseIndex ?? _baseIndex(mover.id);
            final cells = [for (final progress in walk.path) centerOf(mover.color, progress, baseIndex)];
            if (cells.isNotEmpty) {
              cells.first = walkSpot(walk.path.first).center;
              cells.last = walkSpot(walk.path.last).center;
            }
            return cells;
          }

          // A hit token flies from where it stood beside the others.
          ({Offset center, double scale, bool left}) hitSpot(LudoBoardTokenView victim) =>
              spotOf(victim.color, victim.progress, victim.baseIndex, colorsAt(victim.color, victim.progress, victim.id));

          // Only the painted board is clipped; pin heads on the edge rows may
          // rise above it.
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Static board, isolated so token/timer rebuilds skip this layer.
              Positioned(
                left: 0,
                top: top.dy,
                width: size,
                height: size,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: theme.brightness == Brightness.dark ? 0.35 : 0.12),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onBoardTap,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: RepaintBoundary(
                        child: RotatedBox(
                          quarterTurns: orientation.quarterTurns,
                          child: const CustomPaint(painter: LudoBoardPainter()),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Movable pins on top, so they always show. On a square with 3 or 4
              // colours each keeps its row, or its ring would cover the head in
              // front of it. Idle pins take no taps, so they never block one.
              for (final pin in pins)
                if (!onTop(pin.token, pin.spot.scale)) placed(pin),
              for (final pin in pins)
                if (onTop(pin.token, pin.spot.scale)) placed(pin),
              if (capture != null)
                for (final (index, id) in capture.tokenIds.indexed)
                  if (byId[id] case final victim?)
                    _CaptureFlight(
                      key: ValueKey('capture-${capture.sequence}-$id'),
                      token: victim,
                      from: hitSpot(victim).center,
                      fromScale: hitSpot(victim).scale,
                      to: centerOf(victim.color, -1, victim.baseIndex),
                      duration: capture.duration,
                      tokenSize: tokenSize,
                      lift: cell * 0.9,
                      // One report per scene, from the last flight.
                      onCompleted: index == capture.tokenIds.length - 1 ? capture.onCompleted : null,
                    ),
              if (walk != null)
                _WalkingToken(
                  key: ValueKey('move-${walk.sequence}'),
                  token: walk.move.tokenAfter,
                  baseIndex: byId[walk.move.tokenId]?.baseIndex ?? _baseIndex(walk.move.tokenId),
                  cells: walkCells(),
                  startScale: walk.path.isEmpty ? 1 : walkSpot(walk.path.first).scale,
                  endScale: walk.path.isEmpty ? 1 : walkSpot(walk.path.last).scale,
                  duration: walk.duration,
                  tokenSize: tokenSize,
                  lift: cell * 0.38,
                  onStep: walk.onStep,
                  onCompleted: walk.onCompleted,
                ),
            ],
          );
        },
      ),
    );
  }

  /// The yard, a home column and the four start squares are coloured.
  bool _onColor(LudoBoardTokenView token) {
    final square = board.globalSquare(token.color, token.progress);
    return square == null || square % 13 == 0;
  }

  static int _baseIndex(String tokenId) {
    final value = int.tryParse(tokenId.split('-').last) ?? 1;
    return (value - 1).clamp(0, 3).toInt();
  }
}

class _PlacedToken extends StatelessWidget {
  const _PlacedToken({
    super.key,
    required this.token,
    required this.count,
    required this.countLeft,
    required this.scale,
    required this.center,
    required this.tokenSize,
    required this.onColor,
  });

  final LudoBoardTokenView token;
  final int count;
  final bool countLeft;
  final double scale;
  final Offset center;
  final double tokenSize;
  final bool onColor;

  @override
  Widget build(BuildContext context) {
    // Movable tokens stand in a bigger box (touch target), whatever their size.
    final box = token.isSelectable ? math.max(tokenSize, LudoBoard.minHit) : tokenSize;
    final grow = (box - tokenSize) / 2;
    return AnimatedPositioned(
      // Positions come from the presented snapshot and change only when a
      // scene lands; this short ease covers stack re-fanning and resync snaps.
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      left: center.dx - tokenSize / 2 - grow,
      top: center.dy - tokenSize * LudoBoard.pinAnchor - grow,
      width: box,
      height: box,
      child: LudoTokenPiece(
        hitSize: box,
        color: token.color,
        size: tokenSize,
        baseIndex: token.baseIndex,
        highlighted: token.highlighted,
        pending: token.pending,
        finished: token.finished,
        onColor: onColor,
        scale: scale,
        count: count,
        countLeft: countLeft,
        onTap: token.onTap,
      ),
    );
  }
}

/// Walks a token along [cells], hopping once per cell, and reports when done.
class _WalkingToken extends StatefulWidget {
  const _WalkingToken({
    super.key,
    required this.token,
    required this.baseIndex,
    required this.cells,
    required this.startScale,
    required this.endScale,
    required this.duration,
    required this.tokenSize,
    required this.lift,
    this.onStep,
    this.onCompleted,
  });

  final LudoToken token;
  final int baseIndex;
  final List<Offset> cells;

  /// Smaller where it leaves, or joins, other colours on a square.
  final double startScale;
  final double endScale;
  final Duration duration;
  final double tokenSize;
  final double lift;
  final void Function(int hop)? onStep;
  final VoidCallback? onCompleted;

  @override
  State<_WalkingToken> createState() => _WalkingTokenState();
}

class _WalkingTokenState extends State<_WalkingToken> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _landed = 0;
  bool _reported = false;

  int get _hops => math.max(widget.cells.length - 1, 0);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(_reportLandings)
      ..addStatusListener(_onStatus)
      ..forward();
  }

  void _reportLandings() {
    if (_hops == 0) return;
    final landed = (_controller.value * _hops).floor();
    while (_landed < landed) {
      _landed++;
      widget.onStep?.call(_landed);
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _reported) return;
    _reported = true;
    while (_landed < _hops) {
      _landed++;
      widget.onStep?.call(_landed);
    }
    widget.onCompleted?.call();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_reportLandings)
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final token = widget.token;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final cells = widget.cells;
        if (cells.isEmpty) return const SizedBox.shrink();
        final hops = _hops;
        final t = _controller.value * hops;
        final index = t.floor().clamp(0, math.max(hops - 1, 0)).toInt();
        final f = hops == 0 ? 1.0 : (t - index).clamp(0.0, 1.0);
        final from = cells[index];
        final to = cells[math.min(index + 1, cells.length - 1)];
        final arc = math.sin(math.pi * f);
        final grown = index == 0 ? widget.startScale + (1 - widget.startScale) * f : 1.0;
        final shrunk = index == hops - 1 || hops == 0 ? 1 + (widget.endScale - 1) * f : 1.0;
        final center = Offset.lerp(from, to, Curves.easeInOut.transform(f))! - Offset(0, widget.lift * arc);
        return Positioned(
          left: center.dx - widget.tokenSize / 2,
          top: center.dy - widget.tokenSize * LudoBoard.pinAnchor,
          width: widget.tokenSize,
          height: widget.tokenSize,
          child: Transform.scale(scale: math.min(grown, shrunk), alignment: LudoTokenPiece.tipAlignment, child: child),
        );
      },
      child: IgnorePointer(
        child: LudoTokenPiece(
          color: token.color,
          size: widget.tokenSize,
          baseIndex: widget.baseIndex,
          finished: token.state == LudoTokenState.finished,
        ),
      ),
    );
  }
}

/// A captured token is bumped (it squashes and hops aside, with a small burst)
/// and pulls a face: it shivers wide-eyed, staggers a few confused steps with
/// rolling eyes and stars round its head, crouches, then turns once over in an
/// arc to its yard slot and lands with two small bounces. Takes just the admin's
/// "send-back" time.
class _CaptureFlight extends StatefulWidget {
  const _CaptureFlight({
    super.key,
    required this.token,
    required this.from,
    required this.fromScale,
    required this.to,
    required this.duration,
    required this.tokenSize,
    required this.lift,
    this.onCompleted,
  });

  final LudoBoardTokenView token;
  final Offset from;
  final double fromScale;
  final Offset to;
  final Duration duration;
  final double tokenSize;
  final double lift;
  final VoidCallback? onCompleted;

  @override
  State<_CaptureFlight> createState() => _CaptureFlightState();
}

class _CaptureFlightState extends State<_CaptureFlight> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_reported) {
          _reported = true;
          widget.onCompleted?.call();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final total = LudoMotion.captureHit + LudoMotion.captureFlight;
        final hitShare = total == Duration.zero ? 0.0 : LudoMotion.captureHit.inMicroseconds / total.inMicroseconds;
        final value = _controller.value;
        final calm = MediaQuery.of(context).disableAnimations;

        // Bumped, shocked, staggering, crouching (never too short to be seen),
        // then on the way home.
        final leaves = math.max(hitShare, 0.3);
        final bumped = leaves * 0.24;
        final shocked = leaves * 0.4;
        final staggered = leaves * 0.86;
        double part(double from, double to) => ((value - from) / (to - from)).clamp(0.0, 1.0);
        final hit = part(0, bumped);
        final shock = part(bumped, shocked);
        final stagger = part(shocked, staggered);
        final crouch = part(staggered, leaves);
        final f = part(leaves, 1);

        // The flight, then two bounces in the yard, the second smaller.
        const landed = 0.7;
        final flown = (f / landed).clamp(0.0, 1.0);
        final after = ((f - landed) / (1 - landed)).clamp(0.0, 1.0);
        final bounce = after < 0.6 ? math.sin(math.pi * after / 0.6) : 0.4 * math.sin(math.pi * (after - 0.6) / 0.4);

        final cell = widget.tokenSize / LudoBoardGeometry.token;
        // Thrown a square away from its yard, clear of the token that hit it;
        // the other way when that would leave the board.
        final away = widget.from.dx < widget.to.dx ? -1.0 : 1.0;
        final reach = widget.from.dx / cell + away * 1.7;
        final side = reach < 0.2 || reach > LudoBoardGeometry.gridSize - 0.2 ? -away : away;
        final aside = calm ? Offset.zero : Offset(side * cell * 1.05 * Curves.easeOut.transform(hit), 0);
        // Confused: a shiver, then four small steps this way and that, each
        // shorter than the last; it ends where it was thrown.
        const steps = 4;
        final reel = math.sin(stagger * math.pi * steps) * (1 - 0.45 * stagger);
        final shiver = math.sin(shock * math.pi * 8) * math.sin(math.pi * shock);
        final wander = calm ? Offset.zero : Offset(cell * (0.34 * side * reel + 0.06 * shiver), 0);
        final step = stagger > 0 && stagger < 1 ? math.sin(stagger * math.pi * steps * 2).abs() : 0.0;
        final start = widget.from + aside + wander;
        final up = calm
            ? widget.lift * math.sin(math.pi * flown)
            : widget.lift * (0.45 * math.sin(math.pi * hit) + 0.14 * step + 1.5 * math.sin(math.pi * flown) + 0.35 * bounce);
        final center = Offset.lerp(start, widget.to, Curves.easeInOut.transform(flown))! - Offset(0, up);

        // Squashed by the hit, leaning late behind its steps, crouching before
        // the jump, one whole turn in the air.
        final squash = calm ? 0.0 : 0.38 * math.sin(math.pi * hit) + 0.3 * math.sin(math.pi * crouch) + 0.14 * bounce;
        final wobble = side * -0.42 * math.sin(stagger * math.pi * steps - 0.7) * math.sin(math.pi * stagger) + 0.08 * shiver;
        final spin = side * -2 * math.pi * Curves.easeInOut.transform(flown);
        final stars = calm ? 0.0 : math.min(1.0, stagger * 5) * (1 - after);

        final piece = Transform.scale(
          scaleX: 1 + squash * 0.6,
          scaleY: 1 - squash,
          alignment: LudoTokenPiece.tipAlignment,
          child: Transform.rotate(
            angle: calm ? 0 : wobble,
            alignment: LudoTokenPiece.tipAlignment,
            // Turning over, it goes round its own middle.
            child: Transform.rotate(
              angle: calm ? 0 : spin,
              child: CustomPaint(
                foregroundPainter: _DizzyFace(
                  opacity: calm ? 0 : math.min(1.0, hit * 3) * (1 - after),
                  shock: 1 - stagger.clamp(0.0, 0.15) / 0.15,
                  roll: (stagger + flown * 0.6) * 2.5,
                ),
                child: child,
              ),
            ),
          ),
        );
        return Positioned(
          left: center.dx - widget.tokenSize / 2,
          top: center.dy - widget.tokenSize * LudoBoard.pinAnchor,
          width: widget.tokenSize,
          height: widget.tokenSize,
          child: CustomPaint(
            painter: _DizzyStars(turn: value * 2.6, opacity: stars, front: false),
            foregroundPainter: _DizzyStars(turn: value * 2.6, opacity: stars, front: true, burst: calm ? 1 : hit),
            child: Transform.scale(
              scale: widget.fromScale + (1 - widget.fromScale) * hit,
              alignment: LudoTokenPiece.tipAlignment,
              child: piece,
            ),
          ),
        );
      },
      child: IgnorePointer(
        child: LudoTokenPiece(
          color: widget.token.color,
          size: widget.tokenSize,
          baseIndex: widget.token.baseIndex,
          onColor: true, // it flies over its yard, and lands there
        ),
      ),
    );
  }
}

/// The hit token's face: wide eyes and an open mouth in shock, then pupils
/// rolling round, each eye its own way.
class _DizzyFace extends CustomPainter {
  const _DizzyFace({required this.opacity, required this.shock, required this.roll});
  final double opacity;

  /// 1 = shocked (small pupils, big eyes), 0 = dizzy.
  final double shock;

  /// Turns the pupils have made.
  final double roll;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final w = size.width;
    final dark = Paint()..color = const Color(0xFF16202E).withValues(alpha: opacity);
    final white = Paint()..color = Colors.white.withValues(alpha: opacity);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, w * 0.03)
      ..color = dark.color;
    final eye = w * (0.105 + 0.02 * shock);
    for (final s in const [-1.0, 1.0]) {
      final at = Offset(w * (0.5 + 0.115 * s), size.height * 0.25);
      final pupil = Offset.fromDirection(s * roll * math.pi * 2, eye * 0.48 * (1 - shock));
      canvas
        ..drawCircle(at, eye, white)
        ..drawCircle(at, eye, edge)
        ..drawCircle(at + pupil, eye * (0.48 - 0.16 * shock), dark);
    }
    final mouth = Rect.fromCenter(center: Offset(w * 0.5, size.height * 0.435), width: w * 0.1, height: w * (0.05 + 0.06 * shock));
    canvas.drawOval(mouth, dark);
  }

  @override
  bool shouldRepaint(covariant _DizzyFace old) => old.opacity != opacity || old.shock != shock || old.roll != roll;
}

/// Three little gold stars going round a dizzy token's head: those at the back
/// are drawn behind it ([front] false), the others over it.
class _DizzyStars extends CustomPainter {
  const _DizzyStars({required this.turn, required this.opacity, required this.front, this.burst = 1});

  /// Turns made so far.
  final double turn;
  final double opacity;
  final bool front;

  /// The hit's little burst, 0..1 (1 = over).
  final double burst;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    if (burst > 0 && burst < 1) {
      final middle = Offset(w * 0.5, size.height * 0.45);
      final ray = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.05
        ..color = const Color(0xFFFFC83D).withValues(alpha: 1 - burst);
      for (var i = 0; i < 8; i++) {
        final d = Offset.fromDirection(i * math.pi / 4 + 0.2);
        canvas.drawLine(middle + d * w * (0.34 + 0.2 * burst), middle + d * w * (0.44 + 0.3 * burst), ray);
      }
    }
    if (opacity <= 0) return;
    final fill = Paint()..color = const Color(0xFFFFC83D).withValues(alpha: opacity);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, w * 0.03)
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF16202E).withValues(alpha: opacity);
    for (var i = 0; i < 3; i++) {
      final a = (turn + i / 3) * math.pi * 2;
      if ((math.sin(a) >= 0) != front) continue;
      final at = Offset(w * (0.5 + 0.44 * math.cos(a)), size.height * (-0.04 + 0.1 * math.sin(a)));
      final star = Path();
      for (var p = 0; p < 10; p++) {
        final radius = w * (p.isEven ? 0.13 : 0.06);
        final b = -math.pi / 2 + p * math.pi / 5;
        final point = at + Offset(radius * math.cos(b), radius * math.sin(b));
        p == 0 ? star.moveTo(point.dx, point.dy) : star.lineTo(point.dx, point.dy);
      }
      star.close();
      canvas
        ..drawPath(star, edge)
        ..drawPath(star, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _DizzyStars old) => old.turn != turn || old.opacity != opacity || old.burst != burst;
}
