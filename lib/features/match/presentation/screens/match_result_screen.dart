import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/core/widgets/app_error_view.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/history/presentation/controllers/match_history_controller.dart';
import 'package:friends_game_app/features/match/application/practice_launcher.dart';
import 'package:friends_game_app/features/match/application/rematch_controller.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_color_picker.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Result of any game: outcome, settlement, rematch or play again.
class MatchResultScreen extends ConsumerStatefulWidget {
  const MatchResultScreen({super.key, required this.gameCode, required this.matchId});
  final String gameCode;
  final String matchId;

  @override
  ConsumerState<MatchResultScreen> createState() => _MatchResultScreenState();
}

class _MatchResultScreenState extends ConsumerState<MatchResultScreen> {
  Timer? _poller;
  int _polls = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(rematchControllerProvider.notifier).attach(widget.matchId));
    _poller = Timer.periodic(const Duration(seconds: 2), (_) {
      final current = ref.read(matchDetailProvider(widget.matchId)).asData?.value;
      if (current == null || current.status == 'FINISHING') {
        if (_polls < 15) {
          setState(() => _polls++);
          ref.invalidate(matchDetailProvider(widget.matchId));
        }
      } else {
        _poller?.cancel();
        if (current.status == 'FINISHED') {
          ref.invalidate(walletControllerProvider);
          ref.invalidate(matchHistoryControllerProvider);
        }
      }
    });
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(matchDetailProvider(widget.matchId));
    final me = ref.watch(authControllerProvider).user?.id;
    ref.listen(rematchControllerProvider.select((s) => s.newMatchId), (previous, next) {
      if (next != null && next != previous) context.go(GameRoutes.match(widget.gameCode, next));
    });
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(GameRoutes.lobby(widget.gameCode));
      },
      child: Scaffold(
        appBar: AppBar(automaticallyImplyLeading: false, title: Text(context.l10n.matchResultTitle)),
        body: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) {
            if (_polls < 15) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(context.l10n.loadingSettlement),
                  ],
                ),
              );
            }
            return AppErrorView(
              message: context.l10n.settlementLoadFailed,
              onRetry: () => ref.invalidate(matchDetailProvider(widget.matchId)),
            );
          },
          data: (match) {
            final mine = me == null ? null : match.participant(me);
            final draw = match.isDraw;
            final won = !draw && (mine?.resultPosition == 1 || (match.winnerOrder.isNotEmpty && match.winnerOrder.first == me));
            // 3–4 players: say where I finished ("2nd of 4").
            final players = match.participants.length;
            final place = mine?.resultPosition ?? (me == null ? 0 : match.winnerOrder.indexOf(me) + 1);
            final settlement = match.settlement;
            // A draw may share the platform fee: each pays it on their own stake.
            final drawFee = draw && players > 0 ? (settlement?.platformFeeMinor ?? 0) ~/ players : 0;
            final processing = match.status == 'FINISHING' || settlement == null;
            return SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 20),
                  CircleAvatar(
                    radius: 38,
                    child: Icon(
                        draw
                            ? Icons.handshake_outlined
                            : won
                                ? Icons.emoji_events_rounded
                                : Icons.sports_esports_rounded,
                        size: 38),
                  ),
                  const SizedBox(height: 18),
                  Text(
                      draw
                          ? context.l10n.resultDraw
                          : won
                              ? context.l10n.resultVictory
                              : players > 2 && place > 1
                                  ? context.l10n.resultPlaceOf(_ordinal(place), players)
                                  : context.l10n.resultComplete,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    draw
                        ? (drawFee > 0 ? context.l10n.resultDrawFeeText : context.l10n.resultDrawText)
                        : won
                            ? context.l10n.resultConfirmedYours
                            : context.l10n.resultConfirmed,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 28),
                  if (match.isPractice)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.smart_toy_outlined),
                        title: Text(context.l10n.practiceGame),
                        subtitle: Text(context.l10n.practiceGameText),
                      ),
                    )
                  else ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(children: [
                          _ResultRow(label: context.l10n.stakeLabel, value: MoneyFormatter.minorToEtb(BigInt.from(match.stakeAmountMinor))),
                          if (settlement != null) ...[
                            _ResultRow(label: context.l10n.resultPot, value: MoneyFormatter.minorToEtb(BigInt.from(settlement.potAmountMinor))),
                            if (draw && drawFee > 0) ...[
                              _ResultRow(label: context.l10n.resultYourFee, value: MoneyFormatter.minorToEtb(BigInt.from(drawFee))),
                              _ResultRow(
                                  label: context.l10n.resultYouGetBack, value: MoneyFormatter.minorToEtb(BigInt.from(match.stakeAmountMinor - drawFee))),
                            ] else if (draw)
                              _ResultRow(label: context.l10n.resultStakes, value: context.l10n.resultReturned)
                            else ...[
                              _ResultRow(label: context.l10n.resultPlatformFee, value: MoneyFormatter.minorToEtb(BigInt.from(settlement.platformFeeMinor))),
                              _ResultRow(
                                  label: context.l10n.resultWinnerPayout, value: MoneyFormatter.minorToEtb(BigInt.from(settlement.payoutAmountMinor))),
                            ],
                          ],
                        ]),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (processing)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(children: [
                            const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Text(context.l10n.resultSettling,
                                    style: Theme.of(context).textTheme.bodyMedium)),
                          ]),
                        ),
                      )
                    else
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.verified_rounded),
                          title: Text(context.l10n.settlementComplete),
                          subtitle: Text(context.l10n.settlementCompleteText),
                        ),
                      ),
                  ],
                  const SizedBox(height: 24),
                  if (match.isPractice) ...[
                    _PlayAgainCard(gameCode: widget.gameCode),
                    const SizedBox(height: 16),
                  ] else if (match.status == 'FINISHED' && me != null && (players == 2 || widget.gameCode == GameCodes.ludo)) ...[
                    // 1v1, or a Ludo room of 3–4: everyone of this match, again.
                    _RematchCard(me: me, players: players, ludo: widget.gameCode == GameCodes.ludo),
                    const SizedBox(height: 16),
                  ],
                  FilledButton.tonalIcon(
                    onPressed: () => context.go(GameRoutes.lobby(widget.gameCode)),
                    icon: const Icon(Icons.groups_rounded),
                    label: Text(context.l10n.findAnotherPlayer),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(onPressed: () => context.go('/home'), child: Text(context.l10n.backToHome)),
                  const SizedBox(height: 10),
                  TextButton(onPressed: () => context.push('/history/${widget.matchId}'), child: Text(context.l10n.viewMatchDetails)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

String _ordinal(int n) => ordinalOf(n);

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [Expanded(child: Text(label)), Text(value, style: Theme.of(context).textTheme.labelLarge)]),
      );
}

/// The same table again, for 1v1 and 3–4 players. Everyone must say yes;
/// the last yes starts it, one no ends it for all. In Ludo every player moves
/// one corner clockwise, so each game is played from another corner.
class _RematchCard extends ConsumerWidget {
  const _RematchCard({required this.me, required this.players, required this.ludo});
  final String me;
  final int players;
  final bool ludo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final state = ref.watch(rematchControllerProvider);
    final controller = ref.read(rematchControllerProvider.notifier);
    final offer = state.offer;

    final List<Widget> body;
    if (offer == null) {
      body = [
        FilledButton.icon(
          onPressed: state.busy ? null : controller.request,
          icon: const Icon(Icons.replay_rounded),
          label: Text(players > 2 ? context.l10n.rematchAll(players) : context.l10n.rematch),
        ),
        const SizedBox(height: 8),
        Text(
          ludo
              ? context.l10n.rematchLudoText
              : (players > 2 ? context.l10n.rematchSamePlayers : context.l10n.rematchSameOpponent),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ];
    } else {
      final answered = offer.hasAccepted(me);
      final asked = offer.challengerId == me;
      final next = ludo ? offer.colorOf(me) : null;
      final waiting = offer.waitingFor;
      body = [
        Row(children: [
          Icon(Icons.replay_rounded, color: palette.money),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              asked ? context.l10n.rematchYouAsked : context.l10n.rematchWants(offer.nameOf(offer.challengerId).split(' ').first),
              style: theme.textTheme.titleMedium,
            ),
          ),
        ]),
        if (next != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: palette.surfaceAlt, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Expanded(child: Text(context.l10n.rematchNextGame, style: theme.textTheme.bodyMedium)),
              LudoColorDot(color: next, size: 18),
              const SizedBox(width: 6),
              Text(next.label, style: theme.textTheme.titleSmall),
            ]),
          ),
        ],
        const SizedBox(height: 10),
        // Everyone at the table and their answer.
        for (final id in offer.seats)
          _Answer(
            name: id == me ? context.l10n.commonYou : offer.nameOf(id),
            color: ludo ? offer.colorOf(id) : null,
            accepted: offer.hasAccepted(id),
          ),
        const SizedBox(height: 12),
        if (!answered)
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: state.busy ? null : controller.decline, child: Text(context.l10n.commonDecline))),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: FilledButton(onPressed: state.busy ? null : controller.accept, child: Text(context.l10n.acceptPlayAgain))),
          ])
        else ...[
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                context.l10n.rematchWaitingMore(waiting <= 1 ? 1 : waiting),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ]),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: state.busy ? null : (asked ? controller.cancel : controller.decline),
            child: Text(asked ? context.l10n.cancelRematch : context.l10n.backOut),
          ),
        ],
      ];
    }

    return AppPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ...body,
        if (state.message != null) ...[
          const SizedBox(height: 8),
          Text(state.message!, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        ],
      ]),
    );
  }
}

/// One player of a rematch: their next colour (Ludo), name, and answer.
class _Answer extends StatelessWidget {
  const _Answer({required this.name, required this.color, required this.accepted});
  final String name;
  final LudoColor? color;
  final bool accepted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Semantics(
      label: [context.l10n.rematchSeatLabel(name, accepted ? context.l10n.rematchStateIn : context.l10n.rematchStateWaiting), if (color != null) context.l10n.playerPlaysColor(color!.label)].join(', '),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          if (color != null) LudoColorDot(color: color!, size: 20) else PlayerAvatar(name: name, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: accepted ? palette.liveTint : palette.surfaceAlt,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(accepted ? Icons.check_rounded : Icons.schedule_rounded, size: 14, color: accepted ? palette.live : theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Text(
                accepted ? context.l10n.rematchIn : context.l10n.rematchWaiting,
                style: AppType.ui(size: 12, weight: FontWeight.w700, color: accepted ? palette.live : theme.colorScheme.onSurfaceVariant),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Practice: start another game against the computer (same level by default).
class _PlayAgainCard extends ConsumerWidget {
  const _PlayAgainCard({required this.gameCode});
  final String gameCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(lastPracticeLevelProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton.icon(
            onPressed: () => level == null
                ? showPracticeSheet(context, ref, gameCode: gameCode)
                : startPractice(context, ref, level, gameCode: gameCode),
            icon: const Icon(Icons.replay_rounded),
            label: Text(level == null ? context.l10n.playAgain : context.l10n.playAgainLevel(level.label)),
          ),
          if (level != null)
            TextButton(onPressed: () => showPracticeSheet(context, ref, gameCode: gameCode), child: Text(context.l10n.changeLevel)),
        ]),
      ),
    );
  }
}
