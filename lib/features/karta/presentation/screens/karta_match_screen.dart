import 'dart:async';
import 'package:flutter/material.dart';
import 'package:friends_game_app/features/match/domain/table_scene.dart';
import 'package:friends_game_app/features/match/presentation/widgets/heritage_backdrop.dart';
import 'package:friends_game_app/features/match/presentation/widgets/signal_bars.dart';
import 'package:friends_game_app/features/match/presentation/widgets/voice_controls.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/audio/game_sound_service.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/chat/application/match_chat_controller.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/karta/application/karta_match_controller.dart';
import 'package:friends_game_app/features/karta/domain/karta_models.dart';
import 'package:friends_game_app/features/karta/presentation/widgets/karta_cards.dart';
import 'package:friends_game_app/features/match/application/match_net_controller.dart';
import 'package:friends_game_app/features/match/application/match_voice_controller.dart';
import 'package:friends_game_app/features/match/application/match_reactions_controller.dart';
import 'package:friends_game_app/features/match/presentation/match_sheets.dart';
import 'package:friends_game_app/features/match/presentation/widgets/match_back_guard.dart';
import 'package:friends_game_app/features/match/presentation/widgets/celebration.dart';
import 'package:friends_game_app/features/match/presentation/widgets/match_chrome.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Karta Lat Lat table. The server shuffles, deals and decides; this screen
/// lets the chooser pick a rank, lets the starter turn ("lat") the cards,
/// and shows each round's result with its fairness check.
class KartaMatchScreen extends ConsumerStatefulWidget {
  const KartaMatchScreen({super.key, required this.matchId, this.tableMode = false, this.onLeaveTable});
  final String matchId;

  /// One round of a Karta table (shown inside the table screen): no result
  /// screen, the table handles back and leaving, and players waiting in the
  /// queue watch the round.
  final bool tableMode;
  final VoidCallback? onLeaveTable;

  @override
  ConsumerState<KartaMatchScreen> createState() => _KartaMatchScreenState();
}

class _KartaMatchScreenState extends ConsumerState<KartaMatchScreen> with WidgetsBindingObserver {
  String? _pickedRank;

  /// The finished round stays on the table for a moment before the next one.
  KartaRoundEnd? _shownRound;
  Timer? _roundTimer;
  bool _celebrating = false;
  Timer? _celebrationTimer;

  static const _roundPause = Duration(milliseconds: 2400);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(gameSoundServiceProvider).preload();
    Future.microtask(() => ref.read(kartaMatchControllerProvider.notifier).join(widget.matchId));
    Future.microtask(() => ref.read(matchChatControllerProvider.notifier).load(widget.matchId));
    Future.microtask(() => ref.read(matchReactionsProvider.notifier).attach(widget.matchId));
    // Signal bars: measure my connection and hear everyone's while on screen.
    Future.microtask(() => _net.attach(widget.matchId));
    // Live voice: listen at once, the mic stays off until tapped.
    Future.microtask(() => _voice.attach(widget.matchId));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(ref.read(kartaMatchControllerProvider.notifier).recover());
  }

  /// Connection bars for every player (stopped when the screen goes).
  late final MatchNetController _net = ref.read(matchNetProvider.notifier);

  /// Live voice of this match (left when the screen goes).
  late final MatchVoiceController _voice = ref.read(matchVoiceProvider.notifier);

  @override
  void dispose() {
    final net = _net, voice = _voice, matchId = widget.matchId;
    Future.microtask(() => net.detach(matchId));
    Future.microtask(() => voice.detach(matchId));
    _roundTimer?.cancel();
    _celebrationTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _play(GameSound sound, {double volume = 1}) => ref.read(gameSoundServiceProvider).play(sound, volume: volume);

  /// The deck, so a thrown card can fly from it to its place.
  final _deckKey = GlobalKey();

  /// Index (in the dealt cards) of the card just thrown: only that one flies;
  /// cards already on the table when the screen opens simply lie there.
  int? _thrownIndex;

  Offset? _deckCenter() {
    final box = _deckKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }
  void _haptic(void Function() effect) {
    if (ref.read(playerPreferencesProvider).hapticsEnabled) effect();
  }

  void _onChange(KartaMatchViewState? previous, KartaMatchViewState next) {
    final me = ref.read(authControllerProvider).user?.id;
    final before = previous?.game;
    final game = next.game;
    // A table round opened on its own (the lobby's first pairing): the table screen shows it.
    if (!widget.tableMode && game != null && game.isTableRound && before == null) {
      context.go(GameRoutes.kartaTable);
      return;
    }
    if (before == null || game == null) return;

    if (next.shuffleSeq != previous?.shuffleSeq) {
      _play(GameSound.cardShuffle, volume: 0.9);
      if (next.shuffledBy == me) _haptic(HapticFeedback.lightImpact);
    }
    if (game.dealt.length > before.dealt.length) {
      setState(() => _thrownIndex = game.dealt.length - 1);
      _play(GameSound.cardThrow, volume: 0.85);
    } else if (next.roundEnd?.seq != previous?.roundEnd?.seq) {
      _play(GameSound.step, volume: 0.6);
    }
    if (next.roundEnd != null && next.roundEnd!.seq != previous?.roundEnd?.seq) {
      final mine = next.roundEnd!.result.winnerId == me;
      _play(mine ? GameSound.home : GameSound.capture);
      _haptic(mine ? HapticFeedback.mediumImpact : HapticFeedback.lightImpact);
      setState(() => _shownRound = next.roundEnd);
      _roundTimer?.cancel();
      _roundTimer = Timer(_roundPause, () {
        if (!mounted) return;
        // A table round ends with its banner; the next round follows by itself.
        if (widget.tableMode) return;
        setState(() => _shownRound = null);
        if (ref.read(kartaMatchControllerProvider).game?.finished == true) _celebrate();
      });
    } else if (game.finished && !before.finished && _shownRound == null && !widget.tableMode) {
      _celebrate(); // e.g. a resignation
    }
    if (!game.finished && game.currentPlayerId == me && before.currentPlayerId != me && game.calling) {
      _play(GameSound.yourTurn, volume: 0.7);
    }
    if (next.autoPlayedSeq != previous?.autoPlayedSeq && next.autoPlayedBy != null) {
      final text = next.autoPlayedBy == me
          ? context.l10n.autoPlayedMe(next.timing.strikes[me] ?? 0, next.timing.maxStrikes)
          : context.l10n.autoPlayedOther(next.nameOf(next.autoPlayedBy));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 3)));
    }
  }

  void _celebrate() {
    final game = ref.read(kartaMatchControllerProvider).game;
    final me = ref.read(authControllerProvider).user?.id;
    _play(game?.winnerId == me ? GameSound.win : GameSound.lose);
    setState(() => _celebrating = true);
    _celebrationTimer?.cancel();
    _celebrationTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _celebrating = false);
    });
  }

  Future<void> _call() async {
    final rank = _pickedRank;
    if (rank == null) return;
    _haptic(HapticFeedback.lightImpact);
    if (await ref.read(kartaMatchControllerProvider.notifier).call(rank) && mounted) setState(() => _pickedRank = null);
  }

  void _shuffle() {
    _haptic(HapticFeedback.selectionClick);
    ref.read(kartaMatchControllerProvider.notifier).shuffle();
  }

  void _flip() {
    _haptic(HapticFeedback.mediumImpact);
    ref.read(kartaMatchControllerProvider.notifier).flip();
  }

  @override
  Widget build(BuildContext context) => widget.tableMode ? _screen(context) : MatchBackGuard(onBack: _onSystemBack, child: _screen(context));

  /// Phone back: ask before leaving a live match; a finished one opens its result.
  void _onSystemBack() {
    final game = ref.read(kartaMatchControllerProvider).game;
    if (game == null) {
      context.go(GameRoutes.lobby(GameCodes.karta));
      return;
    }
    _exit(game);
  }

  Widget _screen(BuildContext context) {
    ref.listen(kartaMatchControllerProvider, _onChange);
    final match = ref.watch(kartaMatchControllerProvider);
    final me = ref.watch(authControllerProvider.select((auth) => auth.user?.id));
    final socket = ref.watch(gameSocketStatusProvider);
    final chat = ref.watch(matchChatControllerProvider);
    final reactions = ref.watch(matchReactionsProvider);
    final soundOn = ref.watch(playerPreferencesProvider.select((p) => p.soundEnabled));
    final game = match.game;

    if (match.loading || game == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.gameKartaLatLat)),
        body: Center(
          child: match.error == null
              ? const CircularProgressIndicator()
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Padding(padding: const EdgeInsets.all(24), child: Text(match.error!, textAlign: TextAlign.center)),
                  FilledButton(
                      onPressed: () => ref.read(kartaMatchControllerProvider.notifier).join(widget.matchId),
                      child: Text(context.l10n.commonTryAgain)),
                ]),
        ),
      );
    }

    // I sit at the bottom; someone watching a table round sees the receiver there.
    final bottom = game.playerIds.contains(me) ? me : game.callerId;
    final opponent = game.otherThan(bottom);
    final shown = _shownRound;
    final dealt = shown?.dealt ?? game.dealt;
    final connected = socket == GameSocketStatus.connected;
    final myTurn = shown == null && !game.finished && game.currentPlayerId == me;
    final canAct = myTurn && connected && match.pendingCommandId == null && !match.recovering;
    final calledRank = shown?.result.rank ?? game.calledRank;

    Widget seat(String? userId) => _Seat(
          userId: userId,
          isMe: userId == me,
          name: userId == me ? context.l10n.commonYou : match.nameOf(userId),
          score: game.scoreOf(userId),
          target: game.targetScore,
          role: shown != null || game.finished
              ? null
              : game.starterId == userId
                  ? context.l10n.seatStarter
                  : (widget.tableMode ? context.l10n.seatReceiver : context.l10n.seatChooser),
          active: shown == null && !game.finished && game.currentPlayerId == userId,
          turnEndsAt: game.currentPlayerId == userId ? match.timing.turnEndsAt : null,
          turnSeconds: match.turnSeconds,
          strikes: match.timing.strikes[userId] ?? 0,
          reaction: reactions[userId]?.reaction.display,
          reactionSeq: reactions[userId]?.seq ?? 0,
        );

    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: KartaPalette.feltBottom,
        body: Stack(fit: StackFit.expand, children: [
          // The felt, with the Ethiopian heritage scene in the free space.
          HeritageBackdrop(
            scene: ref.watch(playerPreferencesProvider.select((p) => p.tableScene)),
            base: KartaPalette.feltBottom,
            game: TableGame.karta,
          ),
          SafeArea(
            child: Column(children: [
              MatchConnectionBanner(status: socket, recovering: match.recovering),
              MatchTopBar(
                voice: ref.watch(matchVoiceProvider.select((v) => v.available)),
                unread: chat.unread,
                soundOn: soundOn,
                recovering: match.recovering,
                onExit: () => _exit(game),
                onChat: () => openMatchChat(context, ref),
                onReact: () => showMatchReactionPicker(context, ref),
                onToggleSound: () => ref.read(playerPreferencesProvider.notifier).setSound(!soundOn),
                onMenu: () => _openMenu(game),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(children: [
                    seat(opponent),
                    const SizedBox(height: 8),
                    _Lane(
                        cards: [for (final (i, d) in dealt.indexed) if (d.playerId == opponent) (i, d.card)],
                        thrownIndex: _thrownIndex,
                        deckCenter: _deckCenter,
                        winning: shown?.result.winnerId == opponent ? shown!.result.card : null),
                    Expanded(
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        // Both shrink to the height left (a room's strip takes some).
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _Deck(
                            key: _deckKey,
                            cardsLeft: 52 - dealt.length,
                            enabled: canAct && !game.calling,
                            onTap: _flip,
                            towardTop: game.receiverId != bottom,
                            shuffleSeq: match.shuffleSeq,
                            onShuffle: shown == null && connected && match.pendingCommandId == null && game.canShuffle(me) ? _shuffle : null,
                            shufflesLeft: game.shufflesLeft,
                          ),
                        ),
                        const SizedBox(width: 22),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 170),
                              child: _CalledRank(
                                rank: calledRank,
                                caller: calledRank == null ? null : (game.callerId == me ? context.l10n.commonYou : match.nameOf(game.callerId)),
                                left: shown == null ? game.calledLeft : null,
                                round: shown?.result.round ?? game.round,
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    _Lane(
                        cards: [for (final (i, d) in dealt.indexed) if (d.playerId == bottom) (i, d.card)],
                        thrownIndex: _thrownIndex,
                        deckCenter: _deckCenter,
                        winning: shown?.result.winnerId == bottom ? shown!.result.card : null),
                    const SizedBox(height: 8),
                    seat(bottom),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (match.error != null) MatchInlineMessage(message: match.error!),
                  if (shown != null)
                    _RoundBanner(round: shown, mine: shown.result.winnerId == me, winner: match.nameOf(shown.result.winnerId))
                  else if (game.finished && widget.tableMode)
                    Text(context.l10n.nextRoundStarting, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontWeight: FontWeight.w600))
                  else if (game.finished)
                    FilledButton.icon(
                      onPressed: () => context.pushReplacement(GameRoutes.result(GameCodes.karta, widget.matchId)),
                      icon: const Icon(Icons.emoji_events_outlined),
                      label: Text(context.l10n.viewResult),
                    )
                  else if (myTurn && game.calling)
                    _RankPicker(picked: _pickedRank, enabled: canAct, onPick: (rank) => setState(() => _pickedRank = rank), onCall: _call)
                  else if (myTurn)
                    _LatButton(enabled: canAct, forMe: game.receiverId == me, receiver: match.nameOf(game.receiverId), onTap: _flip)
                  else
                    Text(
                      !connected
                          ? context.l10n.reconnecting
                          : game.calling
                              ? context.l10n.kartaChoosingRank(match.nameOf(game.currentPlayerId))
                              : game.receiverId == me
                                  ? context.l10n.kartaDealsForYou(match.nameOf(game.starterId))
                                  : context.l10n.kartaDealsFor(match.nameOf(game.starterId), match.nameOf(game.receiverId)),
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontWeight: FontWeight.w600),
                    ),
                ]),
              ),
            ]),
          ),
          if (shown != null)
            IgnorePointer(
                child: Confetti(key: ValueKey('round-${shown.seq}'), seed: shown.seq, count: shown.result.winnerId == me ? 60 : 24)),
          if (_celebrating)
            Positioned.fill(
              child: WinCelebration(
                title: game.winnerId == me ? context.l10n.youWonBig : context.l10n.nameWonBig(match.nameOf(game.winnerId).toUpperCase()),
                subtitle: game.finishReason == 'RESIGN'
                    ? context.l10n.byResignation
                    : '${game.scoreOf(game.winnerId)} – ${game.scoreOf(game.otherThan(game.winnerId))}',
                onDismiss: () => setState(() => _celebrating = false),
              ),
            ),
        ]),
      ),
    );
  }

  Future<void> _exit(KartaGame game) async {
    if (widget.tableMode) {
      widget.onLeaveTable?.call();
      return;
    }
    if (game.finished) {
      context.pushReplacement(GameRoutes.result(GameCodes.karta, widget.matchId));
      return;
    }
    if (!await confirmLeaveMatch(context, widget.matchId) || !mounted) return;
    final ok = await ref.read(kartaMatchControllerProvider.notifier).resign();
    if (ok && mounted) context.go(GameRoutes.lobby(GameCodes.karta));
  }

  Future<void> _openMenu(KartaGame game) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.verified_user_outlined),
              title: Text(context.l10n.fairDeck),
              subtitle: Text(context.l10n.fairDeckSealed(
                  game.deckCommitment.length >= 12 ? game.deckCommitment.substring(0, 12) : game.deckCommitment)),
              onTap: () {
                Navigator.pop(sheet);
                showKartaRules(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(context.l10n.lobbyHowToPlay),
              onTap: () {
                Navigator.pop(sheet);
                showKartaRules(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.sync_rounded),
              title: Text(context.l10n.syncGame),
              onTap: () {
                Navigator.pop(sheet);
                ref.read(kartaMatchControllerProvider.notifier).recover();
              },
            ),
            if (!game.finished && !widget.tableMode)
              ListTile(
                leading: Icon(Icons.flag_outlined, color: Theme.of(context).colorScheme.error),
                title: Text(context.l10n.resign, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                onTap: () async {
                  Navigator.pop(sheet);
                  if (await confirmLeaveMatch(context, widget.matchId)) await ref.read(kartaMatchControllerProvider.notifier).resign();
                },
              ),
          ]),
        ),
      );
}

/// Rules in plain words (also reachable from the lobby).
Future<void> showKartaRules(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.l10n.kartaRulesTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            _Rule(Icons.record_voice_over_outlined, context.l10n.kartaRuleChoose, context.l10n.kartaRuleChooseText),
            _Rule(Icons.style_outlined, context.l10n.kartaRuleLat, context.l10n.kartaRuleLatText),
            _Rule(Icons.emoji_events_outlined, context.l10n.kartaRuleCatch, context.l10n.kartaRuleCatchText),
            _Rule(Icons.workspace_premium_outlined, context.l10n.kartaRuleFirstTo3, context.l10n.kartaRuleFirstTo3Text),
            _Rule(Icons.table_restaurant_outlined, context.l10n.kartaRuleTable, context.l10n.kartaRuleTableText),
            _Rule(Icons.verified_user_outlined, context.l10n.fairDeck, context.l10n.kartaRuleFairText),
          ]),
        ),
      ),
    );

class _Rule extends StatelessWidget {
  const _Rule(this.icon, this.title, this.text);
  final IconData icon;
  final String title;
  final String text;
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(text),
      );
}

class _Seat extends StatelessWidget {
  const _Seat({
    this.userId,
    this.isMe = false,
    required this.name,
    required this.score,
    required this.target,
    required this.role,
    required this.active,
    required this.turnEndsAt,
    required this.turnSeconds,
    required this.strikes,
    this.reaction,
    this.reactionSeq = 0,
  });

  /// Whose seat (their connection bars and voice mark), and whether it is mine.
  final String? userId;
  final bool isMe;
  final String name;
  final int score;
  final int target;

  /// STARTER (deals) or CHOOSER (names the rank); null between rounds.
  final String? role;
  final bool active;
  final DateTime? turnEndsAt;
  final int turnSeconds;
  final int strikes;
  final String? reaction;
  final int reactionSeq;

  @override
  Widget build(BuildContext context) {
    final remaining = turnEndsAt?.difference(DateTime.now());
    final fraction = remaining == null ? 0.0 : (remaining.inMilliseconds / (turnSeconds * 1000)).clamp(0.0, 1.0);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: active ? 0.32 : 0.18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: active ? KartaPalette.gold : Colors.white.withValues(alpha: 0.08), width: active ? 1.6 : 1),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: KartaPalette.gold.withValues(alpha: 0.18),
            child: Text(name.characters.first.toUpperCase(), style: const TextStyle(color: KartaPalette.gold, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Row(children: [
              Flexible(
                child: Text(name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 6),
              PlayerSignal(userId: userId),
              PlayerVoice(userId: userId, isMe: isMe),
              if (role != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: role == context.l10n.seatStarter ? KartaPalette.gold : Colors.transparent,
                    border: Border.all(color: KartaPalette.gold),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    role!,
                    style: TextStyle(
                      color: role == context.l10n.seatStarter ? KartaPalette.ink : KartaPalette.gold,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
              if (reaction != null) ...[
                const SizedBox(width: 8),
                TweenAnimationBuilder<double>(
                  key: ValueKey(reactionSeq),
                  tween: Tween(begin: 0.4, end: 1),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.elasticOut,
                  builder: (context, s, child) => Transform.scale(scale: s, child: child),
                  child: Text(reaction!, style: const TextStyle(fontSize: 18)),
                ),
              ],
            ]),
          ),
          // Score pips: first to [target].
          for (var i = 0; i < target; i++)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < score ? KartaPalette.gold : Colors.transparent,
                  border: Border.all(color: KartaPalette.gold, width: 1.6),
                ),
              ),
            ),
        ]),
        if (strikes > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(context.l10n.awayStrikes(strikes), style: const TextStyle(color: Color(0xFFFF8A65), fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        // Move clock: empties smoothly until the deadline.
        if (active && remaining != null && fraction > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(turnEndsAt),
              tween: Tween(begin: fraction, end: 0),
              duration: remaining,
              builder: (context, value, _) => ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 4,
                  backgroundColor: Colors.white12,
                  color: value > 0.33 ? KartaPalette.gold : const Color(0xFFFF7043),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// One player's cards this round, overlapped, newest on the right.
class _Lane extends StatelessWidget {
  const _Lane({required this.cards, required this.deckCenter, this.thrownIndex, this.winning});

  /// This player's cards with their place in the deal (oldest first).
  final List<(int, KartaCard)> cards;
  final int? thrownIndex;
  final Offset? Function() deckCenter;
  final KartaCard? winning;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: kartaCardSize(52).height + 6,
        child: LayoutBuilder(builder: (context, constraints) {
          const width = 52.0;
          final visible = cards.length > 9 ? cards.sublist(cards.length - 9) : cards;
          final step = visible.length <= 1 ? 0.0 : ((constraints.maxWidth - width) / (visible.length - 1)).clamp(0.0, 30.0);
          final total = width + step * (visible.length - 1);
          final left = (constraints.maxWidth - total) / 2;
          return Stack(clipBehavior: Clip.none, children: [
            if (cards.isEmpty) Center(child: Text('—', style: TextStyle(color: Colors.white.withValues(alpha: 0.2), fontSize: 18))),
            for (var i = 0; i < visible.length; i++)
              Positioned(
                left: left + i * step,
                top: 3,
                child: Builder(builder: (context) {
                  final (index, card) = visible[i];
                  final highlight = winning != null && i == visible.length - 1 && card == winning;
                  return index == thrownIndex
                      ? KartaThrowIn(
                          key: ValueKey('thrown-$index'),
                          card: card,
                          width: width,
                          highlight: highlight,
                          seed: index,
                          deckCenter: deckCenter,
                        )
                      : KartaCardFace(key: ValueKey('card-$index'), card: card, width: width, highlight: highlight);
                }),
              ),
          ]);
        }),
      );
}

/// The deck in the dealer's hand. When it is my turn to deal it glows and
/// invites the throw: press and the top card slides off under the thumb,
/// release (or flick it toward a lane) to lat it. While the chooser picks a
/// rank, the dealer gets a small Shuffle button; a shuffle (mine or the
/// dealer's) riffles the deck on both phones.
class _Deck extends StatefulWidget {
  const _Deck({
    super.key,
    required this.cardsLeft,
    required this.enabled,
    required this.onTap,
    required this.shuffleSeq,
    this.towardTop = true,
    this.onShuffle,
    this.shufflesLeft = 0,
  });
  final int cardsLeft;
  final bool enabled;
  final VoidCallback onTap;

  /// The next card goes to the top lane (the opponent); else to mine.
  final bool towardTop;
  final int shuffleSeq;

  /// Set while I may shuffle (I deal and the rank is not called yet).
  final VoidCallback? onShuffle;
  final int shufflesLeft;

  @override
  State<_Deck> createState() => _DeckState();
}

class _DeckState extends State<_Deck> with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  bool _pressed = false;
  bool _shuffling = false;

  @override
  void initState() {
    super.initState();
    _syncGlow();
  }

  @override
  void didUpdateWidget(covariant _Deck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) _syncGlow();
    if (oldWidget.shuffleSeq != widget.shuffleSeq) _shuffling = true;
    if (!widget.enabled) _pressed = false;
  }

  void _syncGlow() {
    if (widget.enabled) {
      _glow.repeat(reverse: true);
    } else {
      _glow
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  void _throw() {
    if (!widget.enabled) return;
    setState(() => _pressed = false);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final cardsLeft = widget.cardsLeft;
    final enabled = widget.enabled;
    // A few edges show while the deck is thick; one card at the end.
    final layers = cardsLeft <= 0 ? 0 : (cardsLeft / 10).ceil().clamp(1, 5);
    // The top card under the thumb: pushed a little toward its lane.
    final push = _pressed ? Offset(3, widget.towardTop ? -12 : 10) : Offset.zero;

    final deck = SizedBox(
      width: 84,
      height: kartaCardSize(70).height + 12,
      child: KartaShuffle(
        seq: widget.shuffleSeq,
        onDone: () {
          if (mounted) setState(() => _shuffling = false);
        },
        // Held in the hand: tilted a little, edges fanned.
        child: Transform.rotate(
          angle: -0.1,
          child: AnimatedBuilder(
            animation: _glow,
            builder: (context, _) => Stack(clipBehavior: Clip.none, children: [
              for (var i = 0; i < layers; i++)
                Positioned(
                  left: 2 + i * 1.6,
                  top: 10 - i * 2.4,
                  child: i == layers - 1
                      ? AnimatedSlide(
                          offset: Offset(push.dx / 70, push.dy / 98),
                          duration: const Duration(milliseconds: 110),
                          curve: Curves.easeOut,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(7),
                              boxShadow: enabled
                                  ? [
                                      BoxShadow(
                                        color: KartaPalette.gold.withValues(alpha: 0.35 + 0.35 * _glow.value),
                                        blurRadius: 10 + 10 * _glow.value,
                                        spreadRadius: 1 + 2 * _glow.value,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: const KartaCardBack(width: 70),
                          ),
                        )
                      : const KartaCardBack(width: 70),
                ),
            ]),
          ),
        ),
      ),
    );

    final Widget label;
    if (_shuffling) {
      label = _DeckLabel(text: context.l10n.shuffling, color: Colors.white.withValues(alpha: 0.8));
    } else if (enabled) {
      label = _DeckChip(icon: Icons.touch_app_rounded, text: context.l10n.tapToLat, filled: true);
    } else if (widget.onShuffle != null) {
      label = Tooltip(
        message: context.l10n.shuffleTooltip(widget.shufflesLeft),
        child: _DeckChip(icon: Icons.shuffle_rounded, text: context.l10n.shuffleChip(widget.shufflesLeft), onTap: widget.onShuffle),
      );
    } else {
      label = _DeckLabel(text: context.l10n.cardsLeft(cardsLeft), color: Colors.white.withValues(alpha: 0.7));
    }

    return Semantics(
      button: enabled,
      label: [context.l10n.deckLabel(cardsLeft), if (enabled) context.l10n.deckTapToThrow].join(' '),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTap: enabled ? _throw : null,
          // A flick up or down throws as well (the server decides who receives).
          onVerticalDragStart: enabled ? (_) => setState(() => _pressed = true) : null,
          onVerticalDragEnd: enabled
              ? (details) {
                  if ((details.primaryVelocity ?? 0).abs() > 250) {
                    _throw();
                  } else {
                    setState(() => _pressed = false);
                  }
                }
              : null,
          onVerticalDragCancel: enabled ? () => setState(() => _pressed = false) : null,
          child: deck,
        ),
        const SizedBox(height: 6),
        label,
      ]),
    );
  }
}

class _DeckLabel extends StatelessWidget {
  const _DeckLabel({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 30,
        child: Center(child: Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600))),
      );
}

/// A small pill under the deck: "Tap to LAT" (gold) or the Shuffle button.
class _DeckChip extends StatelessWidget {
  const _DeckChip({required this.icon, required this.text, this.filled = false, this.onTap});
  final IconData icon;
  final String text;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? KartaPalette.ink : KartaPalette.gold;
    return Material(
      color: filled ? KartaPalette.gold : Colors.black.withValues(alpha: 0.25),
      shape: StadiumBorder(side: BorderSide(color: KartaPalette.gold.withValues(alpha: filled ? 1 : 0.8), width: 1.2)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 30,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 5),
              Text(text, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The called rank as a big glowing card (face down until it is called).
class _CalledRank extends StatelessWidget {
  const _CalledRank({required this.rank, required this.caller, required this.left, required this.round});
  final String? rank;
  final String? caller;
  final int? left;
  final int round;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(
          context.l10n.roundUpper(round),
          style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.5),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 380),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack), child: child),
          child: rank == null
              ? const KartaCardBack(key: ValueKey('back'), width: 70)
              : KartaRankCard(key: ValueKey(rank), rank: rank!, width: 70, glow: true),
        ),
        const SizedBox(height: 8),
        Text(
          caller == null ? context.l10n.waitingForCall : [context.l10n.nameCalled(caller!), if (left != null) context.l10n.cardsLeft(left!)].join(' · '),
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ]);
}

/// The chooser picks a rank from a hand of rank cards, then confirms.
class _RankPicker extends StatelessWidget {
  const _RankPicker({required this.picked, required this.enabled, required this.onPick, required this.onCall});
  final String? picked;
  final bool enabled;
  final ValueChanged<String> onPick;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(context.l10n.kartaRuleChoose, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          // Two rows (7 + 6) that always fit the screen width.
          final width = ((constraints.maxWidth - 6 * 6) / 7).clamp(30.0, 46.0);
          return Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 8, children: [
            for (final rank in kartaRanks)
              GestureDetector(
                onTap: enabled ? () => onPick(rank) : null,
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 160),
                  offset: Offset(0, picked == rank ? -0.12 : 0),
                  child: KartaRankCard(rank: rank, width: width, selected: picked == rank),
                ),
              ),
          ]);
        }),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: KartaPalette.gold,
              foregroundColor: KartaPalette.ink,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: enabled && picked != null ? onCall : null,
            child: Text(picked == null ? context.l10n.pickACard : context.l10n.callRank(picked!), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          ),
        ),
      ]);
}

/// The starter's button: says who the next card goes to ("for away" / "for me").
class _LatButton extends StatelessWidget {
  const _LatButton({required this.enabled, required this.forMe, required this.receiver, required this.onTap});
  final bool enabled;
  final bool forMe;
  final String receiver;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: KartaPalette.gold,
            foregroundColor: KartaPalette.ink,
            minimumSize: const Size.fromHeight(56),
          ),
          onPressed: enabled ? onTap : null,
          icon: const Icon(Icons.style_rounded),
          label: Text(
            forMe ? context.l10n.latForMe : context.l10n.latFor(receiver),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: 0.5),
          ),
        ),
      );
}

class _RoundBanner extends StatelessWidget {
  const _RoundBanner({required this.round, required this.mine, required this.winner});
  final KartaRoundEnd round;
  final bool mine;
  final String winner;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.7, end: 1),
        duration: const Duration(milliseconds: 420),
        curve: Curves.elasticOut,
        builder: (context, s, child) => Transform.scale(scale: s, child: child),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            mine ? context.l10n.youTakeRound(round.result.round) : context.l10n.nameTakesRound(winner.toUpperCase(), round.result.round),
            style: const TextStyle(color: KartaPalette.gold, fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            '${context.l10n.cardOnFlip(round.result.card.label, round.result.flips)}  ·  ${round.verified ? context.l10n.fairDeckVerified : context.l10n.deckCheckUnavailable}',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ]),
      );
}
