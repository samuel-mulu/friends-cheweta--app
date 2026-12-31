import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/features/match/domain/table_scene.dart';
import 'package:friends_game_app/features/match/presentation/widgets/heritage_backdrop.dart';
import 'package:friends_game_app/core/audio/game_sound_service.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/chat/application/match_chat_controller.dart';
import 'package:friends_game_app/features/dama/application/dama_match_controller.dart';
import 'package:friends_game_app/features/dama/application/dama_selection.dart';
import 'package:friends_game_app/features/dama/domain/dama_models.dart';
import 'package:friends_game_app/features/dama/presentation/dama_presenter.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_board.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_claim.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_paint.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_seat.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/variant_picker.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/match/application/match_net_controller.dart';
import 'package:friends_game_app/features/match/application/match_voice_controller.dart';
import 'package:friends_game_app/features/match/application/match_reactions_controller.dart';
import 'package:friends_game_app/features/match/presentation/match_sheets.dart';
import 'package:friends_game_app/features/match/presentation/widgets/match_back_guard.dart';
import 'package:friends_game_app/features/match/presentation/widgets/celebration.dart';
import 'package:friends_game_app/features/match/presentation/widgets/match_chrome.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Live Dama match. The server decides everything; this screen shows the
/// board, lets the player pick one of the legal moves, and celebrates.
class DamaMatchScreen extends ConsumerStatefulWidget {
  const DamaMatchScreen({super.key, required this.matchId});
  final String matchId;

  @override
  ConsumerState<DamaMatchScreen> createState() => _DamaMatchScreenState();
}

class _DamaMatchScreenState extends ConsumerState<DamaMatchScreen> with WidgetsBindingObserver {
  DamaSelection _selection = DamaSelection.none;

  /// Legal moves the current selection was made from (reset when they change).
  List<DamaMove> _selectionBase = const [];
  int? _selectionVersion;

  /// Free capture: a multi-capture sent to the server, shown as played until
  /// its answer.
  DamaMove? _sent;

  /// Ends an open multi-capture just before my time does.
  Timer? _chainTimer;

  /// Sent this long before the deadline, so the server has it in time.
  static const _chainMargin = Duration(seconds: 3);
  bool _lastMovePromoted = false;
  bool _celebrating = false;
  Timer? _celebrationTimer;
  String? _nudge;
  Timer? _nudgeTimer;

  /// Claims: the opponent's piece I say forgot to capture.
  int? _claimTarget;

  /// What the claim button or its answer has to say, above the board.
  String? _claimText;
  Timer? _claimTextTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(gameSoundServiceProvider).preload();
    Future.microtask(() => ref.read(damaMatchControllerProvider.notifier).join(widget.matchId));
    Future.microtask(() => ref.read(matchChatControllerProvider.notifier).load(widget.matchId));
    Future.microtask(() => ref.read(matchReactionsProvider.notifier).attach(widget.matchId));
    // Signal bars: measure my connection and hear everyone's while on screen.
    Future.microtask(() => _net.attach(widget.matchId));
    // Live voice: listen at once, the mic stays off until tapped.
    Future.microtask(() => _voice.attach(widget.matchId));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(ref.read(damaMatchControllerProvider.notifier).recover());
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
    _celebrationTimer?.cancel();
    _nudgeTimer?.cancel();
    _claimTextTimer?.cancel();
    _chainTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _play(GameSound sound, {double volume = 1}) => ref.read(gameSoundServiceProvider).play(sound, volume: volume);

  void _haptic(void Function() effect) {
    if (ref.read(playerPreferencesProvider).hapticsEnabled) effect();
  }

  void _explain(String? text) {
    if (text == null) return;
    _haptic(HapticFeedback.selectionClick);
    _nudgeTimer?.cancel();
    setState(() => _nudge = text);
    _nudgeTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _nudge = null);
    });
  }

  void _sayClaim(String text) {
    _claimTextTimer?.cancel();
    setState(() => _claimText = text);
    _claimTextTimer = Timer(const Duration(milliseconds: 3800), () {
      if (mounted) setState(() => _claimText = null);
    });
  }

  /// The claim button. It looks and answers the same whether or not a capture
  /// was missed: only the server knows, and only a claim finds out.
  void _onClaimButton(DamaPresenter view) {
    if (!view.canAct) return _explain(view.tapExplanation);
    _haptic(HapticFeedback.selectionClick);
    // Mid-capture I have already begun to move.
    if (!view.canClaim || _selection.steps.isNotEmpty) return _sayClaim(context.l10n.damaClaimUsed);
    final target = _claimTarget;
    if (target == null) return _sayClaim(context.l10n.damaClaimPick);
    setState(() => _claimText = null);
    unawaited(ref.read(damaMatchControllerProvider.notifier).claim(target));
  }

  void _onClaimAnswer(DamaClaimNotice notice) {
    final mine = notice.playerId == ref.read(authControllerProvider).user?.id;
    if (!notice.right) {
      if (mine) _sayClaim(context.l10n.damaClaimWrong);
      return;
    }
    _haptic(HapticFeedback.mediumImpact);
    _play(GameSound.capture);
    final match = ref.read(damaMatchControllerProvider);
    final claimer = match.participant(notice.playerId)?.shortName ?? context.l10n.opponent;
    final other = match.game?.players.where((p) => p.userId != notice.playerId).firstOrNull;
    final loser = match.participant(other?.userId)?.shortName ?? context.l10n.opponent;
    _sayClaim(mine ? context.l10n.damaClaimRight(loser) : context.l10n.damaClaimLost(claimer));
  }

  void _onTap(DamaPresenter view, int square) {
    if (!view.canAct) return _explain(view.tapExplanation);
    if (view.freeCapture) return _onFreeTap(view, square);
    final result = DamaPicker.tap(view.legal, _selection, square);
    if (result.send case final move?) {
      _haptic(HapticFeedback.lightImpact);
      setState(() => _selection = DamaSelection.none);
      ref.read(damaMatchControllerProvider.notifier).move(move);
      return;
    }
    if (result.selection.isEmpty && _selection.isEmpty) return _explain(view.tapExplanation);
    _haptic(HapticFeedback.selectionClick);
    setState(() => _selection = result.selection);
  }

  /// Free capture: a jump that can go on keeps the turn until I jump again or
  /// stop; a jump made can't be taken back.
  void _onFreeTap(DamaPresenter view, int square) {
    final before = _selection;
    if (view.canClaim && before.steps.isEmpty && view.game.pieceAt(square)?.color == view.myColor.opponent) {
      _haptic(HapticFeedback.selectionClick);
      setState(() {
        _selection = DamaSelection.none;
        _claimText = null;
        _claimTarget = _claimTarget == square ? null : square;
      });
      return;
    }
    if (_claimTarget != null) setState(() => _claimTarget = null);
    final result = DamaPicker.tapFree(view.legal, before, square, hold: view.claims);
    if (result.send case final move?) {
      _haptic(HapticFeedback.lightImpact);
      unawaited(_send(move));
      return;
    }
    final after = result.selection;
    if (after.isEmpty && before.isEmpty) return _explain(view.tapExplanation);
    if (after.steps.isNotEmpty && after.steps.length == before.steps.length) return _explain(view.claims ? context.l10n.damaChainNext : context.l10n.damaChainTap);
    _haptic(after.steps.isEmpty ? HapticFeedback.selectionClick : HapticFeedback.lightImpact);
    setState(() => _selection = after);
    if (before.steps.isEmpty && after.steps.isNotEmpty) _armChainTimer(view.match.timing.turnEndsAt);
  }

  void _armChainTimer(DateTime? turnEndsAt) {
    _chainTimer?.cancel();
    if (turnEndsAt == null) return;
    final wait = turnEndsAt.difference(DateTime.now()) - _chainMargin;
    _chainTimer = Timer(wait.isNegative ? Duration.zero : wait, _stopHere);
  }

  /// End an open multi-capture with the jumps made so far.
  void _stopHere() {
    _chainTimer?.cancel();
    if (!mounted) return;
    final match = ref.read(damaMatchControllerProvider);
    if (match.game == null) return;
    final view = DamaPresenter(
      match: match,
      me: ref.read(authControllerProvider).user?.id,
      connected: ref.read(gameSocketStatusProvider) == GameSocketStatus.connected,
    );
    final chain = view.isMyTurn ? DamaPicker.chain(match.legalMoves, _selection) : null;
    if (chain == null) return;
    if (!view.canAct) {
      // Offline or syncing: try again until the server moves on without me.
      _chainTimer = Timer(const Duration(milliseconds: 400), _stopHere);
      return;
    }
    _haptic(HapticFeedback.lightImpact);
    unawaited(_send(chain));
  }

  /// Send a move of a free-capture game. A multi-capture under way stays on
  /// screen as played; if it doesn't get through, it is open again.
  Future<void> _send(DamaMove move) async {
    final open = _selection.steps.isNotEmpty ? _selection : null;
    final deadline = ref.read(damaMatchControllerProvider).timing.turnEndsAt;
    final version = _selectionVersion;
    _chainTimer?.cancel();
    setState(() {
      _selection = DamaSelection.none;
      _sent = open == null ? null : move;
    });
    final ok = await ref.read(damaMatchControllerProvider.notifier).move(move);
    if (ok || open == null || !mounted || _selectionVersion != version) return;
    setState(() {
      _sent = null;
      _selection = open;
    });
    if (deadline != null && DateTime.now().isBefore(deadline)) {
      final wait = deadline.difference(DateTime.now()) - _chainMargin;
      _chainTimer = Timer(wait < const Duration(milliseconds: 400) ? const Duration(milliseconds: 400) : wait, _stopHere);
    }
  }

  /// Sounds and moments when the server's game moves on.
  void _onGameChanged(DamaGame? previous, DamaGame? next) {
    if (previous == null || next == null || next.version <= previous.version) return;
    final me = ref.read(authControllerProvider).user?.id;
    final moved = next.lastMove != null && next.lastMove != previous.lastMove;
    if (moved) {
      final mover = previous.pieceAt(next.lastMove!.from);
      _lastMovePromoted = mover != null && !mover.king && next.pieceAt(next.lastMove!.to)?.king == true;
      if (_lastMovePromoted) {
        Future.delayed(Duration(milliseconds: _hopMs * (next.lastMove!.path.length - 1)), () {
          if (mounted) _play(GameSound.home);
        });
      }
    }
    if (next.finished && !previous.finished) {
      // A claim that ends the game: let the piece go first.
      final delay = moved ? _hopMs * next.lastMove!.path.length : (next.board != previous.board ? 1000 : 0);
      Future.delayed(Duration(milliseconds: delay), () {
        if (!mounted) return;
        _play(next.isDraw
            ? GameSound.home
            : next.winnerId == me
                ? GameSound.win
                : GameSound.lose);
        setState(() => _celebrating = true);
        _celebrationTimer?.cancel();
        _celebrationTimer = Timer(const Duration(milliseconds: 2800), _endCelebration);
      });
    } else if (next.currentPlayerId == me && previous.currentPlayerId != me) {
      _play(GameSound.yourTurn, volume: 0.7);
    }
  }

  void _endCelebration() {
    if (mounted && _celebrating) setState(() => _celebrating = false);
  }

  int get _hopMs => ref.read(playerPreferencesProvider).fastAnimations ? 150 : 230;

  @override
  Widget build(BuildContext context) => MatchBackGuard(onBack: () => _onSystemBack(context), child: _screen(context));

  /// Phone back: ask before leaving a live match; a finished one opens its result.
  void _onSystemBack(BuildContext context) {
    final game = ref.read(damaMatchControllerProvider).game;
    if (game == null) {
      context.go(GameRoutes.lobby(GameCodes.dama));
      return;
    }
    _exit(context, game);
  }

  Widget _screen(BuildContext context) {
    ref.listen<DamaGame?>(damaMatchControllerProvider.select((s) => s.game), _onGameChanged);
    ref.listen(damaMatchControllerProvider.select((s) => s.autoPlayNotice), (previous, next) {
      if (next == null || next.seq == previous?.seq) return;
      final me = ref.read(authControllerProvider).user?.id;
      final left = next.maxStrikes - next.strikes;
      final name = ref.read(damaMatchControllerProvider).participant(next.playerId)?.shortName ?? context.l10n.opponent;
      final text = next.playerId == me
          ? (left > 0
              ? context.l10n.autoPlayedMeLeft(next.strikes, next.maxStrikes, left)
              : context.l10n.autoPlayedMe(next.strikes, next.maxStrikes))
          : context.l10n.autoPlayedOtherCount(name, next.strikes, next.maxStrikes);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 3)));
    });
    ref.listen(damaMatchControllerProvider.select((s) => s.claimNotice), (previous, next) {
      if (next != null && next.seq != previous?.seq) _onClaimAnswer(next);
    });
    ref.listen(matchReactionsProvider, (previous, next) {
      final me = ref.read(authControllerProvider).user?.id;
      if (next.entries.any((e) => e.key != me && previous?[e.key]?.seq != e.value.seq)) _play(GameSound.safe, volume: 0.45);
    });

    final match = ref.watch(damaMatchControllerProvider);
    final me = ref.watch(authControllerProvider.select((auth) => auth.user?.id));
    final socket = ref.watch(gameSocketStatusProvider);
    final chat = ref.watch(matchChatControllerProvider);
    final reactions = ref.watch(matchReactionsProvider);
    final soundOn = ref.watch(playerPreferencesProvider.select((p) => p.soundEnabled));

    if (match.loading || match.game == null) {
      return _Loading(error: match.error, onRetry: () => ref.read(damaMatchControllerProvider.notifier).join(widget.matchId));
    }

    final view = DamaPresenter(match: match, me: me, connected: socket == GameSocketStatus.connected);
    final game = view.game;

    // A selection only lives as long as the legal moves it was made from.
    final newTurn = _selectionVersion != game.version;
    if (newTurn) {
      _selectionVersion = game.version;
      _sent = null;
      _claimTarget = null;
      _chainTimer?.cancel();
    }
    if (newTurn || !identical(_selectionBase, view.legal)) {
      _selectionBase = view.legal;
      // No move hints: nothing is picked for the player, even a forced capture.
      // An open multi-capture outlives a resync of the same turn.
      if (newTurn || !view.freeCapture || _selection.steps.isEmpty) _selection = DamaSelection.none;
    }
    final chain = view.freeCapture && view.isMyTurn ? DamaPicker.chain(match.legalMoves, _selection) : null;

    DamaSeat seat(String? userId, {required bool isMe}) {
      final color = game.colorOf(userId) ?? (isMe ? view.myColor : view.myColor.opponent);
      final reaction = reactions[userId];
      final active = !game.finished && game.currentPlayerId == userId;
      return DamaSeat(
        userId: userId,
        name: match.participant(userId)?.shortName ?? (isMe ? context.l10n.commonYou : context.l10n.opponent),
        color: color,
        isMe: isMe,
        active: active,
        captured: game.capturedBy(color),
        turnEndsAt: active ? match.timing.turnEndsAt : null,
        turnSeconds: match.turnSeconds,
        strikes: match.timing.strikes[userId] ?? 0,
        maxStrikes: match.timing.maxStrikes,
        reaction: reaction?.reaction.display,
        reactionSeq: reaction?.seq ?? 0,
        onWarningSecond: isMe ? () => _play(GameSound.tick, volume: 0.6) : null,
      );
    }

    final hint = _nudge ?? (chain != null && view.canAct ? (view.claims ? context.l10n.damaChainNext : context.l10n.damaChainTap) : view.hint);
    final claimNotice = match.claimNotice;
    final claimText = _claimTarget != null && view.canClaim ? context.l10n.damaClaimReady : _claimText;
    final tags = GestureDetector(
      onTap: () => showDamaRules(context, variant: game.variant),
      child: VariantTags(variant: game.variant, emphasized: true),
    );
    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: DamaPalette.tableBottom,
        body: Stack(children: [
          // The dark wood table, with the Ethiopian heritage scene in the free space.
          Positioned.fill(
            child: HeritageBackdrop(
              scene: ref.watch(playerPreferencesProvider.select((p) => p.tableScene)),
              base: DamaPalette.tableBottom,
              game: TableGame.dama,
            ),
          ),
          SafeArea(
            child: Column(children: [
              MatchConnectionBanner(status: socket, recovering: match.recovering),
              MatchTopBar(
                voice: ref.watch(matchVoiceProvider.select((v) => v.available)),
                unread: chat.unread,
                soundOn: soundOn,
                recovering: match.recovering,
                onExit: () => _exit(context, game),
                onChat: () => openMatchChat(context, ref),
                onReact: () => showMatchReactionPicker(context, ref),
                onToggleSound: () => ref.read(playerPreferencesProvider.notifier).setSound(!soundOn),
                onMenu: () => _openMenu(context, match),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  // Seats, banner and board stay together like a table, centred
                  // in the free space; on small phones the board shrinks.
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    // Which Dama this is (እግረኛ / ታንከኛ); tap for the rules.
                    if (view.claims)
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: tags)),
                        const SizedBox(width: 8),
                        DamaClaimButton(
                          ready: view.canClaim && chain == null,
                          picked: _claimTarget != null,
                          onTap: () => _onClaimButton(view),
                        ),
                      ])
                    else
                      tags,
                    const SizedBox(height: 10),
                    seat(view.opponentId, isMe: false),
                    const SizedBox(height: 12),
                    if (view.freeCapture)
                      // One height with and without the button: the board stays put.
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Center(
                          heightFactor: 1,
                          child: chain != null
                              ? _ChainBar(taken: chain.captured.length, claims: view.claims, onStop: view.canAct ? _stopHere : null)
                              : claimText != null && !game.finished
                              ? DamaClaimMessage(text: claimText)
                              : _Banner(text: view.banner, urgent: false),
                        ),
                      )
                    else
                      _Banner(text: view.banner, urgent: view.mustCapture),
                    const SizedBox(height: 10),
                    Flexible(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: DamaBoard(
                          board: game.board,
                          version: game.version,
                          flipped: view.flipped,
                          lastMove: game.lastMove,
                          lastMovePromoted: _lastMovePromoted,
                          selection: _selection,
                          pending: _sent ?? chain,
                          canCapture: view.freeCapture && !view.claims ? DamaPicker.capturing(view.legal) : const {},
                          claimTarget: _claimTarget,
                          claimed: switch (claimNotice) {
                            DamaClaimNotice(:final piece?, :final square, :final seq) => (square: square, piece: piece, seq: seq),
                            _ => null,
                          },
                          onTapSquare: (square) => _onTap(view, square),
                          onHop: (capture) => _play(capture ? GameSound.capture : GameSound.step, volume: capture ? 1 : 0.5),
                          hopMs: _hopMs,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    seat(me, isMe: true),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (match.error != null) MatchInlineMessage(message: match.error!),
                  SizedBox(
                    height: 20,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        hint,
                        key: ValueKey(hint),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  if (view.showDrawCountdown)
                    Text(
                      context.l10n.damaDrawIn(view.pliesBeforeDraw),
                      style: const TextStyle(color: DamaPalette.goldLight, fontSize: 12),
                    ),
                  if (game.finished) ...[
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => context.pushReplacement(GameRoutes.result(GameCodes.dama, widget.matchId)),
                      icon: const Icon(Icons.emoji_events_outlined),
                      label: Text(context.l10n.viewResult),
                    ),
                  ],
                ]),
              ),
            ]),
          ),
          if (_celebrating) Positioned.fill(child: WinCelebration(title: view.banner, subtitle: view.hint, onDismiss: _endCelebration)),
        ]),
      ),
    );
  }

  Future<void> _exit(BuildContext context, DamaGame game) async {
    if (game.finished) {
      context.pushReplacement(GameRoutes.result(GameCodes.dama, widget.matchId));
      return;
    }
    if (!await confirmLeaveMatch(context, widget.matchId) || !context.mounted) return;
    final ok = await ref.read(damaMatchControllerProvider.notifier).resign();
    if (ok && context.mounted) context.go(GameRoutes.lobby(GameCodes.dama));
  }

  Future<void> _openMenu(BuildContext context, DamaMatchViewState match) async {
    final finished = match.game?.finished ?? true;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (match.sessionCode case final code? when code.isNotEmpty)
            ListTile(leading: const Icon(Icons.tag_rounded), title: Text(context.l10n.gameSession(code)), subtitle: Text(context.l10n.sessionCode)),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(context.l10n.lobbyHowToPlay),
            onTap: () {
              Navigator.pop(sheet);
              showDamaRules(context, variant: match.game?.variant);
            },
          ),
          ListTile(
            leading: const Icon(Icons.sync_rounded),
            title: Text(context.l10n.syncGame),
            onTap: () {
              Navigator.pop(sheet);
              ref.read(damaMatchControllerProvider.notifier).recover();
            },
          ),
          if (!finished)
            ListTile(
              leading: Icon(Icons.flag_outlined, color: Theme.of(context).colorScheme.error),
              title: Text(context.l10n.resign, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: () async {
                Navigator.pop(sheet);
                if (await confirmLeaveMatch(context, widget.matchId)) await ref.read(damaMatchControllerProvider.notifier).resign();
              },
            ),
          Consumer(
            builder: (context, ref, _) => SwitchListTile(
              secondary: const Icon(Icons.speed_rounded),
              title: Text(context.l10n.fastAnimationsTitle),
              value: ref.watch(playerPreferencesProvider.select((p) => p.fastAnimations)),
              onChanged: (value) => ref.read(playerPreferencesProvider.notifier).setFastAnimations(value),
            ),
          ),
        ]),
      ),
    );
  }
}

/// The rules in plain words. In a match [type] is that match's Dama type;
/// from the lobby (null) both types are explained.
Future<void> showDamaRules(BuildContext context, {GameVariant? variant}) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Row(children: [
              Expanded(child: Text(context.l10n.damaHowToPlay, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
              if (variant != null && !variant.hasCaptureChoice) VariantTag(variant: variant, emphasized: true, large: true),
            ]),
            if (variant != null && variant.hasCaptureChoice) ...[
              const SizedBox(height: 8),
              VariantTags(variant: variant, emphasized: true, large: true),
            ],
            const SizedBox(height: 12),
            if (variant == null) ...[
              _Rule(Icons.call_split_rounded, context.l10n.damaRuleTypes, context.l10n.damaRuleTypesText),
              for (final each in GameVariants.of('DAMA')) _Rule(each.icon, '${each.name} · ${each.hint}', each.typeRule),
              const Divider(height: 24),
            ],
            _Rule(Icons.grid_on_rounded, context.l10n.damaRuleDark, context.l10n.damaRuleDarkText),
            _Rule(Icons.north_east_rounded, context.l10n.damaRuleMen, context.l10n.damaRuleMenText),
            if (variant != null && variant.freeCapture) ...[
              _Rule(variant.icon, variant.typeName, variant.typeRule),
              if (variant.claims) ...[
                _Rule(CaptureTag.icon(CaptureRule.claim), context.l10n.captureClaim, context.l10n.captureClaimRule),
                const DamaClaimSteps(),
              ] else
                _Rule(Icons.touch_app_outlined, context.l10n.captureFree, context.l10n.damaRuleFreeText),
            ] else ...[
              _Rule(
                Icons.bolt_rounded,
                variant == null ? context.l10n.captureMust : context.l10n.damaRuleCapture,
                variant == null
                    ? context.l10n.damaRuleCaptureAny(GameVariants.damaClassic.name)
                    : variant == GameVariants.damaForward
                        ? context.l10n.damaRuleCaptureForward
                        : context.l10n.damaRuleCaptureBoth,
              ),
              _Rule(Icons.format_list_numbered_rounded, context.l10n.damaRuleMost, context.l10n.damaRuleMostText),
              if (variant == null) ...[
                _Rule(Icons.touch_app_outlined, context.l10n.captureFree, context.l10n.damaRuleFreeText),
                _Rule(CaptureTag.icon(CaptureRule.claim), context.l10n.captureClaim, context.l10n.captureClaimRule),
              ],
            ],
            _Rule(Icons.workspace_premium_rounded, context.l10n.damaRuleKings, context.l10n.damaRuleKingsText),
            _Rule(Icons.emoji_events_outlined, context.l10n.damaRuleWinning, context.l10n.damaRuleWinningText),
            _Rule(Icons.handshake_outlined, context.l10n.damaRuleDraw, context.l10n.damaRuleDrawText),
          ],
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

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.urgent});
  final String text;
  final bool urgent;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
        child: Container(
          key: ValueKey(text),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          decoration: BoxDecoration(
            color: (urgent ? DamaPalette.mustCapture : DamaPalette.gold).withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: urgent ? DamaPalette.mustCapture : DamaPalette.gold),
          ),
          child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
        ),
      );
}

/// Free capture, after a jump that can go on: how many I took, and "Stop here".
class _ChainBar extends StatelessWidget {
  const _ChainBar({required this.taken, required this.onStop, this.claims = false});
  final int taken;

  /// With claims the bar is there after every capture and never says whether
  /// more could be taken.
  final bool claims;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
          child: Semantics(
            liveRegion: true,
            child: Text(
              claims ? context.l10n.damaChainDone(taken) : context.l10n.damaChainMore(taken),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          onPressed: onStop,
          style: FilledButton.styleFrom(
            backgroundColor: DamaPalette.gold,
            foregroundColor: Colors.black,
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          icon: Icon(claims ? Icons.check_rounded : Icons.front_hand_rounded, size: 18),
          label: Text(claims ? context.l10n.damaFinishCapture : context.l10n.damaStopHere, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ]);
}

class _Loading extends StatelessWidget {
  const _Loading({required this.error, required this.onRetry});
  final String? error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.gameDama)),
        body: Center(
          child: error == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: onRetry, child: Text(context.l10n.commonTryAgain)),
                  ]),
                ),
        ),
      );
}
