import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:friends_game_app/features/match/application/match_reactions_controller.dart';

/// A reaction over a player's seat. Each emoji has its own short animation
/// (👍 bounces, 😂 wobbles, 😡 shakes and glows red, 😮 pops big, 🎉 bursts,
/// 🙏 rises and settles); a phrase pops up as a speech bubble. It fades out
/// just before the reaction leaves ([MatchReactionsController.visibleFor]).
/// A new key (the reaction's seq) plays it again. A plain fade when the phone
/// asks for less motion.
class ReactionBubble extends StatefulWidget {
  const ReactionBubble({super.key, required this.text, this.compact = false});

  /// What was sent: an emoji or a phrase, as shown.
  final String text;

  /// Smaller, for tight seats.
  final bool compact;

  @override
  State<ReactionBubble> createState() => _ReactionBubbleState();
}

class _ReactionBubbleState extends State<ReactionBubble> with SingleTickerProviderStateMixin {
  static final _total = MatchReactionsController.visibleFor.inMilliseconds.toDouble();
  static const _popMs = 260.0;
  static const _playMs = 950.0;
  static const _fadeMs = 350.0;
  static const _burstColors = [Color(0xFFE8453C), Color(0xFF2F7DE1), Color(0xFF2EA866), Color(0xFFF2B630)];

  late final AnimationController _clock = AnimationController(vsync: this, duration: MatchReactionsController.visibleFor)..forward();
  late MatchReaction? _reaction = _find(widget.text);

  static MatchReaction? _find(String text) => MatchReaction.values.where((r) => r.isEmoji && r.display == text).firstOrNull;

  @override
  void didUpdateWidget(covariant ReactionBubble old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _reaction = _find(widget.text);
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final reaction = _reaction;
    final content = reaction == null ? _phrase() : _emoji();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _clock,
        child: content,
        builder: (context, child) {
          final ms = _clock.value * _total;
          final fadeIn = (ms / 160).clamp(0.0, 1.0);
          final fadeOut = ((_total - ms) / _fadeMs).clamp(0.0, 1.0);
          final opacity = math.min(fadeIn, fadeOut);
          if (still) return Opacity(opacity: opacity, child: child);

          final pop = Curves.easeOutBack.transform((ms / _popMs).clamp(0.0, 1.0));
          final p = ((ms - _popMs) / _playMs).clamp(0.0, 1.0); // after the pop
          final ease = 1 - p; // the motion dies down
          var scale = 0.3 + 0.7 * pop;
          var dx = 0.0;
          var dy = 0.0;
          var turn = 0.0;
          var glow = 0.0;
          switch (reaction) {
            case MatchReaction.thumbsUp: // two bounces
              dy = -math.sin(p * math.pi * 2).abs() * 10 * ease;
            case MatchReaction.laugh: // wobble
              turn = math.sin(p * math.pi * 6) * 0.21 * ease;
            case MatchReaction.angry: // shake, red glow
              dx = math.sin(p * math.pi * 8) * 6 * ease;
              glow = (0.5 + 0.5 * math.sin(p * math.pi * 4)) * ease;
            case MatchReaction.wow: // big pop
              scale *= 1 + 0.6 * (1 - Curves.easeOutCubic.transform((ms / 600).clamp(0.0, 1.0)));
            case MatchReaction.pray: // rises and settles
              dy = -math.sin(p * math.pi) * 10;
            case MatchReaction.party:
              break; // the burst below
            default: // a phrase or GG: slides up into place
              dy = 10 * (1 - Curves.easeOut.transform((ms / _popMs).clamp(0.0, 1.0)));
          }

          Widget shown = child!;
          if (glow > 0) {
            shown = DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: const Color(0xFFE8453C).withValues(alpha: 0.65 * glow), blurRadius: 18, spreadRadius: 2)],
              ),
              child: shown,
            );
          }
          shown = Transform.translate(
            offset: Offset(dx, dy),
            child: Transform.rotate(angle: turn, child: Transform.scale(scale: scale, child: shown)),
          );
          if (reaction == MatchReaction.party && p > 0 && p < 1) {
            final reach = (widget.compact ? 20.0 : 30.0) * Curves.easeOutCubic.transform(p);
            shown = Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
              for (var i = 0; i < 8; i++)
                Transform.translate(
                  offset: Offset(math.cos(i * math.pi / 4) * reach, math.sin(i * math.pi / 4) * reach),
                  child: Opacity(
                    opacity: ease,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: _burstColors[i % _burstColors.length], shape: BoxShape.circle),
                    ),
                  ),
                ),
              shown,
            ]);
          }
          return Opacity(opacity: opacity, child: shown);
        },
      ),
    );
  }

  /// A large emoji, no box: a soft shadow keeps it readable on any board.
  Widget _emoji() => Text(
        widget.text,
        maxLines: 1,
        style: TextStyle(
          fontSize: widget.compact ? 22 : 30,
          height: 1.1,
          shadows: [Shadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 6, offset: const Offset(0, 2))],
        ),
      );

  /// A phrase (or GG) in a small white speech bubble.
  Widget _phrase() => Container(
        padding: EdgeInsets.symmetric(horizontal: widget.compact ? 7 : 10, vertical: widget.compact ? 3 : 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8)],
        ),
        child: Text(
          widget.text,
          maxLines: 1,
          style: TextStyle(fontSize: widget.compact ? 11.5 : 12.5, fontWeight: FontWeight.w800, color: const Color(0xFF16202E)),
        ),
      );
}
