import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/game_hub/data/game_hub_repository.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/variant_picker.dart';
import 'package:friends_game_app/features/match/presentation/widgets/crown_icon.dart';
import 'package:friends_game_app/l10n/l10n.dart';

const _gold = Color(0xFFFFE27A);

/// The terms this match was started with (they never change during it).
class MatchTerms {
  const MatchTerms({
    required this.practice,
    required this.stakeMinor,
    required this.feeBps,
    required this.players,
    this.turnSeconds,
    this.sessionCode,
  });

  factory MatchTerms.fromJson(Map<String, dynamic> json) {
    int? number(Object? value) => int.tryParse(value?.toString() ?? '');
    final mode = json['gameMode'];
    final participants = json['participants'];
    final code = json['sessionCode']?.toString();
    return MatchTerms(
      practice: json['source']?.toString() == 'PRACTICE',
      stakeMinor: number(json['stakeAmountMinor']) ?? 0,
      feeBps: number(json['platformFeeBps']) ?? 0,
      players: participants is List ? participants.length : 2,
      turnSeconds: mode is Map ? number(mode['turnDurationSeconds']) : null,
      sessionCode: code == null || code.isEmpty ? null : code,
    );
  }

  final bool practice;
  final int stakeMinor;
  final int feeBps;
  final int players;
  final int? turnSeconds;
  final String? sessionCode;

  int get potMinor => stakeMinor * players;

  /// Rounded down, like the server.
  int get feeMinor => potMinor * feeBps ~/ 10000;

  /// What each player gets back from a draw: the stake less the fee on it.
  int get drawBackMinor => stakeMinor - stakeMinor * feeBps ~/ 10000;
  int get winnerMinor => potMinor - feeMinor;

  /// "5%", "7.5%".
  String get feePercent {
    final text = (feeBps / 100).toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return '$text%';
  }
}

final matchTermsProvider = FutureProvider.autoDispose.family<MatchTerms, String>(
  (ref, matchId) async => MatchTerms.fromJson(await ref.watch(gameHubRepositoryProvider).getMatch(matchId)),
);

typedef MatchInfoPlayer = ({String name, Color color, String colorName});

/// The ⓘ of a live match. It pulses for a few seconds when the game opens, so
/// players see it can be tapped, then stays still. [label] goes before the
/// icon and is part of the button.
class MatchInfoButton extends StatefulWidget {
  const MatchInfoButton({super.key, required this.onTap, this.label});
  final VoidCallback onTap;
  final Widget? label;

  @override
  State<MatchInfoButton> createState() => _MatchInfoButtonState();
}

class _MatchInfoButtonState extends State<MatchInfoButton> with SingleTickerProviderStateMixin {
  static const _pulses = 5;
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!MediaQuery.disableAnimationsOf(context)) _pulse.repeat(count: _pulses);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _open() {
    _pulse
      ..stop()
      ..value = 0;
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: context.l10n.gameInfo,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 36),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                padding: EdgeInsets.fromLTRB(widget.label == null ? 3 : 10, 3, 3, 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFFFC83D).withValues(alpha: 0.6)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (widget.label != null) ...[Flexible(child: widget.label!), const SizedBox(width: 8)],
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, child) {
                      // Up and back once per pulse; still at 0.
                      final t = _pulse.value < 0.5 ? _pulse.value * 2 : (1 - _pulse.value) * 2;
                      final eased = Curves.easeInOut.transform(t.clamp(0.0, 1.0));
                      return Transform.scale(
                        scale: 1 + eased * 0.22,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: _gold.withValues(alpha: eased * 0.8), blurRadius: 12, spreadRadius: eased * 2)],
                          ),
                          child: child,
                        ),
                      );
                    },
                    child: const Icon(Icons.info_rounded, size: 22, color: _gold),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// "👑 FIRST TO 2 HOME", or "Game info" in a full game of 4.
class MatchGoalLabel extends StatelessWidget {
  const MatchGoalLabel({super.key, required this.tokensToWin});
  final int tokensToWin;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        if (tokensToWin < 4) ...[const CrownIcon(size: 13), const SizedBox(width: 6)],
        Flexible(
          child: Text(
            tokensToWin < 4 ? context.l10n.firstToHomeUpper(tokensToWin) : context.l10n.gameInfo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _gold, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8),
          ),
        ),
      ]);
}

/// Everything about a live match in one sheet. Type, goal and players show at
/// once; money and times come from the server's match record. The game goes on
/// behind it.
Future<void> showMatchInfo(
  BuildContext context, {
  required String matchId,
  required GameVariant? variant,
  required List<MatchInfoPlayer> players,
  required int maxStrikes,
  int? tokensToWin,
  String? moreRules,
}) =>
    showAppSheet<void>(
      context,
      builder: (context) => _MatchInfoSheet(
        matchId: matchId,
        variant: variant,
        players: players,
        maxStrikes: maxStrikes,
        tokensToWin: tokensToWin,
        moreRules: moreRules,
      ),
    );

class _MatchInfoSheet extends ConsumerWidget {
  const _MatchInfoSheet({
    required this.matchId,
    required this.variant,
    required this.players,
    required this.maxStrikes,
    this.tokensToWin,
    this.moreRules,
  });

  final String matchId;
  final GameVariant? variant;
  final List<MatchInfoPlayer> players;
  final int maxStrikes;
  final int? tokensToWin;
  final String? moreRules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final terms = ref.watch(matchTermsProvider(matchId));
    final small = theme.textTheme.bodySmall?.copyWith(fontSize: 14, height: 20 / 14);
    String money(int minor) => MoneyFormatter.compactEtb(minor);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      SheetHeader(title: l.gameInfo, subtitle: l.gameInfoClock),
      if (variant case final v?) ...[
        Row(children: [
          Icon(v.icon, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(v.name, style: theme.textTheme.titleMedium)),
        ]),
        const SizedBox(height: 4),
        Text(moreRules == null ? v.rule : '${v.rule} $moreRules', style: small),
        const SizedBox(height: 12),
      ],
      if (tokensToWin case final goal?)
        _InfoRow(
          label: l.gameInfoToWin,
          value: goal < 4 ? l.goalFirstTo(goal) : l.allTokensHome,
          leading: CrownRow(count: goal, size: 15),
        ),
      ...switch (terms) {
        AsyncValue(valueOrNull: final value?) => [
            if (value.practice)
              _InfoRow(label: l.stakeLabel, value: l.gameInfoFree)
            else ...[
              _InfoRow(label: l.gameInfoStakeEach, value: money(value.stakeMinor)),
              _InfoRow(label: l.gameInfoTotal, value: money(value.potMinor)),
              _InfoRow(label: '${l.resultPlatformFee} (${value.feePercent})', value: money(value.feeMinor)),
              _InfoRow(label: l.winnerGetsLabel, value: money(value.winnerMinor), strong: true),
            ],
            if (value.turnSeconds case final seconds? when seconds > 0) _InfoRow(label: l.gameInfoTurnTime, value: l.gameInfoSeconds(seconds)),
          ],
        AsyncError() => [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(child: Text(l.gameInfoFailed, style: small)),
                TextButton(onPressed: () => ref.invalidate(matchTermsProvider(matchId)), child: Text(l.commonTryAgain)),
              ]),
            ),
          ],
        _ => const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))),
            ),
          ],
      },
      _InfoRow(label: l.gameInfoMissedTurns, value: l.gameInfoMissedLose(maxStrikes)),
      const SizedBox(height: 10),
      Text(l.playersLabel, style: small),
      const SizedBox(height: 6),
      // Two to a line: four players stay short.
      for (var i = 0; i < players.length; i += 2)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(child: _Player(players[i])),
            const SizedBox(width: 12),
            Expanded(child: i + 1 < players.length ? _Player(players[i + 1]) : const SizedBox.shrink()),
          ]),
        ),
      if (terms.valueOrNull?.sessionCode case final code?) ...[
        const SizedBox(height: 10),
        Text(l.gameSession(code), style: small),
      ],
      const SizedBox(height: 14),
      FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.commonClose)),
    ]);
  }
}

/// The player's name beside their colour (named for screen readers).
class _Player extends StatelessWidget {
  const _Player(this.player);
  final MatchInfoPlayer player;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(children: [
      Semantics(
        label: player.colorName,
        child: Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: player.color,
            border: Border.all(color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(player.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15)),
      ),
    ]);
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.leading, this.strong = false});
  final String label;
  final String value;
  final Widget? leading;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Flexible(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(child: Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 14, height: 20 / 14))),
            if (leading != null) ...[const SizedBox(width: 8), leading!],
          ]),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: 15,
              fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
              color: strong ? theme.colorScheme.primary : null,
            ),
          ),
        ),
      ]),
    );
  }
}
