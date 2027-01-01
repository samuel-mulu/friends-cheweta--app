import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:friends_game_app/core/widgets/animated_emoji.dart';
import 'package:friends_game_app/features/match/application/match_reactions_controller.dart';

/// A reaction over a player's seat: a moving emoji that pops in, or a phrase in
/// a speech bubble. It fades out just before the reaction leaves
/// ([MatchReactionsController.visibleFor]). A new key (the reaction's seq)
/// plays it again. A plain fade when the phone asks for less motion.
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
  static const _fadeMs = 350.0;

  late final AnimationController _clock = AnimationController(vsync: this, duration: MatchReactionsController.visibleFor)..forward();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final emoji = AnimatedEmojis.assetOf(widget.text) != null;
    final content = emoji ? _emoji() : _phrase();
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
          // A phrase also slides up into place.
          final dy = emoji ? 0.0 : 10 * (1 - Curves.easeOut.transform((ms / _popMs).clamp(0.0, 1.0)));
          final shown = Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(scale: 0.3 + 0.7 * pop, child: child),
          );
          return Opacity(opacity: opacity, child: shown);
        },
      ),
    );
  }

  /// A large emoji, no box. It may reach past a tight seat.
  Widget _emoji() => AnimatedEmoji(widget.text, size: widget.compact ? 44 : 56);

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
