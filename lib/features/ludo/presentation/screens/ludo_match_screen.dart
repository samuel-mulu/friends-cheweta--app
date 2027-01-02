import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/device/app_return.dart';
import 'package:friends_game_app/features/match/domain/table_scene.dart';
import 'package:friends_game_app/features/match/presentation/widgets/heritage_backdrop.dart';
import 'package:friends_game_app/core/audio/game_sound_service.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/chat/application/match_chat_controller.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/variant_picker.dart';
import 'package:friends_game_app/features/ludo/application/ludo_feedback.dart';
import 'package:friends_game_app/features/ludo/application/ludo_match_controller.dart';
import 'package:friends_game_app/features/ludo/application/ludo_scene.dart';
import 'package:friends_game_app/features/ludo/application/ludo_timeline_controller.dart';
import 'package:friends_game_app/features/match/application/match_net_controller.dart';
import 'package:friends_game_app/features/match/application/match_voice_controller.dart';
import 'package:friends_game_app/features/match/application/match_reactions_controller.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_match_models.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_seats.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/features/ludo/presentation/match_presenter.dart';
import 'package:friends_game_app/features/match/presentation/widgets/celebration.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_board.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_seat.dart';
import 'package:friends_game_app/features/match/presentation/match_info.dart';
import 'package:friends_game_app/features/match/presentation/match_sheets.dart';
import 'package:friends_game_app/features/match/presentation/widgets/match_back_guard.dart';
import 'package:friends_game_app/features/match/presentation/widgets/match_chrome.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/turn_banner.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// In-match screen. Layout works for 2, 3 or 4 players: the board is rotated
/// so the viewer's color sits bottom-left, and every player has a corner seat
/// (avatar, turn ring, own dice). All game outcomes come from the server; the
/// screen only presents them, in order, through the timeline.
class LudoMatchScreen extends ConsumerStatefulWidget {
  const LudoMatchScreen({super.key, required this.matchId});
  final String matchId;

  @override
  ConsumerState<LudoMatchScreen> createState() => _LudoMatchScreenState();
}

class _LudoMatchScreenState extends ConsumerState<LudoMatchScreen> with WidgetsBindingObserver {
  String? _pendingTokenId;

  /// Full-screen win moment, shown once when the result is presented.
  bool _celebrating = false;
  Timer? _celebrationTimer;

  /// Short explanation after a tap that could not act (never fail silently).
  String? _nudge;
  Timer? _nudgeTimer;

  /// "Your turn" is pinged once per turn, keyed by match + state version.
  String? _lastTurnPing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(gameSoundServiceProvider).preload();
    Future.microtask(() => ref.read(ludoMatchControllerProvider.notifier).join(widget.matchId));
    Future.microtask(() => ref.read(matchChatControllerProvider.notifier).load(widget.matchId));
    Future.microtask(() => ref.read(matchReactionsProvider.notifier).attach(widget.matchId));
    // Signal bars: measure my connection and hear everyone's while on screen.
    Future.microtask(() => _net.attach(widget.matchId));
    // Live voice: listen at once, the mic stays off until tapped.
    Future.microtask(() => _voice.attach(widget.matchId));
  }

  final _appReturn = AppReturn();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_appReturn.update(state)) {
      unawaited(ref.read(ludoMatchControllerProvider.notifier).recover(reason: 'app_resume'));
    }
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
    _nudgeTimer?.cancel();
    _celebrationTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String? get _me => ref.read(authControllerProvider).user?.id;

  /// The board was tapped where nothing can act: say why (never fail silently).
  void _explainTap(String? text) {
    if (text == null) return;
    _tick();
    _nudgeTimer?.cancel();
    setState(() => _nudge = text);
    _nudgeTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _nudge = null);
    });
  }

  void _play(LudoFeedback feedback) {
    if (feedback.sound != null) ref.read(gameSoundServiceProvider).play(feedback.sound!, volume: feedback.volume);
    if (!ref.read(playerPreferencesProvider).hapticsEnabled) return;
    switch (feedback.haptic) {
      case LudoHaptic.light:
        HapticFeedback.lightImpact();
      case LudoHaptic.medium:
        HapticFeedback.mediumImpact();
      case LudoHaptic.heavy:
        HapticFeedback.heavyImpact();
      case null:
        break;
    }
  }

  /// A scene started (or the timeline went idle): sounds, and the win's
  /// celebration (a token getting home has only its sound).
  void _onTimeline(LudoTimelineState? previous, LudoTimelineState next) {
    if (previous != null && next.epoch != previous.epoch) {
      // Recovery / rejoin: whatever was mid-flight is gone, including the win moment.
      _celebrationTimer?.cancel();
      if (_celebrating) setState(() => _celebrating = false);
    }
    final scene = next.current;
    if (scene != null && next.sequence != previous?.sequence) {
      _play(sceneStartFeedback(scene, me: _me, fromOptimisticTap: next.currentFromOptimisticTap));
      if (scene is LudoMatchEndScene && !_celebrating) {
        setState(() => _celebrating = true);
        _celebrationTimer?.cancel();
        _celebrationTimer = Timer(const Duration(milliseconds: 2800), _endCelebration);
      }
    }
    _maybePingMyTurn();
  }

  void _maybePingMyTurn() {
    final timeline = ref.read(ludoTimelineProvider);
    final match = ref.read(ludoMatchControllerProvider);
    final game = match.snapshot?.game;
    if (game == null) return;
    if (!shouldPingMyTurn(authoritative: game, timelineIdle: timeline.idle, me: _me)) return;
    final key = '${match.matchId}:${game.version}';
    if (_lastTurnPing == key) return;
    _lastTurnPing = key;
    _play(const LudoFeedback(sound: GameSound.yourTurn, haptic: LudoHaptic.light));
  }

  void _endCelebration() {
    if (mounted && _celebrating) setState(() => _celebrating = false);
  }

  void _tick() {
    if (ref.read(playerPreferencesProvider).hapticsEnabled) HapticFeedback.selectionClick();
  }

  void _moveToken(String tokenId) {
    _tick();
    setState(() => _pendingTokenId = tokenId);
    ref.read(ludoMatchControllerProvider.notifier).move(tokenId);
  }

  Future<void> _rollMine({required bool startRoll}) async {
    _tick();
    // The die clicks and spins at the tap; the server's face lands when its scene plays.
    ref.read(gameSoundServiceProvider).play(GameSound.diceRoll);
    final controller = ref.read(ludoMatchControllerProvider.notifier);
    if (startRoll) {
      await controller.rollForStart();
    } else {
      await controller.roll();
    }
  }

  void _completeScene(int sequence) => ref.read(ludoTimelineProvider.notifier).completeScene(sequence);

  @override
  Widget build(BuildContext context) => MatchBackGuard(onBack: () => _onSystemBack(context), child: _screen(context));

  /// Phone back: ask before leaving a live match; a finished one opens its result.
  void _onSystemBack(BuildContext context) {
    final game = ref.read(ludoMatchControllerProvider).snapshot?.game;
    if (game == null) {
      context.go(GameRoutes.lobby(GameCodes.ludo));
      return;
    }
    _confirmExit(context, game);
  }

  Widget _screen(BuildContext context) {
    ref.listen(ludoTimelineProvider, _onTimeline);
    ref.listen(ludoMatchControllerProvider.select((s) => s.snapshot?.game.version), (_, __) => _maybePingMyTurn());
    ref.listen(matchReactionsProvider, (previous, next) {
      final me = _me;
      final fresh = next.entries.any((e) => e.key != me && previous?[e.key]?.seq != e.value.seq);
      if (fresh) ref.read(gameSoundServiceProvider).play(GameSound.tick, volume: 0.5);
    });
    ref.listen(ludoMatchControllerProvider.select((s) => s.autoPlayNotice), (previous, next) {
      if (next == null || next.seq == previous?.seq) return;
      final me = _me;
      final left = next.maxStrikes - next.strikes;
      final name = ref
              .read(ludoMatchControllerProvider)
              .participants
              .where((p) => p.userId == next.playerId)
              .firstOrNull
              ?.displayLabel() ??
          context.l10n.aPlayer;
      final text = next.playerId == me
          ? (left > 0
              ? context.l10n.autoPlayedMeLeft(next.strikes, next.maxStrikes, left)
              : context.l10n.autoPlayedMe(next.strikes, next.maxStrikes))
          : context.l10n.autoPlayedOtherCount(name, next.strikes, next.maxStrikes);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 3)));
    });
    final match = ref.watch(ludoMatchControllerProvider);
    final me = ref.watch(authControllerProvider.select((auth) => auth.user?.id));
    final socket = ref.watch(gameSocketStatusProvider);
    final timeline = ref.watch(ludoTimelineProvider);
    final chat = ref.watch(matchChatControllerProvider);
    final reactions = ref.watch(matchReactionsProvider);
    final prefs = ref.watch(playerPreferencesProvider);
    final soundOn = prefs.soundEnabled;
    final snapshot = match.snapshot;

    // Clear local pending token when command settles.
    if (match.pendingCommandId == null && _pendingTokenId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref.read(ludoMatchControllerProvider).pendingCommandId == null) {
          setState(() => _pendingTokenId = null);
        }
      });
    }

    if (match.loading || snapshot == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.gameLudo)),
        body: Center(
          child: match.error == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(match.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => ref.read(ludoMatchControllerProvider.notifier).join(widget.matchId),
                      child: Text(context.l10n.commonTryAgain),
                    ),
                  ]),
                ),
        ),
      );
    }

    final view = MatchPresenter(
      match: match,
      timeline: timeline,
      me: me,
      connected: socket == GameSocketStatus.connected,
      pendingTokenId: _pendingTokenId,
    );
    final game = view.game;
    final seats = view.seats(
      reactions: reactions,
      onRoll: (startRoll) => _rollMine(startRoll: startRoll),
      onDiceSettled: _completeScene,
    );
    LudoSeatView? seatAt(LudoCorner corner) => seats.where((seat) => seat.corner == corner).firstOrNull;
    final hint = _nudge ?? view.hint;

    final tokenOwners = {
      for (final player in view.game.players)
        for (final token in player.tokens) token.id: token.ownerId,
    };
    final walking = view.walking;
    final capturing = view.capturing;
    final sequence = timeline.sequence;

    // The match is always presented on the dark game table, regardless of the
    // app theme, like a dedicated game screen.
    return Theme(
      data: AppTheme.dark(),
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1530),
        body: Stack(
          children: [
            // The table: Ethiopian heritage scene in the free space (Settings).
            Positioned.fill(
              child: HeritageBackdrop(
                scene: ref.watch(playerPreferencesProvider.select((p) => p.tableScene)),
                base: const Color(0xFF0B1120),
                game: TableGame.ludo,
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  MatchConnectionBanner(status: socket, recovering: match.recovering),
                  MatchTopBar(
                    voice: ref.watch(matchVoiceProvider.select((v) => v.available)),
                    unread: chat.unread,
                    soundOn: soundOn,
                    recovering: match.recovering,
                    onExit: () => _confirmExit(context, game),
                    onChat: () => openMatchChat(context, ref),
                    onReact: () => showMatchReactionPicker(context, ref),
                    onToggleSound: () => ref.read(playerPreferencesProvider.notifier).setSound(!soundOn),
                    onMenu: () => _openMenu(context, match),
                  ),
                  // The match's type (መመለስ ያለበት / የሌለበት / የረሳ ይሸነፋል), on a line of its
                  // own so it always shows; tap for what each means.
                  if (GameVariants.find(game.rulesVersion) case final variant?)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => showGameTypes(context, GameCodes.ludo),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                        child: FittedBox(fit: BoxFit.scaleDown, child: VariantTag(variant: variant, emphasized: true, large: true)),
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      // The board takes the phone's whole width; the seats keep a margin.
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: LudoSeatRow(left: seatAt(LudoCorner.topLeft), right: seatAt(LudoCorner.topRight)),
                          ),
                          // The button brings its own margin (touch area).
                          MatchInfoButton(
                            label: MatchGoalLabel(tokensToWin: game.tokensToWin),
                            onTap: () => _openInfo(match, view),
                          ),
                          // Next to the board: a tap that misses a ball opens nothing.
                          TurnBanner(banner: view.banner),
                          Expanded(
                            child: Center(
                              child: LudoBoard(
                                tokens: view.tokens(onMove: _moveToken),
                                board: view.board,
                                orientation: view.orientation,
                                walk: walking == null
                                    ? null
                                    : LudoWalkPresentation(
                                        move: walking.move,
                                        path: walking.path,
                                        sequence: sequence,
                                        duration: timeline.scale(walking.nominal),
                                        onStep: (_) => _play(stepFeedback(walking, me: me)),
                                        onCompleted: () {
                                          _play(landingFeedback(walking, me: me, board: view.board, tokenOwners: tokenOwners));
                                          _completeScene(sequence);
                                        },
                                      ),
                                capture: capturing == null
                                    ? null
                                    : LudoCapturePresentation(
                                        tokenIds: capturing.capturedTokenIds,
                                        sequence: sequence,
                                        duration: timeline.scale(capturing.nominal),
                                        onCompleted: () => _completeScene(sequence),
                                      ),
                                headroom: true,
                                onBoardTap: () => _explainTap(view.tapExplanation),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: LudoSeatRow(
                              left: seatAt(LudoCorner.bottomLeft),
                              right: seatAt(LudoCorner.bottomRight),
                              // No ticking while the board is still catching up with the server.
                              onWarningSecond: timeline.blocking || timeline.isCatchingUp
                                  ? null
                                  : () => ref.read(gameSoundServiceProvider).play(GameSound.tick, volume: 0.6),
                              warnUserId: me,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      if (match.error != null) MatchInlineMessage(message: match.error!),
                      SizedBox(
                        height: 20,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Text(
                            hint,
                            key: ValueKey(hint),
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      if (game.phase == LudoMatchPhase.finished && !timeline.busy) ...[
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: () => context.pushReplacement(GameRoutes.result(GameCodes.ludo, widget.matchId)),
                          icon: const Icon(Icons.emoji_events_outlined),
                          label: Text(context.l10n.viewResult),
                        ),
                      ],
                    ]),
                  ),
                ],
              ),
            ),
            if (_celebrating)
              Positioned.fill(
                child: WinCelebration(
                  title: view.banner.text,
                  subtitle: game.tokensToWin < 4 ? context.l10n.goalFirstTo(game.tokensToWin) : context.l10n.allTokensHome,
                  onDismiss: _endCelebration,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmExit(BuildContext context, LudoGameState game) async {
    if (game.phase == LudoMatchPhase.finished) {
      context.pushReplacement(GameRoutes.result(GameCodes.ludo, widget.matchId));
      return;
    }
    final leave = await confirmLeaveMatch(context, widget.matchId);
    if (leave != true || !context.mounted) return;
    final ok = await ref.read(ludoMatchControllerProvider.notifier).resign();
    if (ok && context.mounted) context.go(GameRoutes.lobby(GameCodes.ludo));
  }

  Future<void> _confirmResign(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.resignMatchQ),
        content: Text(context.l10n.resignMatchText),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.keepPlaying)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.l10n.resign)),
        ],
      ),
    );
    if (confirmed == true) await ref.read(ludoMatchControllerProvider.notifier).resign();
  }

  void _openInfo(LudoMatchViewState match, MatchPresenter view) => showMatchInfo(
        context,
        matchId: widget.matchId,
        variant: GameVariants.find(view.game.rulesVersion),
        tokensToWin: view.game.tokensToWin,
        // Where nobody is sent home, only the open way matters.
        moreRules: view.game.rulesVersion == 'LUDO_NO_CAPTURE_V1' ? context.l10n.ludoTogetherNoHome : context.l10n.ludoTogetherShort,
        maxStrikes: match.maxStrikes,
        players: [
          for (final player in view.game.players)
            (
              name: player.userId == view.me
                  ? context.l10n.commonYou
                  : match.participants.where((p) => p.userId == player.userId).firstOrNull?.fullName ?? context.l10n.opponent,
              color: player.color.color,
              colorName: player.color.label,
            ),
        ],
      );

  Future<void> _openMenu(BuildContext context, LudoMatchViewState match) async {
    final game = match.snapshot?.game;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (match.sessionCode != null && match.sessionCode!.isNotEmpty)
              ListTile(leading: const Icon(Icons.tag_rounded), title: Text(context.l10n.gameSession(match.sessionCode!)), subtitle: Text(context.l10n.sessionCode)),
            ListTile(
              leading: match.recovering
                  ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync_rounded),
              title: Text(context.l10n.syncGame),
              onTap: match.recovering
                  ? null
                  : () {
                      Navigator.pop(context);
                      ref.read(ludoMatchControllerProvider.notifier).recover(reason: 'manual_refresh');
                    },
            ),
            if (game?.phase != LudoMatchPhase.finished)
              ListTile(
                leading: Icon(Icons.flag_outlined, color: Theme.of(context).colorScheme.error),
                title: Text(context.l10n.resign, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                onTap: () {
                  Navigator.pop(context);
                  _confirmResign(context);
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
            ListTile(leading: const Icon(Icons.close_rounded), title: Text(context.l10n.commonClose), onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }
}
