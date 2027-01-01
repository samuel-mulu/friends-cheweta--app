import 'dart:math' as math;
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:friends_game_app/features/dama/application/dama_selection.dart';
import 'package:friends_game_app/features/dama/domain/dama_models.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_paint.dart';
import 'package:friends_game_app/features/match/presentation/widgets/celebration.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// The Dama board. Draws the server's board; when a new move arrives the piece
/// travels its path hop by hop and each captured piece fades as it is jumped.
/// Taps are reported as squares; the picker decides what they mean.
///
/// No move hints: it never marks which pieces can move or where they can go.
/// Only the player's own picks show (the tapped piece and, in a multi-capture,
/// the landing squares chosen so far), plus the last move. The one exception
/// is free capture, where [canCapture] rings the pieces that could capture.
class DamaBoard extends StatefulWidget {
  const DamaBoard({
    super.key,
    required this.board,
    required this.version,
    required this.flipped,
    this.lastMove,
    this.lastMovePromoted = false,
    this.selection = DamaSelection.none,
    this.pending,
    this.canCapture = const {},
    this.claimTarget,
    this.claimed,
    this.onTapSquare,
    this.onHop,
    this.hopMs = 230,
  });

  final String board;
  final int version;
  final bool flipped;
  final DamaMove? lastMove;
  final bool lastMovePromoted;
  final DamaSelection selection;

  /// Free capture: jumps I already made in a multi-capture that is still open
  /// (or on its way to the server). Shown as played; the pieces taken stay
  /// faint until the move ends, since they still block.
  final DamaMove? pending;

  /// Pieces to ring because they can capture (free capture only).
  final Set<int> canCapture;

  /// The opponent's piece I picked as the one that forgot to capture.
  final int? claimTarget;

  /// The last piece taken by a claim: it shakes and goes when [seq] changes.
  final ({int square, DamaPiece piece, int seq})? claimed;
  final ValueChanged<int>? onTapSquare;

  /// Each landing during a move animation (true when that hop captured).
  final void Function(bool capture)? onHop;
  final int hopMs;

  @override
  State<DamaBoard> createState() => _DamaBoardState();
}

class _DamaBoardState extends State<DamaBoard> with TickerProviderStateMixin {
  late final AnimationController _move = AnimationController(vsync: this);

  late final AnimationController _claim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));

  /// Board before the animating move (pieces are drawn from it until it ends).
  String? _fromBoard;
  DamaMove? _animating;
  int _lastHop = 0;

  /// Hops of [_animating] already shown (an open multi-capture goes on from there).
  int _startHop = 0;
  int? _crownBurstSquare;
  int _crownBurstSeq = 0;

  @override
  void initState() {
    super.initState();
    _move.addListener(_onTick);
    _move.addStatusListener((status) {
      if (status == AnimationStatus.completed) _finishMove();
    });
  }

  @override
  void didUpdateWidget(DamaBoard old) {
    super.didUpdateWidget(old);
    if (widget.claimed != null && widget.claimed?.seq != old.claimed?.seq) {
      // The move before it is over: the piece goes from where it landed.
      _move.stop();
      _animating = null;
      _fromBoard = null;
      _claim.forward(from: 0).whenComplete(() {
        if (mounted) setState(() {});
      });
    }
    final move = widget.lastMove;
    final before = old.pending;
    if (widget.version > old.version && move != null && move != old.lastMove && old.board != widget.board) {
      final shown = before != null && move.startsWith(before.path) ? before.path.length - 1 : 0;
      if (shown == move.path.length - 1) {
        // I saw every hop as I made it: let the last one end, then it's done.
        if (_animating == null) _celebrateCrown(move);
      } else {
        // A move arriving mid-animation starts from the board after the previous one.
        _start(move, old.board, shown);
      }
    } else if (widget.pending != before) {
      final pending = widget.pending;
      if (pending != null && (before == null || pending.startsWith(before.path))) {
        _start(pending, widget.board, before == null ? 0 : before.path.length - 1);
      } else {
        // The move was refused: back to the server's board.
        _move.stop();
        _animating = null;
        _fromBoard = null;
      }
    }
  }

  void _start(DamaMove move, String board, int shownHops) {
    _fromBoard = board;
    _animating = move;
    _startHop = shownHops;
    _lastHop = shownHops;
    _move
      ..duration = Duration(milliseconds: widget.hopMs * (move.path.length - 1 - shownHops))
      ..forward(from: 0);
  }

  void _celebrateCrown(DamaMove? move) {
    if (move != null && widget.lastMovePromoted && widget.lastMove == move) {
      _crownBurstSquare = move.to;
      _crownBurstSeq++;
    }
  }

  void _onTick() {
    final move = _animating;
    if (move == null) return;
    final hops = move.path.length - 1;
    final reached = (_startHop + _move.value * (hops - _startHop)).floor().clamp(0, hops);
    while (_lastHop < reached) {
      _lastHop++;
      widget.onHop?.call(move.isCapture); // in a capture every hop takes a piece
    }
  }

  void _finishMove() {
    final move = _animating;
    setState(() {
      _celebrateCrown(move);
      _animating = null;
      _fromBoard = null;
    });
  }

  @override
  void dispose() {
    _move.dispose();
    _claim.dispose();
    super.dispose();
  }

  Widget _takeBubble(BuildContext context, DamaBoardGeometry g, int target, double size) {
    // A little wider than a square; on the edge files it stays on the board.
    final width = g.cell * 1.5;
    final center = g.center(target);
    return Positioned(
      left: (center.dx - width / 2).clamp(0.0, size - width),
      top: center.dy - g.cell / 2,
      width: width,
      height: g.cell,
      child: _buildTake(context, g.cell, widget.onTapSquare == null ? null : () => widget.onTapSquare!(target)),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final size = math.min(constraints.maxWidth, constraints.maxHeight);
          final geometry = DamaBoardGeometry(size: size, flipped: widget.flipped);
          return SizedBox.square(
            dimension: size,
            child: Stack(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) {
                    final square = geometry.squareAt(details.localPosition);
                    if (square != null) widget.onTapSquare?.call(square);
                  },
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: Size.square(size),
                      painter: _DamaBoardPainter(
                        geometry: geometry,
                        board: _fromBoard ?? widget.board,
                        animating: _animating,
                        startHop: _startHop,
                        progress: _move,
                        pending: widget.pending,
                        canCapture: widget.canCapture,
                        claimTarget: widget.claimTarget,
                        claimed: _claim.isAnimating ? widget.claimed : null,
                        claimProgress: _claim,
                        still: MediaQuery.disableAnimationsOf(context),
                        selection: widget.selection,
                        lastMove: _animating == null ? widget.lastMove : null,
                      ),
                    ),
                  ),
                ),
                if (widget.claimTarget case final target?) _takeBubble(context, geometry, target, size),
                if (_crownBurstSquare case final square?)
                  Positioned.fromRect(
                    rect: Rect.fromCenter(center: geometry.center(square), width: geometry.cell * 4, height: geometry.cell * 4),
                    child: Confetti(key: ValueKey('crown-$_crownBurstSeq'), seed: _crownBurstSeq, count: 24),
                  ),
              ],
            ),
          );
        },
      );
}

/// "Take", on the piece I picked: a second tap on it (or the piece) claims it.
Widget _buildTake(BuildContext context, double cell, VoidCallback? onTap) => Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Container(
            height: cell * 0.56,
            padding: EdgeInsets.symmetric(horizontal: cell * 0.14),
            decoration: BoxDecoration(
              color: const Color(0xFFC62828),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white, width: 1.4),
              boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 2))],
            ),
            child: FittedBox(
              child: Text(
                context.l10n.damaClaimTake,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ),
      ),
    );

class _DamaBoardPainter extends CustomPainter {
  _DamaBoardPainter({
    required this.geometry,
    required this.board,
    required this.animating,
    required this.startHop,
    required this.progress,
    required this.pending,
    required this.canCapture,
    required this.claimTarget,
    required this.claimed,
    required this.claimProgress,
    required this.still,
    required this.selection,
    required this.lastMove,
  }) : super(repaint: Listenable.merge([progress, claimProgress]));

  final DamaBoardGeometry geometry;
  final String board;
  final DamaMove? animating;
  final int startHop;
  final Animation<double> progress;
  final DamaMove? pending;
  final Set<int> canCapture;
  final int? claimTarget;
  final ({int square, DamaPiece piece, int seq})? claimed;
  final Animation<double> claimProgress;

  /// Reduced motion: no shaking.
  final bool still;
  final DamaSelection selection;
  final DamaMove? lastMove;

  /// The claimed piece: caught (red ring, shaking), then it shrinks away.
  void _paintClaimed(Canvas canvas, double radius) {
    final gone = claimed!;
    final t = claimProgress.value;
    final leave = Curves.easeIn.transform(((t - 0.6) / 0.4).clamp(0.0, 1.0));
    final shake = still || t > 0.6 ? 0.0 : math.sin(t / 0.6 * math.pi * 8) * geometry.cell * 0.07;
    final center = geometry.center(gone.square) + Offset(shake, 0);
    paintDamaPiece(canvas, center, radius * (1 - 0.8 * leave), gone.piece, opacity: 1 - leave);
    _ring(canvas, center, radius * (1.16 + 0.4 * leave), DamaPalette.claim.withValues(alpha: 1 - leave));
  }

  void _ring(Canvas canvas, Offset center, double radius, Color color) => canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = geometry.cell * 0.09
          ..color = color,
      );

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    paintDamaBoard(canvas, g);
    final radius = g.cell * 0.4;

    if (lastMove case final move?) {
      final tint = Paint()..color = DamaPalette.lastMove;
      for (final square in move.path) {
        canvas.drawRect(g.squareRect(square).deflate(g.cell * 0.04), tint);
      }
    }

    // The move on its way, or an open multi-capture resting on its last landing.
    final moving = animating ?? pending;
    final hops = moving == null ? 0 : moving.path.length - 1;
    final t = animating == null ? hops.toDouble() : startHop + progress.value * (hops - startHop);

    for (var square = 0; square < 64; square++) {
      final piece = DamaPiece.fromCell(board[square]);
      if (piece == null || (moving != null && square == moving.from)) continue;
      var opacity = 1.0;
      if (moving != null) {
        final index = moving.captured.indexOf(square);
        // The i-th captured piece fades during hop i+1 (it stays until jumped).
        if (index >= 0) opacity = math.max(pending == null ? 0.0 : 0.25, 1 - (t - index).clamp(0.0, 1.0));
      }
      paintDamaPiece(canvas, g.center(square), radius, piece, opacity: opacity);
    }

    // Until I pick a piece: which ones can capture.
    if (moving == null && selection.isEmpty) {
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = g.cell * 0.08
        ..color = DamaPalette.target;
      for (final square in canCapture) {
        canvas.drawCircle(g.center(square), radius * 1.16, ring);
      }
    }

    if (pending != null && animating == null) {
      canvas.drawCircle(
        g.center(pending!.to),
        radius * 1.16,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = g.cell * 0.08
          ..color = DamaPalette.target,
      );
    } else if (pending != null) {
      // The piece is on its way: no ring until it lands.
    } else if (selection.from case final from?) {
      canvas.drawCircle(
        g.center(from),
        radius * 1.16,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = g.cell * 0.08
          ..color = DamaPalette.target,
      );
      // Landing squares the player already chose in a multi-capture.
      for (final step in selection.steps) {
        canvas.drawCircle(g.center(step), radius * 0.3, Paint()..color = DamaPalette.target.withValues(alpha: 0.8));
      }
    }

    if (claimTarget case final target?) _ring(canvas, g.center(target), radius * 1.16, DamaPalette.claim);
    if (claimed != null) _paintClaimed(canvas, radius);

    if (moving != null) {
      final piece = DamaPiece.fromCell(board[moving.from]);
      if (piece != null) {
        final hop = t.floor().clamp(0, hops - 1);
        final local = Curves.easeInOut.transform((t - hop).clamp(0.0, 1.0).toDouble());
        final a = g.center(moving.path[hop]);
        final b = g.center(moving.path[hop + 1]);
        // A small arc while the piece is lifted off the board.
        final lift = math.sin(local * math.pi);
        final position = Offset.lerp(a, b, local)! - Offset(0, g.cell * 0.18 * lift);
        paintDamaPiece(canvas, position, radius * (1 + 0.08 * lift), piece, lift: lift);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DamaBoardPainter old) =>
      old.board != board ||
      old.animating != animating ||
      old.startHop != startHop ||
      old.pending != pending ||
      !setEquals(old.canCapture, canCapture) ||
      old.claimTarget != claimTarget ||
      old.claimed != claimed ||
      old.selection != selection ||
      old.lastMove != lastMove ||
      old.geometry.size != geometry.size ||
      old.geometry.flipped != geometry.flipped;
}
