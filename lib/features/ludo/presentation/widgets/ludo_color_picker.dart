import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_motion.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_accent.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// A Ludo colour as a small token seen from above: the colour, a darker rim
/// and a light inner ring (flat, no gradient).
class LudoColorDot extends StatelessWidget {
  const LudoColorDot({super.key, required this.color, this.size = 22, this.child});
  final LudoColor color;
  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.color,
          shape: BoxShape.circle,
          border: Border.all(color: color.deepColor, width: size * 0.08),
        ),
        child: Container(
          width: size * 0.62,
          height: size * 0.62,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: size * 0.07),
          ),
          child: child,
        ),
      );
}

/// Choose my Ludo colour: Random (the default) or one of the four. In a room,
/// colours someone already has are shown with their initial and can't be
/// picked.
///
/// Three players never choose (the server draws every colour, so nobody can
/// pick the seat after the empty corner): [ludoPlayersChooseColors].
bool ludoPlayersChooseColors(int seats) => seats != 3;

class LudoColorPicker extends StatelessWidget {
  const LudoColorPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.taken = const {},
    this.enabled = true,
  });

  /// Null: Random.
  final LudoColor? selected;
  final ValueChanged<LudoColor?> onChanged;

  /// Colours already taken (in a room), with who has them.
  final Map<LudoColor, String> taken;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final scheme = Theme.of(context).colorScheme;

    Widget chip({required bool picked, required Color edge, required Color fill, required String label, required Widget child, VoidCallback? onTap}) =>
        Semantics(
          button: true,
          selected: picked,
          enabled: onTap != null,
          label: label,
          excludeSemantics: true,
          child: AnimatedContainer(
            duration: AppMotion.state,
            curve: AppMotion.curve,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: edge, width: picked ? 1.5 : 1),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onTap == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        onTap();
                      },
                child: SizedBox(height: 30, child: Center(child: child)),
              ),
            ),
          ),
        );

    final randomPicked = selected == null;
    return Semantics(
      label: context.l10n.roomYourColour,
      child: Row(children: [
        Expanded(
          flex: 2,
          child: chip(
            picked: randomPicked,
            edge: randomPicked ? palette.gold : palette.border,
            fill: randomPicked ? palette.selected : scheme.surface,
            label: context.l10n.colorRandomColour,
            onTap: enabled && !randomPicked ? () => onChanged(null) : null,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.casino_outlined, size: 14, color: randomPicked ? scheme.primary : scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(context.l10n.colorRandom, style: AppType.ui(size: 12, weight: FontWeight.w700, color: randomPicked ? scheme.primary : scheme.onSurface)),
              ]),
            ),
          ),
        ),
        for (final color in LudoColor.values) ...[
          const SizedBox(width: 6),
          Expanded(
            child: Builder(builder: (context) {
              final picked = selected == color;
              final owner = taken[color];
              return Opacity(
                opacity: owner != null ? 0.45 : 1,
                child: chip(
                  picked: picked,
                  edge: picked ? color.color : palette.border,
                  fill: picked ? GameAccent.tint(context, color.color) : scheme.surface,
                  label: owner != null ? context.l10n.colorOwnerHasIt(color.label, owner) : color.label,
                  onTap: enabled && owner == null && !picked ? () => onChanged(color) : null,
                  child: LudoColorDot(
                    color: color,
                    size: 18,
                    child: picked
                        ? const Icon(Icons.check_rounded, size: 12, color: Colors.white)
                        : owner != null
                            ? Text(owner.characters.first.toUpperCase(),
                                style: AppType.ui(size: 9, weight: FontWeight.w800, color: Colors.white))
                            : null,
                  ),
                ),
              );
            }),
          ),
        ],
      ]),
    );
  }
}

/// One line saying what the choice means. 1v1 with a colour: "You ● Red ·
/// your rival ● Yellow". Random: the colours are drawn at the start.
class LudoColorDeal extends StatelessWidget {
  const LudoColorDeal({super.key, required this.selected, this.room = false, this.drawn = false});
  final LudoColor? selected;

  /// A 3–4 player room: the others pick from the colours left.
  final bool room;

  /// Three players: nobody chooses, every colour is drawn.
  final bool drawn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall;
    final strong = AppType.ui(size: 12.5, weight: FontWeight.w700, color: theme.colorScheme.onSurface);
    final color = selected;
    if (drawn) return Text(context.l10n.colorDrawn3, style: style);
    if (color == null) {
      return Text(
        room ? context.l10n.colorRandomRoom : context.l10n.colorRandom1v1,
        style: style,
      );
    }
    return Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 5, runSpacing: 2, children: [
      Text(context.l10n.colorYouPlay, style: style),
      LudoColorDot(color: color, size: 13),
      Text(color.label, style: strong),
      if (room)
        Text(context.l10n.colorOthersPick, style: style)
      else ...[
        Text(context.l10n.colorYourRival, style: style),
        LudoColorDot(color: color.opposite, size: 13),
        Text(color.opposite.label, style: strong),
      ],
    ]);
  }
}

/// A player's colour on their lobby row: "● Red". For someone else in 1v1,
/// what I would get playing them: "● Red · you ● Yellow".
class LudoColorTag extends StatelessWidget {
  const LudoColorTag({super.key, required this.color, this.youGet});
  final LudoColor color;
  final LudoColor? youGet;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final you = youGet;
    return Semantics(
      label: you == null ? context.l10n.colorPlays(color.label) : context.l10n.colorPlaysYouWould(color.label, you.label),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: GameAccent.tint(context, color.color), borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          LudoColorDot(color: color, size: 12),
          const SizedBox(width: 4),
          Text(color.label, style: AppType.ui(size: 12, weight: FontWeight.w700, color: GameAccent.ink(context, color.color))),
          if (you != null) ...[
            Text(context.l10n.colorYouSuffix, style: AppType.ui(size: 12, color: muted)),
            LudoColorDot(color: you, size: 12),
          ],
        ]),
      ),
    );
  }
}
