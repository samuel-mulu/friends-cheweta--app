import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/features/game_hub/domain/lobby_stakes.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/karta/application/karta_table_controller.dart';
import 'package:friends_game_app/features/karta/domain/karta_table.dart';
import 'package:friends_game_app/features/karta/presentation/screens/karta_match_screen.dart';
import 'package:friends_game_app/features/karta/presentation/widgets/karta_cards.dart';
import 'package:friends_game_app/features/match/presentation/widgets/match_back_guard.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// A Karta room: who sits where (starter, receiver, the queue), the stake per
/// round (the two players of the round may change it, up or down), side
/// stakes between rounds, and the round in play. Players waiting in the queue
/// watch the round; every round pays at once. A room waits (OPEN) until its
/// host starts it; practice rooms seat bots and have no stakes.
class KartaTableScreen extends ConsumerStatefulWidget {
  const KartaTableScreen({super.key});

  @override
  ConsumerState<KartaTableScreen> createState() => _KartaTableScreenState();
}

class _KartaTableScreenState extends ConsumerState<KartaTableScreen> with WidgetsBindingObserver {
  /// The round on the board: the current one, or the one that just ended
  /// (its result stays up during the pause before the next round).
  String? _boardMatchId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() => ref.read(kartaTableControllerProvider.notifier).load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(ref.read(kartaTableControllerProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(kartaTableControllerProvider);
    final me = ref.watch(authControllerProvider.select((auth) => auth.user?.id));
    final table = view.table;
    final balance = ref.watch(walletControllerProvider.select((s) => s.wallet?.availableBalance))?.toInt();

    ref.listen(kartaTableControllerProvider, (previous, next) {
      // A round paid out, or I sit out to top up: the balance changed.
      if (next.table?.last?.round != previous?.table?.last?.round || (next.table?.topUpDeadline(me) != null && previous?.table?.topUpDeadline(me) == null)) {
        unawaited(ref.read(walletControllerProvider.notifier).refresh());
      }
      final ended = next.endedReason;
      if (ended != null && previous?.endedReason != ended) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text([tableEndedText(ended), if (_finalResult(next, me) case final result?) result].join(' ')),
            duration: const Duration(seconds: 5),
          ));
        context.go(GameRoutes.lobby(GameCodes.karta));
        return;
      }
      final error = next.error;
      if (error != null && error != previous?.error && next.table != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error)));
        ref.read(kartaTableControllerProvider.notifier).clearError();
      }
      // A stake call I must answer.
      final call = next.table?.call;
      if (call != null && previous?.table?.call == null && next.table!.mustAnswer(me)) HapticFeedback.mediumImpact();
    });

    if (table?.matchId != null) _boardMatchId = table!.matchId;
    final boardId = _boardMatchId;

    return MatchBackGuard(
      onBack: () => _leave(table),
      child: Theme(
        data: AppTheme.dark(),
        child: Scaffold(
          backgroundColor: KartaPalette.feltBottom,
          body: table == null
              ? Center(
                  child: view.error == null
                      ? const CircularProgressIndicator()
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          Padding(padding: const EdgeInsets.all(24), child: Text(view.error!, textAlign: TextAlign.center)),
                          FilledButton(onPressed: () => ref.read(kartaTableControllerProvider.notifier).load(), child: Text(context.l10n.commonTryAgain)),
                          TextButton(onPressed: () => context.go(GameRoutes.lobby(GameCodes.karta)), child: Text(context.l10n.backToLobby)),
                        ]),
                )
              : Column(children: [
                  SafeArea(
                    bottom: false,
                    child: TableStrip(
                      table: table,
                      me: me,
                      busy: view.busy,
                      onCall: () => _callStake(table),
                      onCallAnswer: (isIn) => ref.read(kartaTableControllerProvider.notifier).answerCall(isIn),
                      onSitOut: () => ref.read(kartaTableControllerProvider.notifier).sitOut(),
                      onSitIn: () => ref.read(kartaTableControllerProvider.notifier).sitIn(),
                    ),
                  ),
                  if (!table.practice) KartaMoneyBanner(table: table, me: me, balanceMinor: balance),
                  if (!table.practice && (table.stakesOpen || view.stakes.isNotEmpty))
                    SideStakesPanel(
                      table: table,
                      me: me,
                      stakes: view.stakes,
                      stakesRound: view.stakesRound,
                      busy: view.busy,
                      onOffer: () => _offerStake(table),
                      onTake: (stake) => ref.read(kartaTableControllerProvider.notifier).takeStake(stake.id),
                      onWithdraw: (stake) => ref.read(kartaTableControllerProvider.notifier).withdrawStake(stake.id),
                    ),
                  Expanded(
                    child: table.isOpen
                        ? OpenRoomPanel(
                            table: table,
                            me: me,
                            busy: view.busy,
                            onStart: () => ref.read(kartaTableControllerProvider.notifier).start(),
                            onLeave: () => _leave(table),
                          )
                        : boardId == null
                        ? Center(
                            child: Text(
                              table.isBetween ? context.l10n.kartaRoundStartsSoon(table.round + 1) : context.l10n.kartaSeatingNext,
                              style: const TextStyle(color: Colors.white70),
                            ),
                          )
                        : MediaQuery.removePadding(
                            context: context,
                            removeTop: true,
                            child: KartaMatchScreen(
                              key: ValueKey(boardId),
                              matchId: boardId,
                              tableMode: true,
                              onLeaveTable: () => _leave(table),
                            ),
                          ),
                  ),
                ]),
        ),
      ),
    );
  }

  /// "You finished +400 in this room.": null when I played nothing here, or a
  /// side stake of mine is still in play.
  String? _finalResult(KartaTableViewState view, String? me) {
    final table = view.table;
    final result = table?.resultOf(me);
    if (table == null || result == null || view.stakes.any((s) => s.isMatched && s.involves(me))) return null;
    final inRound = table.inRound(me); // leaving a round loses its stake
    if (!inRound && result.won + result.lost == 0 && result.netMinor == 0) return null;
    return context.l10n.roomFinished(MoneyFormatter.signed(result.netMinor - (inRound ? table.stakeMinor : 0)));
  }

  /// Back or the exit button: leave the table (in a round, it is lost).
  Future<void> _leave(KartaTable? table) async {
    final me = ref.read(authControllerProvider).user?.id;
    if (table == null) {
      context.go(GameRoutes.lobby(GameCodes.karta));
      return;
    }
    final inRound = table.inRound(me);
    final (title, body) = table.practice
        ? (context.l10n.leavePracticeTitle, context.l10n.leavePracticeText)
        : table.isOpen
            ? (context.l10n.leaveRoomTitle, context.l10n.leaveRoomNotStarted)
            : table.sittingOut(me)
                ? (context.l10n.leaveRoomTitle, context.l10n.leaveRoomSittingOut)
            : inRound
                ? (context.l10n.leaveTableTitle, context.l10n.leaveTableInRound(MoneyFormatter.compactEtb(table.stakeMinor)))
                : (context.l10n.leaveQueueTitle, context.l10n.leaveQueueText);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(context.l10n.commonWait)),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(context.l10n.commonLeave)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(kartaTableControllerProvider.notifier).leave();
  }

  /// "Who's in at …?": a new stake for the next rounds, up or down; everyone answers.
  Future<void> _callStake(KartaTable table) async {
    final amount = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => StakeChangeSheet(currentMinor: table.stakeMinor),
    );
    if (amount != null && mounted) await ref.read(kartaTableControllerProvider.notifier).callStake(amount);
  }

  /// Back a player of the next round; someone on the other side matches it.
  Future<void> _offerStake(KartaTable table) async {
    final me = ref.read(authControllerProvider).user?.id;
    final receiver = table.nextReceiverId;
    if (receiver == null) return;
    final offer = await showModalBottomSheet<(String, int)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SideStakeOfferSheet(table: table, me: me, starterId: table.starterId, receiverId: receiver),
    );
    if (offer != null && mounted) await ref.read(kartaTableControllerProvider.notifier).offerStake(offer.$1, offer.$2);
  }
}

/// Seats in turn order (STARTER, RECEIVER, 1st, 2nd…, sitting out), the stake
/// per round with its call button, the open call to answer, and sit out / back in.
class TableStrip extends StatelessWidget {
  const TableStrip({
    super.key,
    required this.table,
    required this.me,
    required this.busy,
    required this.onCall,
    required this.onCallAnswer,
    required this.onSitOut,
    required this.onSitIn,
  });

  final KartaTable table;
  final String? me;
  final bool busy;

  /// Call a new stake ("who's in?"), answer a call, sit out, come back in.
  final VoidCallback onCall;
  final ValueChanged<bool> onCallAnswer;
  final VoidCallback onSitOut;
  final VoidCallback onSitIn;

  @override
  Widget build(BuildContext context) {
    final myRole = table.roleOf(me);
    final place = table.queuePlace(me);
    final status = table.isOpen
        ? switch (myRole) {
            KartaSeatRole.starter => context.l10n.kartaYouHost,
            KartaSeatRole.waiting when place == 1 => context.l10n.kartaYouChooseFirst,
            KartaSeatRole.waiting => context.l10n.kartaYourPlace(_ordinal(place)),
            KartaSeatRole.sittingOut => context.l10n.kartaSittingOutTapIn,
            _ => '',
          }
        : switch (myRole) {
            KartaSeatRole.starter => table.isPlaying ? context.l10n.kartaYouDealRound : (table.round == 0 ? context.l10n.kartaYouDealFirst : context.l10n.kartaYouWonDealNext),
            KartaSeatRole.receiver => context.l10n.kartaYouReceive,
            KartaSeatRole.waiting when !table.isPlaying && place == 1 => context.l10n.kartaYouChooseNext,
            KartaSeatRole.waiting => place == 1 ? context.l10n.kartaYouPlayNextWatching : context.l10n.kartaYourPlaceWatching(_ordinal(place)),
            KartaSeatRole.sittingOut => context.l10n.kartaSittingOutFree,
            KartaSeatRole.none => '',
          };
    final last = table.last;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Icon(Icons.table_restaurant_rounded, color: AppColors.gold, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              [
                if (table.practice) context.l10n.practice,
                table.isOpen ? context.l10n.waitingForPlayers : context.l10n.roundNumber(table.isPlaying ? table.round : table.round + 1),
                '${table.seated}/${table.maxSeats}',
              ].join(' · '),
              style: AppType.ui(size: 14, weight: FontWeight.w700, color: Colors.white),
            ),
          ),
          if (!table.practice) Semantics(
            label: context.l10n.stakePerRoundAmount(MoneyFormatter.compactEtb(table.stakeMinor)),
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.gold)),
              child: Text(MoneyFormatter.compactEtb(table.stakeMinor), style: AppType.money(size: 15, color: AppColors.gold)),
            ),
          ),
          if (table.canCall(me)) ...[
            const SizedBox(width: 6),
            IconButton(
              tooltip: context.l10n.kartaCallNewStake,
              visualDensity: VisualDensity.compact,
              onPressed: busy ? null : onCall,
              icon: const Icon(Icons.swap_vert_rounded, color: Colors.white),
            ),
          ],
        ]),
        if (!table.practice)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                context.l10n.winnerGets(MoneyFormatter.compactEtb(table.winnerGetsMinor)),
                style: AppType.ui(size: 12, weight: FontWeight.w600, color: AppColors.gold),
              ),
            ),
          ),
        const SizedBox(height: 8),
        // Every seat fits: all results are in view at once.
        IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (index, player) in table.players.indexed) ...[
              if (index > 0) const SizedBox(width: 6),
              Expanded(child: _SeatChip(
                name: player.userId == me ? context.l10n.commonYou : player.fullName.split(' ').first,
                label: switch (table.roleOf(player.userId)) {
                  KartaSeatRole.starter => context.l10n.seatStarter,
                  KartaSeatRole.receiver => context.l10n.seatReceiver,
                  KartaSeatRole.sittingOut => context.l10n.seatSittingOut,
                  _ => _ordinal(table.queuePlace(player.userId)).toUpperCase(),
                },
                active: table.inRound(player.userId) || (!table.isPlaying && player.userId == table.starterId),
                mine: player.userId == me,
                answer: table.call?.answerOf(player.userId),
                answering: table.call != null,
                dimmed: table.sittingOut(player.userId),
                resultMinor: table.resultOf(player.userId)?.netMinor,
                onTap: table.resultOf(player.userId) == null ? null : () => showRoomResult(context, table, player.userId, me: me),
              )),
            ],
            for (var i = 0; i < table.freeSeats; i++) ...[
              const SizedBox(width: 6),
              Expanded(child: _SeatChip(name: context.l10n.seatFree, label: context.l10n.seatSeat, active: false, mine: false, empty: true)),
            ],
        ])),
        if (status.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: Text(status, style: AppType.ui(size: 13, weight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.8))),
            ),
            if (table.sittingOut(me) && table.call == null)
              FilledButton(
                onPressed: busy ? null : onSitIn,
                style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                child: Text(context.l10n.kartaImInAmount(MoneyFormatter.compactEtb(table.stakeMinor))),
              )
            else if (table.canSitOut(me) && table.call == null)
              TextButton(onPressed: busy ? null : onSitOut, child: Text(context.l10n.kartaSitOut)),
          ]),
        ],
        if (table.isBetween) ...[
          const SizedBox(height: 4),
          GapCountdown(table: table),
        ],
        if (!table.isPlaying && last != null) ...[
          const SizedBox(height: 4),
          Text(
            context.l10n.kartaWonRound(last.winnerId == me ? context.l10n.commonYou : table.nameOf(last.winnerId), last.round, MoneyFormatter.compactEtb(last.wonMinor ?? last.payoutMinor)),
            style: AppType.ui(size: 13, weight: FontWeight.w700, color: AppColors.gold),
          ),
        ],
        if (table.call == null && table.lastCall != null && !table.isPlaying) ...[
          const SizedBox(height: 4),
          CallResultLine(table: table, me: me),
        ],
        if (table.call != null) ...[
          const SizedBox(height: 8),
          CallBanner(table: table, call: table.call!, me: me, busy: busy, onAnswer: onCallAnswer),
        ],
      ]),
    );
  }

  static String _ordinal(int n) => ordinalOf(n);
}

class _SeatChip extends StatelessWidget {
  const _SeatChip({
    required this.name,
    required this.label,
    required this.active,
    required this.mine,
    this.empty = false,
    this.answer,
    this.answering = false,
    this.dimmed = false,
    this.resultMinor,
    this.onTap,
  });
  final String name;
  final String label;
  final bool active;
  final bool mine;
  final bool empty;

  /// During a stake call: true In, false Out, null not yet ([answering]).
  final bool? answer;
  final bool answering;

  /// Sitting out.
  final bool dimmed;

  /// How they have done in this room (never their wallet); null: not known.
  final int? resultMinor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final border = active ? AppColors.gold : Colors.white.withValues(alpha: empty ? 0.15 : 0.3);
    final mark = !answering
        ? null
        : answer == null
            ? const Icon(Icons.more_horiz_rounded, size: 14, color: Colors.white54)
            : answer!
                ? const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.gold)
                : const Icon(Icons.cancel_rounded, size: 14, color: Colors.white54);
    final callText = !answering ? '' : ', ${answer == null ? context.l10n.callNotAnswered : (answer! ? context.l10n.callIn : context.l10n.callOut)}';
    final result = resultMinor;
    return Semantics(
      label: '$name, $label$callText${result == null ? '' : ', ${context.l10n.roomResult} ${MoneyFormatter.signed(result)}'}',
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
        opacity: dimmed ? 0.55 : 1,
        child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: mine ? Colors.white.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: active ? 1.5 : 1),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: AppType.ui(size: 10, weight: FontWeight.w800, color: active ? AppColors.gold : Colors.white60))),
          const SizedBox(height: 2),
          FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.ui(size: 13, weight: FontWeight.w700, color: empty ? Colors.white38 : Colors.white),
            ),
            if (mark != null) ...[const SizedBox(width: 4), mark],
          ])),
          if (result != null) ...[const SizedBox(height: 2), FittedBox(fit: BoxFit.scaleDown, child: RoomResultText(minor: result, size: 15))],
        ]),
        ),
        ),
      ),
    );
  }
}

/// A room result: green up, red down, counting to its new value when it changes.
class RoomResultText extends StatelessWidget {
  const RoomResultText({super.key, required this.minor, this.size = 14});
  final int minor;
  final double size;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<int>(
        tween: IntTween(end: minor),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 700),
        curve: Curves.easeOut,
        builder: (context, value, _) => Text(
          MoneyFormatter.signed(value == minor ? minor : value ~/ 100 * 100),
          style: AppType.money(
            size: size,
            color: minor > 0 ? AppColors.liveSoft : (minor < 0 ? AppColors.dangerSoft : Colors.white60),
          ),
        ),
      );
}

/// How a player got their room result: rounds won and lost, and side stakes.
Future<void> showRoomResult(BuildContext context, KartaTable table, String userId, {String? me}) {
  final result = table.resultOf(userId);
  if (result == null) return Future.value();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) {
      final l10n = sheet.l10n;
      Widget row(String label, Widget value) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Expanded(child: Text(label, style: AppType.ui(size: 15, color: Colors.white))),
              const SizedBox(width: 12),
              value,
            ]),
          );
      Widget count(int n) => Text('$n', style: AppType.money(size: 16, color: Colors.white));
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(userId == me ? l10n.commonYou : table.nameOf(userId), style: AppType.ui(size: 18, weight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 8),
            row(l10n.roomRoundsWon, count(result.won)),
            row(l10n.roomRoundsLost, count(result.lost)),
            row(l10n.roomFromRounds, RoomResultText(minor: result.roundsMinor, size: 16)),
            row(l10n.roomFromSideStakes, RoomResultText(minor: result.sideMinor, size: 16)),
            const Divider(),
            row(l10n.roomResult, RoomResultText(minor: result.netMinor, size: 20)),
            const SizedBox(height: 6),
            Text(l10n.roomResultNote, style: AppType.ui(size: 13, color: Colors.white70)),
          ]),
        ),
      );
    },
  );
}

/// The open stake call: "Abebe calls 100 ETB · Are you in?" with Out / I'm in,
/// my answer (changeable until it is decided), or, for the caller, the count.
class CallBanner extends StatefulWidget {
  const CallBanner({super.key, required this.table, required this.call, required this.me, required this.busy, required this.onAnswer});
  final KartaTable table;
  final KartaStakeCall call;
  final String? me;
  final bool busy;
  final ValueChanged<bool> onAnswer;

  @override
  State<CallBanner> createState() => _CallBannerState();
}

class _CallBannerState extends State<CallBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final table = widget.table;
    final call = widget.call;
    final me = widget.me;
    final amount = MoneyFormatter.compactEtb(call.amountMinor);
    final up = call.amountMinor > table.stakeMinor;
    final byMe = call.byUserId == me;
    final caller = byMe ? context.l10n.commonYou : table.nameOf(call.byUserId).split(' ').first;
    final voters = table.players.where((p) => p.userId != call.byUserId).toList();
    final answered = voters.where((p) => call.answers.containsKey(p.userId)).length;
    final myAnswer = me == null ? null : call.answers[me];
    final mustAnswer = table.mustAnswer(me);
    final seconds = call.endsAt == null ? 0 : call.endsAt!.difference(DateTime.now()).inSeconds.clamp(0, 99);
    final when = table.isPlaying ? context.l10n.callDecidedAfterRound : (seconds > 0 ? context.l10n.callAnswersCloseIn(seconds) : context.l10n.callDeciding);

    final arrow = up ? '↑' : '↓';
    final title = byMe ? context.l10n.callTitleMine(amount, arrow) : context.l10n.callTitleOther(caller, amount, arrow);
    final line = byMe
        ? context.l10n.callAnsweredOf(answered, voters.length, when)
        : myAnswer == null
            ? (mustAnswer ? context.l10n.callAreYouIn(when) : when)
            : myAnswer
                ? context.l10n.callYoureIn(amount, when)
                : context.l10n.callYoureOut(when);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Icon(Icons.campaign_rounded, size: 18, color: AppColors.gold),
          const SizedBox(width: 6),
          Expanded(child: Text(title, style: AppType.ui(size: 14, weight: FontWeight.w800, color: Colors.white))),
        ]),
        const SizedBox(height: 2),
        Text(line, style: AppType.ui(size: 12.5, weight: FontWeight.w600, color: Colors.white70)),
        Text(
          context.l10n.winnerGets(MoneyFormatter.compactEtb(table.winnerGetsAt(call.amountMinor))),
          style: AppType.ui(size: 12.5, weight: FontWeight.w700, color: AppColors.gold),
        ),
        if (mustAnswer)
          // Wraps on narrow phones instead of overflowing.
          Wrap(alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
            if (myAnswer != false)
              TextButton(onPressed: widget.busy ? null : () => widget.onAnswer(false), child: Text(myAnswer == true ? context.l10n.callChangeToOut : context.l10n.callOutButton)),
            if (myAnswer != true)
              FilledButton(onPressed: widget.busy ? null : () => widget.onAnswer(true), child: Text(context.l10n.kartaImInAmount(amount))),
          ]),
      ]),
    );
  }
}

/// How the last call went: "Stake is now 100 ETB · Dawit sits out", or that it did not pass.
class CallResultLine extends StatelessWidget {
  const CallResultLine({super.key, required this.table, required this.me});
  final KartaTable table;
  final String? me;

  @override
  Widget build(BuildContext context) {
    final result = table.lastCall!;
    final amount = MoneyFormatter.compactEtb(result.amountMinor);
    String name(String id) => id == me ? context.l10n.youLower : table.nameOf(id).split(' ').first;
    final outs = result.outIds.map(name).toList();
    final text = result.passed
        ? [context.l10n.callResultPassed(amount), if (outs.length == 1 && result.outIds.first != me) context.l10n.callResultSitsOut(outs.first) else if (outs.isNotEmpty) context.l10n.callResultSitOut(outs.join(', '))].join(' · ')
        : context.l10n.callResultFailed(amount, MoneyFormatter.compactEtb(table.stakeMinor));
    return Row(children: [
      Icon(result.passed ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded, size: 16, color: AppColors.gold),
      const SizedBox(width: 6),
      Expanded(child: Text(text, style: AppType.ui(size: 13, weight: FontWeight.w700, color: AppColors.gold))),
    ]);
  }
}

/// Between rounds: "Round 4 in 5 s", or "Waiting for answers · 14 s" while a
/// stake change or an open side stake holds the start.
class GapCountdown extends StatefulWidget {
  const GapCountdown({super.key, required this.table});
  final KartaTable table;

  @override
  State<GapCountdown> createState() => _GapCountdownState();
}

class _GapCountdownState extends State<GapCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final table = widget.table;
    final now = DateTime.now();
    final holding = table.holding || table.call != null;
    final until = table.call != null ? table.call!.endsAt : (holding ? table.holdUntil : table.nextAt);
    final seconds = until == null ? 0 : until.difference(now).inSeconds.clamp(0, 99);
    final text = holding
        ? context.l10n.gapWaitingAnswers(seconds)
        : seconds > 0
            ? context.l10n.gapRoundIn(table.round + 1, seconds)
            : context.l10n.gapRoundStarting(table.round + 1);
    return Row(children: [
      Icon(holding ? Icons.pause_circle_outline_rounded : Icons.timer_outlined, size: 16, color: Colors.white70),
      const SizedBox(width: 6),
      Text(text, style: AppType.ui(size: 13, weight: FontWeight.w600, color: Colors.white70)),
    ]);
  }
}

/// My money at this room: sitting out to top up (with the time left), or too
/// little for the next round while in the line. Add funds opens the deposit.
class KartaMoneyBanner extends StatefulWidget {
  const KartaMoneyBanner({super.key, required this.table, required this.me, required this.balanceMinor});
  final KartaTable table;
  final String? me;

  /// My available balance (null: not known yet).
  final int? balanceMinor;

  @override
  State<KartaMoneyBanner> createState() => _KartaMoneyBannerState();
}

class _KartaMoneyBannerState extends State<KartaMoneyBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.table.topUpDeadline(widget.me) != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final table = widget.table;
    final me = widget.me;
    final balance = widget.balanceMinor;
    final stake = MoneyFormatter.compactEtb(table.stakeMinor);
    final deadline = table.topUpDeadline(me);
    final left = deadline?.difference(DateTime.now());
    final String? text;
    if (left != null && left.inSeconds > 0) {
      final seconds = left.inSeconds;
      text = context.l10n.kartaTopUpKeepSeat(stake, '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}');
    } else if ((table.inLine(me) || deadline != null) && !table.inRound(me) && balance != null && balance < table.stakeMinor) {
      // In the line, or sitting out past the top-up time while the room waits.
      text = context.l10n.kartaLowBalanceNext(stake, MoneyFormatter.compactEtb(balance));
    } else {
      text = null;
    }
    if (text == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
      ),
      child: Row(children: [
        const Icon(Icons.account_balance_wallet_outlined, size: 18, color: AppColors.gold),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: AppType.ui(size: 12.5, weight: FontWeight.w600, color: Colors.white))),
        TextButton(onPressed: () => context.push('/deposit'), child: Text(context.l10n.addFunds)),
      ]),
    );
  }
}

/// A room that has not started: who is in, and Start for its host.
class OpenRoomPanel extends StatelessWidget {
  const OpenRoomPanel({
    super.key,
    required this.table,
    required this.me,
    required this.busy,
    required this.onStart,
    required this.onLeave,
  });

  final KartaTable table;
  final String? me;
  final bool busy;
  final VoidCallback onStart;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final host = table.isHost(me);
    final hostName = table.nameOf(table.hostId ?? table.starterId);
    final waitingFor = table.maxSeats - table.seated;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.groups_rounded, size: 44, color: AppColors.gold),
          const SizedBox(height: 12),
          Text(
            context.l10n.openWaitingPlayers(table.seated, table.maxSeats),
            textAlign: TextAlign.center,
            style: AppType.ui(size: 18, weight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            host
                ? (table.queue.isEmpty ? context.l10n.openHostAlone : context.l10n.openHostStartOrWait(waitingFor))
                : context.l10n.openWaitingHost(hostName),
            textAlign: TextAlign.center,
            style: AppType.ui(size: 14, color: Colors.white70),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.openEachRound(MoneyFormatter.compactEtb(table.stakeMinor), MoneyFormatter.compactEtb(table.winnerGetsMinor)),
            textAlign: TextAlign.center,
            style: AppType.ui(size: 13, weight: FontWeight.w600, color: AppColors.gold),
          ),
          const SizedBox(height: 20),
          if (host)
            FilledButton.icon(
              onPressed: busy || !table.canStart(me) ? null : onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(context.l10n.startButton),
            ),
          TextButton(onPressed: busy ? null : onLeave, child: Text(context.l10n.leaveTheRoom)),
        ]),
      ),
    );
  }
}

/// Side stakes of the next round: open offers to match, matched ones, and
/// my results after the round. "Offer a stake" while stakes are open.
class SideStakesPanel extends StatelessWidget {
  const SideStakesPanel({
    super.key,
    required this.table,
    required this.me,
    required this.stakes,
    required this.stakesRound,
    required this.busy,
    required this.onOffer,
    required this.onTake,
    required this.onWithdraw,
  });

  final KartaTable table;
  final String? me;
  final List<KartaSideStake> stakes;
  final int stakesRound;
  final bool busy;
  final VoidCallback onOffer;
  final ValueChanged<KartaSideStake> onTake;
  final ValueChanged<KartaSideStake> onWithdraw;

  String _name(String id) => id == me ? appL10n.commonYou : table.nameOf(id).split(' ').first;

  @override
  Widget build(BuildContext context) {
    final open = table.stakesOpen;
    final shown = stakes.where((s) => s.status != 'RETURNED' || s.involves(me)).toList();
    final myNet = stakes.fold<int>(0, (sum, s) => sum + s.resultFor(me));
    final receiver = table.nextReceiverId;
    final title = open && receiver != null
        ? context.l10n.stakesOnVs(_name(table.starterId), _name(receiver))
        : context.l10n.stakesRound(stakesRound);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      constraints: const BoxConstraints(maxHeight: 190),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(
            child: Text(title, style: AppType.ui(size: 13, weight: FontWeight.w800, color: Colors.white)),
          ),
          if (open)
            TextButton.icon(
              onPressed: busy ? null : onOffer,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(context.l10n.offerAStake),
            ),
        ]),
        if (myNet != 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              myNet > 0
                  ? context.l10n.sideStakesWon(MoneyFormatter.compactEtb(myNet))
                  : context.l10n.sideStakesLost(MoneyFormatter.compactEtb(-myNet)),
              style: AppType.ui(size: 13, weight: FontWeight.w700, color: myNet > 0 ? AppColors.gold : Colors.white70),
            ),
          ),
        if (shown.isEmpty)
          Text(
            open ? context.l10n.sideStakesHint : context.l10n.sideStakesNone,
            style: AppType.ui(size: 12.5, color: Colors.white60),
          )
        else
          Flexible(
            child: ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: [
              for (final stake in shown) _StakeRow(
                stake: stake,
                me: me,
                name: _name,
                busy: busy,
                open: open,
                onTake: onTake,
                onWithdraw: onWithdraw,
              ),
            ]),
          ),
      ]),
    );
  }
}

class _StakeRow extends StatelessWidget {
  const _StakeRow({
    required this.stake,
    required this.me,
    required this.name,
    required this.busy,
    required this.open,
    required this.onTake,
    required this.onWithdraw,
  });

  final KartaSideStake stake;
  final String? me;
  final String Function(String id) name;
  final bool busy;
  final bool open;
  final ValueChanged<KartaSideStake> onTake;
  final ValueChanged<KartaSideStake> onWithdraw;

  @override
  Widget build(BuildContext context) {
    final amount = MoneyFormatter.compactEtb(stake.amountMinor);
    final who = stake.backerId == me
        ? context.l10n.sideBackMine(name(stake.backerId), name(stake.backedId), amount)
        : context.l10n.sideBackOther(name(stake.backerId), name(stake.backedId), amount);
    final detail = switch (stake.status) {
      'MATCHED' => context.l10n.sideMatchedBy(name(stake.takerId ?? ''), name(stake.opposedId)),
      'SETTLED' => stake.resultFor(me) > 0
          ? context.l10n.sideYouWon(amount)
          : stake.resultFor(me) < 0
              ? context.l10n.sideYouLost(amount)
              : context.l10n.sideWon(name(stake.winnerId == stake.backedId ? stake.backerId : stake.takerId ?? '')),
      'RETURNED' => context.l10n.sideReturned,
      _ => context.l10n.sideOpen,
    };
    final Widget? action = !open || busy
        ? null
        : stake.isOffered && stake.backerId == me
            ? TextButton(onPressed: () => onWithdraw(stake), child: Text(context.l10n.withdrawButton))
            : stake.canTake(me)
                // The amount is in the row; the button names the side I take.
                ? FilledButton(
                    onPressed: () => onTake(stake),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: Text(context.l10n.sideMatchOn(name(stake.opposedId)), maxLines: 1, overflow: TextOverflow.ellipsis),
                  )
                : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(who, style: AppType.ui(size: 13, weight: FontWeight.w700, color: Colors.white)),
            Text(detail, style: AppType.ui(size: 12, color: Colors.white60)),
          ]),
        ),
        if (action != null) ...[
          const SizedBox(width: 8),
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 150), child: action),
        ],
      ]),
    );
  }
}

/// Small amounts, in birr, offered as quick picks for a side stake.
const _quickBirr = [5, 10, 20, 50, 100, 200, 500, 1000];

/// Choose a new stake (up or down) for the next rounds.
class StakeChangeSheet extends StatefulWidget {
  const StakeChangeSheet({super.key, required this.currentMinor});
  final int currentMinor;

  @override
  State<StakeChangeSheet> createState() => _StakeChangeSheetState();
}

class _StakeChangeSheetState extends State<StakeChangeSheet> {
  final _custom = TextEditingController();

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.currentMinor;
    final options = [for (final birr in lobbyStakesEtb) birr * 100]..removeWhere((v) => v == current);
    final customBirr = int.tryParse(_custom.text.trim());
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.l10n.kartaCallNewStake, style: AppType.ui(size: 18, weight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            context.l10n.callSheetText(MoneyFormatter.compactEtb(current)),
            style: AppType.ui(size: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final value in options)
              ActionChip(
                avatar: Icon(value > current ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 16),
                label: Text(MoneyFormatter.compactEtb(value)),
                onPressed: () => Navigator.pop(context, value),
              ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _custom,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: context.l10n.otherAmountEtb, isDense: true),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: customBirr == null || customBirr < 5 || customBirr * 100 == current
                  ? null
                  : () => Navigator.pop(context, customBirr * 100),
              child: Text(context.l10n.callButton),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Back one of the two players of the next round for an amount.
class SideStakeOfferSheet extends StatefulWidget {
  const SideStakeOfferSheet({
    super.key,
    required this.table,
    required this.me,
    required this.starterId,
    required this.receiverId,
  });

  final KartaTable table;
  final String? me;
  final String starterId;
  final String receiverId;

  @override
  State<SideStakeOfferSheet> createState() => _SideStakeOfferSheetState();
}

class _SideStakeOfferSheetState extends State<SideStakeOfferSheet> {
  late String _backed = widget.receiverId;
  int? _amount;

  String _name(String id) => id == widget.me ? context.l10n.commonYou : widget.table.nameOf(id).split(' ').first;

  @override
  Widget build(BuildContext context) {
    // Up to 10× the table stake, never above 10,000 ETB.
    final cap = (widget.table.stakeMinor * 10).clamp(500, 1000000);
    final amounts = [for (final birr in _quickBirr) birr * 100].where((v) => v <= cap).toList();
    final amount = _amount;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.l10n.offerAStake, style: AppType.ui(size: 18, weight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            context.l10n.offerSheetText,
            style: AppType.ui(size: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: widget.starterId, label: Text(context.l10n.offerDeals(_name(widget.starterId)))),
              ButtonSegment(value: widget.receiverId, label: Text(context.l10n.offerChooses(_name(widget.receiverId)))),
            ],
            selected: {_backed},
            onSelectionChanged: (value) => setState(() => _backed = value.first),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final value in amounts)
              ChoiceChip(
                label: Text(MoneyFormatter.compactEtb(value)),
                selected: amount == value,
                onSelected: (_) => setState(() => _amount = value),
              ),
          ]),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: amount == null ? null : () => Navigator.pop(context, (_backed, amount)),
            child: Text(amount == null
                ? context.l10n.chooseAnAmount
                : context.l10n.offerAmountOn(MoneyFormatter.compactEtb(amount), _name(_backed))),
          ),
        ]),
      ),
    );
  }
}
