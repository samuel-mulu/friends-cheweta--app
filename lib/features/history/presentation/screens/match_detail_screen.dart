import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:friends_game_app/core/theme/app_spacing.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/core/widgets/app_error_view.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/history/presentation/controllers/match_history_controller.dart';
import 'package:friends_game_app/features/history/domain/match_history.dart';
import 'package:friends_game_app/l10n/l10n.dart';

class MatchDetailScreen extends ConsumerWidget {
  const MatchDetailScreen({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(matchDetailProvider(matchId));
    final me = ref.watch(authControllerProvider).user?.id;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.matchDetails)),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorView(message: context.l10n.matchLoadFailed, onRetry: () => ref.invalidate(matchDetailProvider(matchId))),
        data: (match) {
          final mine = me == null ? null : match.participant(me);
          final won = mine?.resultPosition == 1 || (match.winnerOrder.isNotEmpty && match.winnerOrder.first == me);
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              Text(won ? context.l10n.youWon : matchStatusText(match.status), style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 6),
              Text(match.modeName, style: Theme.of(context).textTheme.bodyLarge),
              // A running match has no replay yet, a cancelled one no moves.
              if (match.status == 'FINISHED') ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => context.push('/history/$matchId/replay'),
                  icon: const Icon(Icons.play_circle_outline_rounded),
                  label: Text(context.l10n.viewTimeline),
                ),
              ],
              const SizedBox(height: 24),
              _Row(label: context.l10n.stakeLabel, value: MoneyFormatter.minorToEtb(BigInt.from(match.stakeAmountMinor))),
              _Row(label: context.l10n.created, value: DateFormat('MMM d, y · h:mm a').format(match.createdAt.toLocal())),
              if (match.finishedAt != null) _Row(label: context.l10n.finished, value: DateFormat('MMM d, y · h:mm a').format(match.finishedAt!.toLocal())),
              if (match.settlement != null) ...[
                const Divider(height: 32),
                Text(context.l10n.settlement, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                _Row(label: context.l10n.resultPot, value: MoneyFormatter.minorToEtb(BigInt.from(match.settlement!.potAmountMinor))),
                _Row(label: context.l10n.resultPlatformFee, value: MoneyFormatter.minorToEtb(BigInt.from(match.settlement!.platformFeeMinor))),
                _Row(label: context.l10n.resultWinnerPayout, value: MoneyFormatter.minorToEtb(BigInt.from(match.settlement!.payoutAmountMinor))),
              ],
              const Divider(height: 32),
              Text(context.l10n.playersLabel, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...match.participants.map((p) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(child: Text('${p.seat + 1}')),
                    title: Text(p.userId == me ? context.l10n.nameYou(p.fullName) : p.fullName),
                    trailing: p.resultPosition == null ? null : Text('#${p.resultPosition}'),
                  )),
            ],
          );
        },
      ),
    );
  }

}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)), Text(value, style: Theme.of(context).textTheme.labelLarge)]),
      );
}
