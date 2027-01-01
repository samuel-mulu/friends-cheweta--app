import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:friends_game_app/features/match/presentation/widgets/reaction_bubble.dart';
import 'package:friends_game_app/features/match/presentation/widgets/signal_bars.dart';
import 'package:friends_game_app/features/match/presentation/widgets/voice_controls.dart';
import 'package:friends_game_app/features/dama/domain/dama_models.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_paint.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// One player's bar: piece colour, name, pieces taken, the move clock (a ring
/// that empties while it is their move), away strikes and a live reaction.
class DamaSeat extends StatelessWidget {
  const DamaSeat({
    super.key,
    required this.name,
    required this.color,
    required this.isMe,
    required this.active,
    required this.captured,
    this.turnEndsAt,
    this.turnSeconds = 40,
    this.fast = false,
    this.strikes = 0,
    this.maxStrikes = 3,
    this.reaction,
    this.reactionSeq = 0,
    this.onWarningSecond,
    this.userId,
  });

  /// Whose seat (their connection bars); null shows none.
  final String? userId;
  final String name;
  final DamaColor color;
  final bool isMe;
  final bool active;
  final int captured;
  final DateTime? turnEndsAt;
  final int turnSeconds;

  /// The clock runs at double speed: I took a piece and could take more.
  final bool fast;
  final int strikes;
  final int maxStrikes;
  final String? reaction;
  final int reactionSeq;

  /// Called once per second during the last seconds of this player's clock.
  final VoidCallback? onWarningSecond;

  @override
  Widget build(BuildContext context) {
    final label = isMe ? context.l10n.commonYou : name;
    return Semantics(
      label: [context.l10n.damaSeatLabel(label, color.label, captured), if (active) context.l10n.toMove].join(', '),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: active ? 0.35 : 0.2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: active ? DamaPalette.goldLight : Colors.white.withValues(alpha: 0.08), width: active ? 1.6 : 1),
        ),
        child: Row(children: [
          SizedBox.square(
            dimension: 46,
            child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
              if (active && turnEndsAt != null) _ClockRing(endsAt: turnEndsAt!, seconds: turnSeconds, fast: fast, onWarningSecond: onWarningSecond),
              CustomPaint(size: const Size.square(34), painter: _PieceIcon(color)),
              if (active && fast)
                Positioned(
                  right: -6,
                  bottom: -3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(color: DamaPalette.mustCapture, borderRadius: BorderRadius.circular(999)),
                    child: const Text('2×', textScaler: TextScaler.noScaling, style: TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w900)),
                  ),
                ),
              if (reaction != null)
                Positioned(
                  top: -2,
                  child: ReactionBubble(key: ValueKey(reactionSeq), text: reaction!, compact: true),
                ),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: active ? FontWeight.w800 : FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 6),
                PlayerSignal(userId: userId),
                PlayerVoice(userId: userId, isMe: isMe),
              ]),
              const SizedBox(height: 2),
              Row(children: [
                Text(color.label, style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12)),
                if (strikes > 0) ...[
                  const SizedBox(width: 8),
                  for (var i = 0; i < maxStrikes; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Icon(Icons.circle, size: 7, color: i < strikes ? const Color(0xFFFF7A45) : Colors.white24),
                    ),
                ],
              ]),
            ]),
          ),
          _Taken(count: captured, opponent: color.opponent),
        ]),
      ),
    );
  }
}

/// Pieces taken from the opponent: a small stack and the number.
class _Taken extends StatelessWidget {
  const _Taken({required this.count, required this.opponent});
  final int count;
  final DamaColor opponent;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        CustomPaint(size: const Size.square(20), painter: _PieceIcon(opponent)),
        const SizedBox(width: 4),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
          child: Text(
            '×$count',
            key: ValueKey(count),
            style: const TextStyle(color: DamaPalette.goldLight, fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
      ]);
}

class _PieceIcon extends CustomPainter {
  const _PieceIcon(this.color);
  final DamaColor color;
  @override
  void paint(Canvas canvas, Size size) =>
      paintDamaPiece(canvas, size.center(Offset.zero) - Offset(0, size.height * 0.04), size.shortestSide * 0.42, DamaPiece(color));
  @override
  bool shouldRepaint(covariant _PieceIcon old) => old.color != color;
}

class _ClockRing extends StatefulWidget {
  const _ClockRing({required this.endsAt, required this.seconds, required this.fast, this.onWarningSecond});
  final DateTime endsAt;
  final int seconds;
  final bool fast;
  final VoidCallback? onWarningSecond;
  @override
  State<_ClockRing> createState() => _ClockRingState();
}

class _ClockRingState extends State<_ClockRing> {
  Timer? _timer;
  int _lastWarned = -1;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) return;
      final left = widget.endsAt.difference(DateTime.now()).inMilliseconds;
      final second = (left / 1000).ceil();
      if (second <= 5 && second > 0 && second != _lastWarned) {
        _lastWarned = second;
        widget.onWarningSecond?.call();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.endsAt.difference(DateTime.now()).inMilliseconds / 1000;
    final fraction = (left / math.max(widget.seconds, 1)).clamp(0.0, 1.0).toDouble();
    return CustomPaint(size: const Size.square(46), painter: _RingPainter(fraction, fast: widget.fast));
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.fraction, {required this.fast});
  final double fraction;
  final bool fast;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2);
    canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white12);
    final color = fraction > 0.33 && !fast ? DamaPalette.goldLight : const Color(0xFFFF7A45);
    canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * fraction,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = color);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.fraction != fraction || old.fast != fast;
}
