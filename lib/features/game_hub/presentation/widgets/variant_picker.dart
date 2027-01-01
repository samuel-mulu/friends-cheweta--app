import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_motion.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_accent.dart';
import 'package:friends_game_app/features/match/presentation/widgets/crown_icon.dart';
import 'package:friends_game_app/l10n/l10n.dart';

extension GameVariantIcon on GameVariant {
  IconData get icon => switch (type.rulesVersion) {
        'DAMA_ET_FORWARD_V1' => Icons.directions_walk_rounded,
        'DAMA_ET_V1' => Icons.shield_rounded,
        'LUDO_CLASSIC_V3' => Icons.undo_rounded,
        'LUDO_NO_CAPTURE_V1' => Icons.handshake_rounded,
        'LUDO_MISSED_CAPTURE_V1' => Icons.warning_amber_rounded,
        'KARTA_LATLAT_V1' => Icons.style_rounded,
        'KARTA_TABLE_V1' => Icons.table_restaurant_rounded,
        _ => Icons.sports_esports_rounded,
      };
}

/// A game's types side by side as cards (icon, Amharic name, short
/// description). The chosen one is outlined in gold. Two or three per row.
class VariantPicker extends StatelessWidget {
  const VariantPicker({
    super.key,
    required this.variants,
    required this.selected,
    required this.onChanged,
    this.readyCounts = const {},
    this.enabled = true,
    this.compact = false,
  });

  final List<GameVariant> variants;

  /// Null when nothing is chosen yet.
  final GameVariant? selected;
  final ValueChanged<GameVariant> onChanged;

  /// Players ready at each type (shown as a small live count).
  final Map<GameVariant, int> readyCounts;
  final bool enabled;

  /// Shorter cards (bottom panel).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    // Equal-height cards. IntrinsicHeight bounds the stretch: in a Column (the
    // lobby's bottom panel, the practice sheet) the height is unbounded, and a
    // bare stretch Row throws there ("forces an infinite height").
    return Semantics(
      label: context.l10n.pickerGameType,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (index, variant) in variants.indexed) ...[
          if (index > 0) const SizedBox(width: 6),
          Expanded(
            child: _VariantCard(
              variant: variant,
              mark: GameAccent.of(variant.gameCode).marks[index % 4],
              selected: variant == selected,
              ready: readyCounts[variant] ?? 0,
              compact: compact,
              dense: variants.length > 2,
              onTap: enabled
                  ? () {
                      if (variant == selected) return;
                      HapticFeedback.selectionClick();
                      onChanged(variant);
                    }
                  : null,
            ),
          ),
        ],
        ]),
      ),
    );
  }
}

class _VariantCard extends StatelessWidget {
  const _VariantCard({
    required this.variant,
    required this.mark,
    required this.selected,
    required this.ready,
    required this.compact,
    required this.dense,
    this.onTap,
  });
  final GameVariant variant;

  /// The game colour of this type's icon.
  final Color mark;
  final bool selected;
  final int ready;
  final bool compact;

  /// Three across: smaller type, the name may take two lines.
  final bool dense;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    final iconColor = selected ? scheme.primary : GameAccent.ink(context, mark);
    final foreground = selected ? scheme.primary : scheme.onSurface;
    final nameSize = compact ? 11.5 : (dense ? 12.0 : 14.0);
    final card = AnimatedContainer(
      duration: AppMotion.state,
      curve: AppMotion.curve,
      constraints: BoxConstraints(minHeight: compact ? 34 : 50),
      padding: EdgeInsets.symmetric(horizontal: dense || compact ? 6 : 10, vertical: compact ? 3 : 6),
      decoration: BoxDecoration(
        color: selected ? palette.selected : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(compact ? 10 : 12),
        border: Border.all(color: selected ? palette.gold : palette.border, width: selected ? 1.5 : 1),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        Center(
          // The type's icon in its game colour, the name beside it.
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(variant.icon, size: compact ? 14 : 17, color: iconColor),
            SizedBox(width: compact ? 4 : 6),
            Flexible(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(
                  variant.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppType.amharic(size: nameSize, color: foreground),
                ),
                if (!dense && !compact)
                  Text(
                    variant.hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppType.amharic(size: 11, weight: FontWeight.w500, color: scheme.onSurfaceVariant),
                  ),
              ]),
            ),
          ]),
        ),
        if (ready > 0)
          Positioned(
            top: -4,
            right: -2,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              LiveDot(size: 6, color: palette.live),
              const SizedBox(width: 3),
              Text('$ready', style: AppType.ui(size: 12, weight: FontWeight.w700, color: palette.live)),
            ]),
          ),
      ]),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: [context.l10n.pickerVariantLabel(variant.name, variant.rule), if (ready > 0) context.l10n.pickerReadyCount(ready)].join(', '),
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null && !selected ? 0.55 : 1,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(borderRadius: BorderRadius.circular(14), onTap: onTap, child: card),
        ),
      ),
    );
  }
}

/// Small type badge for rows, sheets and match headers.
class VariantTag extends StatelessWidget {
  const VariantTag({super.key, required this.variant, this.emphasized = false, this.large = false});
  final GameVariant variant;

  /// Outlined in gold (e.g. a different type than mine).
  final bool emphasized;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    final color = emphasized ? scheme.primary : scheme.onSurface.withValues(alpha: 0.82);
    return Semantics(
      label: context.l10n.pickerVariantLabel(variant.name, variant.rule),
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: large ? 12 : 8, vertical: large ? 4 : 1),
        decoration: BoxDecoration(
          color: emphasized ? palette.selected : palette.surfaceAlt,
          borderRadius: BorderRadius.circular(999),
          border: emphasized ? Border.all(color: palette.gold.withValues(alpha: 0.55)) : null,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(variant.icon, size: large ? 15 : 12, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              variant.typeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.amharic(size: large ? 14 : 12, color: color),
            ),
          ),
        ]),
      ),
    );
  }
}

/// [VariantTag] and, in Dama, a second badge for the capture rule, so both players see it before any money is locked.
class VariantTags extends StatelessWidget {
  const VariantTags({super.key, required this.variant, this.emphasized = false, this.large = false});
  final GameVariant variant;
  final bool emphasized;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final tag = VariantTag(variant: variant, emphasized: emphasized, large: large);
    if (!variant.hasCaptureChoice) return tag;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [tag, CaptureTag(rule: variant.captureRule, large: large)],
    );
  }
}

/// Dama's capture rule as a badge; any but the compulsory one stands out in gold.
class CaptureTag extends StatelessWidget {
  const CaptureTag({super.key, required this.rule, this.large = false});
  final CaptureRule rule;
  final bool large;

  static String label(CaptureRule rule) => switch (rule) {
        CaptureRule.must => appL10n.captureMust,
        CaptureRule.free => appL10n.captureFree,
        CaptureRule.claim => appL10n.captureClaim,
      };
  static IconData icon(CaptureRule rule) => switch (rule) {
        CaptureRule.must => Icons.bolt_rounded,
        CaptureRule.free => Icons.touch_app_outlined,
        CaptureRule.claim => Icons.pan_tool_alt_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    final free = rule != CaptureRule.must;
    final color = free ? scheme.primary : scheme.onSurface.withValues(alpha: 0.82);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: large ? 12 : 8, vertical: large ? 4 : 1),
      decoration: BoxDecoration(
        color: free ? palette.selected : palette.surfaceAlt,
        borderRadius: BorderRadius.circular(large ? 14 : 10),
        border: free ? Border.all(color: palette.gold.withValues(alpha: 0.55)) : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        ExcludeSemantics(child: Icon(icon(rule), size: large ? 15 : 12, color: color)),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label(rule),
            maxLines: 2, // never cut: it decides how the game is played
            overflow: TextOverflow.ellipsis,
            style: AppType.amharic(size: large ? 14 : 12, color: color),
          ),
        ),
      ]),
    );
  }
}

/// Dama's capture rule: one small row under the types.
class CaptureChoice extends StatelessWidget {
  const CaptureChoice({super.key, required this.rule, required this.options, required this.onChanged, this.readyCounts = const {}, this.enabled = true});
  final CaptureRule rule;
  final List<CaptureRule> options;
  final ValueChanged<CaptureRule> onChanged;

  /// Players ready with each rule.
  final Map<CaptureRule, int> readyCounts;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: context.l10n.captureRuleLabel,
      child: Row(children: [
        for (final option in options) ...[
          if (option != options.first) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              button: true,
              selected: option == rule,
              enabled: enabled,
              label: [
                CaptureTag.label(option),
                switch (option) {
                  CaptureRule.must => context.l10n.damaCaptureCompulsory,
                  CaptureRule.free => context.l10n.captureFreeRule,
                  CaptureRule.claim => context.l10n.captureClaimRule,
                },
                if ((readyCounts[option] ?? 0) > 0) context.l10n.pickerReadyCount(readyCounts[option]!),
              ].join(', '),
              excludeSemantics: true,
              child: Material(
                color: option == rule ? palette.selected : scheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: option == rule ? palette.gold : palette.border, width: option == rule ? 1.5 : 1),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: enabled && option != rule
                      ? () {
                          HapticFeedback.selectionClick();
                          onChanged(option);
                        }
                      : null,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 30),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(CaptureTag.icon(option), size: 14, color: option == rule ? scheme.primary : scheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          CaptureTag.label(option),
                          style: AppType.amharic(size: 11.5, color: option == rule ? scheme.primary : scheme.onSurface),
                        ),
                        if ((readyCounts[option] ?? 0) > 0) ...[
                          const SizedBox(width: 6),
                          LiveDot(size: 6, color: palette.live),
                          const SizedBox(width: 3),
                          Text('${readyCounts[option]}', style: AppType.ui(size: 11, weight: FontWeight.w700, color: palette.live)),
                        ],
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Ludo goal: first to 1, 2, 3 or 4 tokens home, as crowns. The chosen one is gold.
class GoalChips extends StatelessWidget {
  const GoalChips({super.key, required this.selected, required this.onChanged, this.enabled = true});
  final int selected;
  final ValueChanged<int> onChanged;
  final bool enabled;

  static String label(int goal) => goal == 4 ? appL10n.goalAllHome : appL10n.goalFirstTo(goal);

  /// Ludo's colours: 1 red, 2 blue, 3 green, 4 gold.
  static const _goalColors = [GameAccent.red, GameAccent.blue, GameAccent.green, GameAccent.gold];

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: context.l10n.goalTokensToWin,
      child: Row(children: [
        for (var goal = 1; goal <= 4; goal++) ...[
          if (goal > 1) const SizedBox(width: 6),
          Expanded(
            flex: goal == 4 ? 4 : 3,
            child: Semantics(
              button: true,
              selected: goal == selected,
              label: label(goal),
              excludeSemantics: true,
              child: Material(
                color: goal == selected ? palette.selected : scheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: goal == selected ? palette.gold : palette.border, width: goal == selected ? 1.5 : 1),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: enabled && goal != selected
                      ? () {
                          HapticFeedback.selectionClick();
                          onChanged(goal);
                        }
                      : null,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 30),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: CrownRow(count: goal, size: 11, spacing: 1, solid: GameAccent.ink(context, _goalColors[goal - 1])),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

/// How many play: 2 (1v1), 3 or 4, as a row of chips (people icons). For a
/// Karta table it is the number of seats. Shows how many wait at each size.
class PlayerCountChips extends StatelessWidget {
  const PlayerCountChips({
    super.key,
    required this.counts,
    required this.selected,
    required this.onChanged,
    this.readyCounts = const {},
    this.enabled = true,
    this.seats = false,
  });
  final List<int> counts;
  final int selected;
  final ValueChanged<int> onChanged;
  final Map<int, int> readyCounts;
  final bool enabled;

  /// A Karta table: "Up to N at the table".
  final bool seats;

  static String label(int count, {bool seats = false}) =>
      seats ? appL10n.seatsUpTo(count) : (count == 2 ? appL10n.players1v1 : appL10n.playersCount(count));

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: seats ? context.l10n.seatsAtTable : context.l10n.playersLabel,
      child: Row(children: [
        for (final count in counts) ...[
          if (count != counts.first) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              button: true,
              selected: count == selected,
              label: [label(count, seats: seats), if ((readyCounts[count] ?? 0) > 0) context.l10n.pickerReadyCount(readyCounts[count]!)].join(', '),
              excludeSemantics: true,
              child: Material(
                color: count == selected ? palette.selected : scheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: count == selected ? palette.gold : palette.border, width: count == selected ? 1.5 : 1),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: enabled && count != selected
                      ? () {
                          HapticFeedback.selectionClick();
                          onChanged(count);
                        }
                      : null,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 30),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(
                          count == 2 ? Icons.people_alt_rounded : Icons.groups_rounded,
                          size: 14,
                          color: count == selected ? scheme.primary : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          count == 2 && !seats ? '1v1' : '$count',
                          style: AppType.ui(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: count == selected ? scheme.primary : scheme.onSurface,
                          ),
                        ),
                        if ((readyCounts[count] ?? 0) > 0) ...[
                          const SizedBox(width: 6),
                          LiveDot(size: 6, color: palette.live),
                          const SizedBox(width: 3),
                          Text('${readyCounts[count]}', style: AppType.ui(size: 11, weight: FontWeight.w700, color: palette.live)),
                        ],
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

/// "4p" next to a stake or a player: a 3–4 player table (or Karta table seats).
class PlayersTag extends StatelessWidget {
  const PlayersTag({super.key, required this.count, this.table = false});
  final int count;
  final bool table;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    return Semantics(
      label: table ? context.l10n.tableOf(count) : (count == 2 ? context.l10n.players1v1 : context.l10n.playersCount(count)),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: palette.border)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(
            table ? Icons.table_restaurant_rounded : (count == 2 ? Icons.people_alt_rounded : Icons.groups_rounded),
            size: 13,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 3),
          Text(count == 2 && !table ? '1v1' : '$count', style: AppType.ui(size: 12, weight: FontWeight.w700, color: scheme.onSurfaceVariant)),
        ]),
      ),
    );
  }
}

/// The types of [gameCode] and what each changes (a game's "How to play" when
/// its rules sheet is only about the types). Ludo adds the turn rules shared
/// by every type.
Future<void> showGameTypes(BuildContext context, String gameCode) => showAppSheet<void>(
      context,
      builder: (context) {
        final theme = Theme.of(context);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SheetHeader(title: context.l10n.gameTypesTitle, subtitle: context.l10n.gameTypesSubtitle),
          for (final variant in GameVariants.of(gameCode))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(variant.icon, color: theme.colorScheme.primary),
              title: Text('${variant.name}  ·  ${variant.hint}', style: AppType.amharic(size: 15, color: theme.colorScheme.onSurface)),
              subtitle: Text(variant.rule),
            ),
          // Shared by every Ludo type.
          if (gameCode == GameCodes.ludo)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.group_work_outlined, color: theme.colorScheme.primary),
              title: Text(appL10n.ludoTogetherTitle),
              subtitle: Text(appL10n.ludoTogetherText),
            ),
          if (gameCode == GameCodes.ludo)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.casino_outlined, color: theme.colorScheme.primary),
              title: Text(appL10n.ludoSixToStartTitle),
              subtitle: Text(appL10n.ludoSixToStartText),
            ),
          if (gameCode == GameCodes.ludo)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.trending_up, color: theme.colorScheme.primary),
              title: Text(appL10n.ludoEntryHelpTitle),
              subtitle: Text(appL10n.ludoEntryHelpText),
            ),
        ]);
      },
    );

/// A player's Ludo goal as a row of small crowns (for lobby rows).
class GoalCrowns extends StatelessWidget {
  const GoalCrowns({super.key, required this.goal, this.size = 12});
  final int goal;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: GoalChips.label(goal),
        excludeSemantics: true,
        child: CrownRow(count: goal, size: size, spacing: 1),
      );
}
