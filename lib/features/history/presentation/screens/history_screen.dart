import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_spacing.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/core/widgets/app_error_view.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/history/domain/match_history.dart';
import 'package:friends_game_app/features/history/presentation/controllers/match_history_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(matchHistoryControllerProvider);
    final me = ref.watch(authControllerProvider).user?.id;
    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () => ref.read(matchHistoryControllerProvider.notifier).load(),
      child: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
          if (state.loading && state.items.isEmpty)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
          else if (state.error != null && state.items.isEmpty)
            SliverFillRemaining(child: AppErrorView(message: state.error!, onRetry: () => ref.read(matchHistoryControllerProvider.notifier).load()))
          else if (state.items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: EmptyState(
                  icon: Icons.history_rounded,
                  title: context.l10n.noMatchesYet,
                  message: context.l10n.noMatchesText,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, 28),
              sliver: SliverList.separated(
                itemCount: state.items.length + (state.nextCursor != null ? 1 : 0),
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index == state.items.length) {
                    return Center(
                      child: TextButton(
                        onPressed: state.loadingMore ? null : () => ref.read(matchHistoryControllerProvider.notifier).loadMore(),
                        child: state.loadingMore ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(context.l10n.loadMore),
                      ),
                    );
                  }
                  return _MatchCard(match: state.items[index], myUserId: me);
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// How a match ended for me.
enum _Outcome { won, lost, draw, refunded, other }

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match, required this.myUserId});
  final MatchHistoryItem match;
  final String? myUserId;

  _Outcome get _outcome {
    if (match.status == 'CANCELLED') return _Outcome.refunded;
    if (match.status != 'FINISHED') return _Outcome.other;
    if (match.isDraw) return _Outcome.draw;
    final mine = myUserId == null ? null : match.participant(myUserId!);
    final won = mine?.resultPosition == 1 || (match.winnerOrder.isNotEmpty && match.winnerOrder.first == myUserId);
    return won ? _Outcome.won : _Outcome.lost;
  }

  @override
  Widget build(BuildContext context) {
    final outcome = _outcome;
    final practice = match.isPractice;
    // Everyone I played (3–4 player games list them all).
    final others = [
      for (final p in match.participants)
        if (p.userId != myUserId) p.fullName.split(' ').first,
    ];
    final result = switch (outcome) {
      _Outcome.won => context.l10n.outcomeWon,
      _Outcome.lost => context.l10n.outcomeLost,
      _Outcome.draw => context.l10n.outcomeDraw,
      _Outcome.refunded => context.l10n.outcomeRefunded,
      _Outcome.other => _prettyStatus(match.status),
    };
    // Practice is free: name it as such, never with the stake of the mode it borrowed.
    final title = practice ? context.l10n.gamePractice(match.gameName) : (match.modeName.isEmpty ? match.gameName : match.modeName);

    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final (IconData icon, Color tint) = switch (outcome) {
      _Outcome.won => (Icons.emoji_events_rounded, palette.money),
      // Free practice stays quiet: losing it costs nothing.
      _Outcome.lost => (Icons.close_rounded, practice ? theme.colorScheme.onSurfaceVariant : AppColors.danger),
      _Outcome.draw => (Icons.handshake_outlined, theme.colorScheme.onSurfaceVariant),
      _Outcome.refunded => (Icons.undo_rounded, theme.colorScheme.onSurfaceVariant),
      _Outcome.other => (Icons.sports_esports_outlined, theme.colorScheme.onSurfaceVariant),
    };

    // What it did to my money: the prize won, the stake lost, nothing otherwise.
    final payout = match.settlement?.payoutAmountMinor;
    final Widget money = practice
        ? Text(context.l10n.free, style: AppType.ui(size: 14, weight: FontWeight.w700, color: theme.colorScheme.onSurfaceVariant))
        : switch (outcome) {
            _Outcome.won => Text('+${MoneyFormatter.compactEtb(payout != null && payout > 0 ? payout : match.stakeAmountMinor)}',
                style: AppType.money(size: 17, color: palette.live)),
            _Outcome.lost => Text('−${MoneyFormatter.compactEtb(match.stakeAmountMinor)}', style: AppType.money(size: 17, color: AppColors.danger)),
            _ => Text(MoneyFormatter.compactEtb(match.stakeAmountMinor), style: AppType.money(size: 17, color: theme.colorScheme.onSurfaceVariant)),
          };

    return AppPanel(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/history/${match.id}'),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: tint.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: tint, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: result,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: outcome == _Outcome.won
                        ? palette.live
                        : outcome == _Outcome.lost && !practice
                            ? AppColors.danger
                            : null,
                  ),
                ),
                if (others.isNotEmpty) TextSpan(text: ' · ${context.l10n.versus(others.join(', '))}'),
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 2),
            Text(DateFormat('d MMM y, HH:mm').format(match.createdAt.toLocal()), style: theme.textTheme.bodySmall),
          ]),
        ),
        const SizedBox(width: 8),
        money,
        Icon(Icons.chevron_right_rounded, size: 20, color: theme.colorScheme.onSurfaceVariant),
      ]),
    );
  }

  String _prettyStatus(String value) => matchStatusText(value);
}

