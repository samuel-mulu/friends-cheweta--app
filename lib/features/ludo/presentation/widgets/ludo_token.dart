import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_board_geometry.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Map-pin style token: white pin, colored core, dark outline, standing in an
/// open ring in its square (nothing filled, so a safe star shows through).
/// Readable on both colored yards and white track cells. Movable tokens bob and show a
/// pulsing ring on the cell so "what can I tap" is obvious at a glance.
class LudoTokenPiece extends StatefulWidget {
  const LudoTokenPiece({
    super.key,
    required this.color,
    required this.size,
    required this.baseIndex,
    this.highlighted = false,
    this.pending = false,
    this.finished = false,
    this.scale = 1,
    this.count = 1,
    this.countLeft = false,
    this.onColor = false,
    this.onTap,
    double? hitSize,
  }) : hitSize = hitSize ?? size;

  final LudoColor color;
  final double size;
  final int baseIndex;
  final bool highlighted;
  final bool pending;
  final bool finished;

  /// Smaller beside other colours on one square; its tip stays where it is.
  final double scale;

  /// Tokens of this colour on the square, as a number on the pin when over 1.
  final int count;

  /// The number goes to the head's left, away from a pin standing at its right.
  final bool countLeft;

  /// The square under it is coloured: a movable token's ring pulses white
  /// there, and in the player's colour on a white square.
  final bool onColor;
  final VoidCallback? onTap;

  /// Where the pin meets its cell: scaling keeps this point still.
  static const tipAlignment = Alignment(0, 0.44); // 0.72 of the height

  /// Touch target (>= [size]); the pin is drawn centred inside it.
  final double hitSize;

  @override
  State<LudoTokenPiece> createState() => _LudoTokenPieceState();
}

class _LudoTokenPieceState extends State<LudoTokenPiece> with SingleTickerProviderStateMixin {
  late final AnimationController _bob;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _sync();
  }

  @override
  void didUpdateWidget(covariant LudoTokenPiece oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.highlighted != widget.highlighted || oldWidget.pending != widget.pending) _sync();
  }

  void _sync() {
    if (widget.highlighted && !widget.pending) {
      _bob.repeat();
    } else {
      _bob
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectable = widget.onTap != null && widget.highlighted;
    final l = context.l10n;
    final label = StringBuffer(l.tokenLabel(widget.color.label, widget.baseIndex + 1));
    if (widget.count > 1) label.write(' ×${widget.count}');
    label.write(', ${widget.finished ? l.tokenFinished : widget.pending ? l.tokenPending : selectable ? l.tokenLegal : l.tokenNotSelectable}');

    // It gives a little under my finger.
    final scale = widget.scale * (_pressed ? 0.92 : 1);

    final pin = AnimatedScale(
      scale: scale,
      alignment: LudoTokenPiece.tipAlignment,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _bob,
          builder: (context, _) => CustomPaint(
            painter: _PinPainter(
              color: widget.color,
              highlighted: widget.highlighted,
              pending: widget.pending,
              finished: widget.finished,
              scale: widget.scale,
              count: widget.count,
              countLeft: widget.countLeft,
              onColor: widget.onColor,
              phase: _bob.value,
            ),
          ),
        ),
      ),
    );

    // A token that can't be moved is see-through for touches, so it never
    // swallows a tap meant for a movable token beneath.
    if (!selectable) {
      return Semantics(label: label.toString(), child: IgnorePointer(child: Center(child: pin)));
    }
    return Semantics(
      button: true,
      enabled: true,
      label: label.toString(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap?.call();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: SizedBox.square(dimension: widget.hitSize, child: Center(child: pin)),
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  _PinPainter({
    required this.color,
    required this.highlighted,
    required this.pending,
    required this.finished,
    required this.scale,
    required this.count,
    required this.countLeft,
    required this.onColor,
    required this.phase,
  });

  final LudoColor color;
  final bool highlighted;
  final bool pending;
  final bool finished;
  final double scale;
  final int count;
  final bool countLeft;
  final bool onColor;
  final double phase;

  static const _outline = Color(0xFF16202E);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = math.sin(phase * math.pi * 2);
    final lift = highlighted && !pending ? (0.5 + 0.5 * wave) * h * 0.1 : 0.0;
    // The square's middle: the ring goes round it, the pin's tip stands on it.
    final middle = Offset(w / 2, h * 0.72);
    final tip = middle + Offset(0, h * 0.03);
    final cell = w / LudoBoardGeometry.token;
    final edge = cell * 0.1;
    // Outer edge of the ring, inside the square's lines.
    final ring = cell * (scale < 1 ? 0.33 : 0.4) - edge / 2;

    // An open dark ring, as on the classic board.
    void circle(double radius, double width, Color color) => canvas.drawCircle(
          middle,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = color,
        );
    circle(ring, edge, _outline);
    // A movable token's ring pulses (inside the square too).
    if (highlighted || pending) {
      circle(ring, edge, (onColor ? Colors.white : color.boardColor).withValues(alpha: pending ? 0.8 : 0.35 + 0.35 * wave));
    }

    canvas.save();
    canvas.translate(0, -lift);
    final headCenter = Offset(w / 2, h * 0.29);
    final r = w * 0.265;
    // Teardrop: head circle blended into a point at the tip.
    final pin = Path()
      ..moveTo(tip.dx, tip.dy - h * 0.02)
      ..quadraticBezierTo(headCenter.dx - r * 1.05, headCenter.dy + r * 0.9, headCenter.dx - r, headCenter.dy)
      ..arcToPoint(Offset(headCenter.dx + r, headCenter.dy), radius: Radius.circular(r))
      ..quadraticBezierTo(headCenter.dx + r * 1.05, headCenter.dy + r * 0.9, tip.dx, tip.dy - h * 0.02)
      ..close();
    canvas.drawPath(pin, Paint()..color = Colors.white);
    canvas.drawPath(
      pin,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, w * 0.045)
        ..color = _outline,
    );

    // Flat coloured core.
    final core = r * 0.62;
    canvas.drawCircle(
      headCenter,
      core,
      Paint()..color = color.boardColor,
    );
    canvas.drawCircle(
      headCenter,
      core,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, w * 0.025)
        ..color = _outline,
    );
    if (finished) {
      canvas.drawPath(_star(headCenter, core * 0.7, core * 0.3), Paint()..color = Colors.white);
    }
    if (count > 1) {
      // As big on a smaller pin, so it can still be read.
      final radius = w * 0.15 / scale;
      final at = headCenter + Offset((countLeft ? -1 : 1) * (r * 0.75 + radius * 0.6), -r * 0.45 - radius * 0.45);
      canvas
        ..drawCircle(at, radius, Paint()..color = _outline)
        ..drawCircle(
            at,
            radius,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(1.0, w * 0.03)
              ..color = Colors.white);
      final number = TextPainter(
        text: TextSpan(text: '$count', style: TextStyle(color: Colors.white, fontSize: radius * 1.5, height: 1, fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr,
      )..layout();
      number.paint(canvas, at - Offset(number.width / 2, number.height / 2));
      number.dispose();
    }
    canvas.restore();
  }

  Path _star(Offset c, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset(radius * math.cos(a), radius * math.sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _PinPainter old) =>
      old.color != color ||
      old.highlighted != highlighted ||
      old.pending != pending ||
      old.finished != finished ||
      old.scale != scale ||
      old.count != count ||
      old.countLeft != countLeft ||
      old.onColor != onColor ||
      old.phase != phase;
}
