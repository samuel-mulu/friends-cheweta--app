import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_motion.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/core/widgets/app_error_view.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/chat/presentation/widgets/chat_thread.dart';
import 'package:friends_game_app/features/dama/presentation/screens/dama_match_screen.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_claim.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_accent.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_color_picker.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/variant_picker.dart';
import 'package:friends_game_app/features/game_hub/domain/game_mode.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/game_hub/domain/lobby_stakes.dart';
import 'package:friends_game_app/features/game_hub/presentation/controllers/game_hub_controller.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_grid.dart';
import 'package:friends_game_app/features/karta/application/karta_table_controller.dart';
import 'package:friends_game_app/features/karta/domain/karta_table.dart';
import 'package:friends_game_app/features/karta/presentation/screens/karta_match_screen.dart';
import 'package:friends_game_app/features/live_lobby/domain/lobby_player.dart';
import 'package:friends_game_app/features/live_lobby/presentation/controllers/live_lobby_controller.dart';
import 'package:friends_game_app/features/match/application/practice_launcher.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/features/wallet/presentation/add_funds_to_play.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// A lobby offers a type picker and type badges once two or more of its game's
/// types have stakes (Dama እግረኛ / ታንከኛ; Ludo መመለስ ያለበት / የሌለበት / የረሳ ይሸነፋል),
/// and in Dama when players choose the capture rule.
bool _typed(LiveLobbyState state) => state.offeredVariants.length > 1 || state.freeCapture;

/// The type of a stake, in a lobby that offers types (null otherwise).
GameVariant? _typeOf(LiveLobbyState state, GameMode? stake) => _typed(state) ? GameVariants.find(stake?.rulesVersion) : null;

/// Sit at [amountMinor] in the panel (1v1 or my table size), of type [rules]
/// (null: the type I play): the catalog stake of that amount, else a custom one.
Future<void> _playAmount(LiveLobbyController controller, LiveLobbyState state, int amountMinor, {String? rules}) {
  final type = rules ?? (_typed(state) ? state.myRules : null);
  final players = state.panelPlayers;
  final catalog = state.stakes
      .where((s) => !s.custom && s.stakeAmountMinor == amountMinor && s.playerCount == players && (type == null || s.rulesVersion == type))
      .firstOrNull;
  if (catalog != null) return controller.changeStake(catalog.id);
  return controller.playCustomStake(amountMinor, rulesVersion: type, playerCount: players);
}

/// One game's live lobby: practice, every stake's players (filterable), chat,
/// and the player's own stake + Ready in the thumb zone.
class GameLobbyScreen extends ConsumerStatefulWidget {
  const GameLobbyScreen({super.key, required this.gameCode, this.initialStakeId});
  final String gameCode;

  /// Sit at this stake on open (e.g. from an older "room" link).
  final String? initialStakeId;

  @override
  ConsumerState<GameLobbyScreen> createState() => _GameLobbyScreenState();
}

class _GameLobbyScreenState extends ConsumerState<GameLobbyScreen> {
  late final LiveLobbyController _lobby;
  bool _opened = false;
  String? _inviteShown;

  /// Where 3–4 player rooms are offered: the "3–4 players" tab is open
  /// (else "1 v 1": ready players and me).

  @override
  void initState() {
    super.initState();
    _lobby = ref.read(liveLobbyControllerProvider.notifier);
    Future.microtask(_openWhenStakesKnown);
  }

  /// The lobby needs the game's stakes (cached catalog shows them at once).
  void _openWhenStakesKnown() {
    if (!mounted || _opened) return;
    final stakes = ref.read(gameHubControllerProvider).modesFor(widget.gameCode);
    if (stakes.isEmpty) return;
    _opened = true;
    if (widget.gameCode == GameCodes.ludo) {
      final preferences = ref.read(playerPreferencesProvider.notifier);
      unawaited(preferences.setTokensToWin(2));
      unawaited(preferences.setLudoColor(null)); // random
    }
    unawaited(_openLobby(stakes));
  }

  /// Open on 50 ETB (the grid's first amount) in one join: its catalog stake,
  /// else a custom stake when my balance covers it, else the usual start (the
  /// panel then asks for a deposit). Ludo always starts on classic; what I
  /// change holds while I'm in the lobby.
  Future<bool> _openLobby(List<GameMode> stakes) {
    final wanted = widget.initialStakeId;
    if (wanted != null) return _lobby.open(widget.gameCode, stakes: stakes, stakeId: wanted);
    final usual = _lastVariantStake(stakes);
    final catalog = stakes.where((s) => !s.custom && s.playerCount == 2);
    final classic = GameVariants.ludoClassic.rulesVersion;
    // Dama with free capture last time: again, though it may have no stake yet.
    final last = ref.read(playerPreferencesProvider).variantFor(widget.gameCode);
    final rules = widget.gameCode == GameCodes.ludo && catalog.any((s) => s.rulesVersion == classic)
        ? classic
        : last != null && last.freeCapture
            ? last.rulesVersion
            : stakes.where((s) => s.id == usual).firstOrNull?.rulesVersion;
    final first = catalog.where((s) => s.stakeAmountMinor == firstLobbyStakeMinor && (rules == null || s.rulesVersion == rules)).firstOrNull;
    if (first != null) return _lobby.open(widget.gameCode, stakes: stakes, stakeId: first.id);
    final balance = ref.read(walletControllerProvider).wallet?.availableBalance;
    final covered = balance != null && balance >= BigInt.from(firstLobbyStakeMinor);
    return _lobby.open(
      widget.gameCode,
      stakes: stakes,
      stakeId: usual,
      customStakeMinor: covered ? firstLobbyStakeMinor : null,
      rulesVersion: covered ? rules : null,
      orStake: true,
    );
  }

  /// A game with types opens on the type played last (its classic type the
  /// first time): that type's smallest stake. Null: the server's default.
  String? _lastVariantStake(List<GameMode> stakes) {
    final catalog = stakes.where((stake) => !stake.custom).toList();
    final offered = GameVariants.of(widget.gameCode).where((v) => catalog.any((s) => s.rulesVersion == v.rulesVersion));
    if (offered.length < 2) return null;
    final variant = ref.read(playerPreferencesProvider).variantFor(widget.gameCode);
    final ofType = catalog.where((stake) => stake.rulesVersion == variant?.type.rulesVersion).toList()
      ..sort((a, b) => a.stakeAmountMinor.compareTo(b.stakeAmountMinor));
    return ofType.isEmpty ? null : ofType.first.id;
  }

  /// Tap the title: choose another game. Anything I'm in here (ready, a room,
  /// a request) is named and confirmed first, then left cleanly.
  Future<void> _switchGame() async {
    final state = ref.read(liveLobbyControllerProvider);
    if (state.busy) return;
    final code = await showAppSheet<String>(context, builder: (_) => _GameSwitchSheet(current: widget.gameCode));
    if (code == null || code == widget.gameCode || !mounted) return;

    final here = gameCatalog.firstWhere((e) => e.code == widget.gameCode).name;
    final there = gameCatalog.firstWhere((e) => e.code == code).name;
    final lobby = ref.read(liveLobbyControllerProvider);
    final room = lobby.myRoom;
    final stake = lobby.myStake;
    final involved = switch (lobby) {
      _ when lobby.activeChallenge != null || lobby.isChallenged => context.l10n.lobbyRequestCancelled,
      _ when room != null => context.l10n.lobbyLeaveRoomOf(room.stake.playerCount),
      _ when lobby.isReady && stake != null => context.l10n.lobbyReadyAtStops(MoneyFormatter.compactEtb(stake.stakeAmountMinor)),
      _ when lobby.isReady => context.l10n.lobbyReadyStops,
      _ => null,
    };
    if (involved != null) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(context.l10n.lobbyLeaveGame(here)),
          content: Text(context.l10n.lobbyThenOpens(involved, there)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(context.l10n.commonStay)),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(context.l10n.lobbyLeaveAndPlay(there))),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    HapticFeedback.selectionClick();
    await _lobby.leaveToSwitch();
    if (mounted) context.go(GameRoutes.lobby(code));
  }

  bool _refreshing = false;
  DateTime? _refreshedAt;

  /// The header's refresh: gentle first, a new connection only when needed.
  /// Disconnected: connect (the lobby reopens itself once connected).
  /// Connected: reload the stakes and the lobby; if the server still does not
  /// answer, make one fresh connection. One at a time, and not again for 3 s.
  Future<void> _refreshNow() async {
    if (_refreshing) return;
    final last = _refreshedAt;
    if (last != null && DateTime.now().difference(last) < const Duration(seconds: 3)) return;
    HapticFeedback.selectionClick();
    setState(() => _refreshing = true);
    final socket = ref.read(gameSocketServiceProvider);
    var reached = true;
    try {
      if (!socket.isConnected) {
        await socket.connect();
        await ref.read(gameHubControllerProvider.notifier).load();
      } else {
        final answered = await _reloadLobby();
        // Connected on paper, but the server is silent: one fresh connection
        // (the lobby reopens itself once it is up).
        if (mounted && !answered) {
          _lobby.clearError();
          await socket.reconnectWithLatestToken();
        }
      }
    } catch (_) {
      reached = false;
    } finally {
      _refreshedAt = DateTime.now();
      if (mounted) setState(() => _refreshing = false);
    }
    if (!reached && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.lobbyServerUnreachable)));
    }
  }

  /// Reload the stakes and the lobby. False when the server did not answer.
  Future<bool> _reloadLobby() async {
    final wasOpened = _opened;
    await ref.read(gameHubControllerProvider.notifier).load();
    if (!mounted || !wasOpened) return true;

    final stakes = ref.read(gameHubControllerProvider).modesFor(widget.gameCode);
    final current = ref.read(liveLobbyControllerProvider);
    if (stakes.isEmpty) return true;
    final mine = current.myStakeId;
    return mine == null ? _openLobby(stakes) : _lobby.open(widget.gameCode, stakes: stakes, stakeId: mine);
  }

  @override
  void dispose() {
    // Lobby membership lives exactly as long as this screen (also on the way
    // into a match; the server already removed us then, so this is a no-op).
    Future.microtask(() => _lobby.leave(gameCode: widget.gameCode));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hub = ref.watch(gameHubControllerProvider);
    final state = ref.watch(liveLobbyControllerProvider);
    final socket = ref.watch(gameSocketStatusProvider);
    final entry = gameCatalog.firstWhere((e) => e.code == widget.gameCode, orElse: () => gameCatalog.first);

    ref.listen(gameHubControllerProvider, (_, __) => _openWhenStakesKnown());
    // Remember the Dama type played last (switching, or playing someone of the other type).
    ref.listen(liveLobbyControllerProvider.select((s) => s.myRules), (previous, next) {
      if (next == previous) return;
      final lobby = ref.read(liveLobbyControllerProvider);
      final type = _typeOf(lobby, lobby.myStake);
      if (type != null) unawaited(ref.read(playerPreferencesProvider.notifier).setVariant(type));
    });
    ref.listen(liveLobbyControllerProvider, (previous, next) {
      final matchId = next.acceptedMatchId;
      if (matchId != null && matchId.isNotEmpty && previous?.acceptedMatchId != matchId) {
        context.go(GameRoutes.match(next.acceptedGameCode ?? widget.gameCode, matchId));
      }
      // Seated at a Karta table (joined, or "I'm ready" found a seat).
      if (next.activeTableId != null && previous?.activeTableId != next.activeTableId) {
        _lobby.clearActiveTable();
        context.go(GameRoutes.kartaTable);
      }
      final error = next.error;
      if (error != null && error != previous?.error && next.myStakeId != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error)));
        _lobby.clearError();
      }
      final invite = next.activeChallenge;
      if (invite != null && invite.isInvite && invite.id != _inviteShown) {
        _inviteShown = invite.id;
        unawaited(_showInvite(context));
      }
    });

    final hasStakes = hub.modesFor(widget.gameCode).isNotEmpty;
    final loading = (hub.loading && (!hasStakes || state.myStakeId == null)) || (state.loading && state.players.isEmpty);
    final lobbyError = loading
        ? null
        : !hasStakes
            ? hub.error ?? context.l10n.lobbyNoStakes(entry.name)
            : state.gameCode == widget.gameCode && state.myStakeId == null
                ? state.error
                : null;
    final showTabs = hasStakes && lobbyError == null;
    final accent = GameAccent.of(widget.gameCode);
    const onBand = Colors.white;

    // Back goes one step: to the screen below, or Home when the lobby was
    // opened on its own (after a match); never out of the app from here.
    final hasScreenBelow = context.canPop();
    return PopScope(
      canPop: !state.isChallenged && !state.isReady && hasScreenBelow,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (state.isChallenged) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.lobbyAnswerFirst)));
          return;
        }
        if (state.isReady) {
          if (await _confirmLeaveReady(context) != true || !context.mounted) return;
          await _lobby.leave();
          if (!context.mounted) return;
        }
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/home');
        }
      },
      child: Scaffold(
        // The header: the game's own deep colour, white on it.
        appBar: AppBar(
          backgroundColor: accent.deep,
          foregroundColor: onBand,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          iconTheme: const IconThemeData(color: onBand),
          actionsIconTheme: const IconThemeData(color: onBand),
          automaticallyImplyLeading: false,
          // Back: confirms first while I wait (see PopScope).
          leading: IconButton(
            tooltip: context.l10n.commonBack,
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          titleSpacing: 0,
          title: Semantics(
            button: true,
            label: context.l10n.lobbySwitchGameLabel(entry.name),
            excludeSemantics: true,
            child: InkWell(
              onTap: _switchGame,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                    child: Text(entry.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.display(size: 26, color: onBand)),
                  ),
                  const SizedBox(width: 8),
                  GameDots(accent: accent, dot: 5),
                  Icon(Icons.expand_more_rounded, size: 20, color: onBand.withValues(alpha: 0.75)),
                ]),
              ),
            ),
          ),
          actions: [
            if (practiceGameCodes.contains(widget.gameCode))
              IconButton(
                tooltip: context.l10n.lobbyPracticeTooltip,
                onPressed: () => showPracticeSheet(context, ref, gameCode: widget.gameCode),
                style: _headerIcon.merge(IconButton.styleFrom(backgroundColor: onBand.withValues(alpha: 0.14))),
                icon: const Icon(Icons.smart_toy_outlined, size: 20, color: onBand),
              ),
            if (showTabs) _ChatButton(unread: state.chatUnread, onPressed: () => _openChat(context)),
            _RefreshButton(busy: _refreshing, offline: socket != GameSocketStatus.connected, onPressed: _refreshNow),
            PopupMenuButton<String>(
              style: _headerIcon,
              tooltip: context.l10n.commonMore,
              icon: const Icon(Icons.more_vert_rounded, color: onBand),
              onSelected: (value) => switch (value) {
                'code' => _joinWithCode(context, ref, widget.gameCode),
                'invite' => _invite(context),
                _ => _rules(context),
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'code', child: _MenuRow(Icons.key_rounded, context.l10n.lobbyJoinWithCode)),
                PopupMenuItem(value: 'invite', child: _MenuRow(Icons.person_add_alt_1_rounded, context.l10n.lobbyInviteFriend)),
                if (widget.gameCode != GameCodes.ludo) PopupMenuItem(value: 'rules', child: _MenuRow(Icons.menu_book_rounded, context.l10n.lobbyHowToPlay)),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: Column(children: [
          if (socket != GameSocketStatus.connected) const _ConnectionStrip(),
          Expanded(
            child: _PlayersPane(
              gameCode: widget.gameCode,
              state: state,
              loading: loading,
              loadError: lobbyError,
              onPlay: (player) => _play(context, player),
              onJoinTable: (table) => _joinTable(context, table),
              onJoinRoom: (room) => _joinRoom(context, room),
              onCreateRoom: () => _createRoom(context),
              onEdit: _lobby.unready,
              onRefresh: _reloadLobby,
            ),
          ),
        ]),
        // The thumb zone: what I picked, and the one big "I'm ready".
        bottomNavigationBar: showTabs ? _Composer(state: state, onStop: _lobby.unready) : null,
      ),
    );
  }

  /// Dama explains both types once both are offered (else every stake is ታንከኛ);
  /// Ludo lists its types.
  Future<void> _rules(BuildContext context) => switch (widget.gameCode) {
        GameCodes.karta => showKartaRules(context),
        GameCodes.ludo => showGameTypes(context, GameCodes.ludo),
        _ => showDamaRules(context, variant: _typed(ref.read(liveLobbyControllerProvider)) ? null : GameVariants.damaClassic),
      };

  /// An invite plays my stake and (Ludo) the goal chosen in the ready panel.
  Future<void> _invite(BuildContext context) async {
    final state = ref.read(liveLobbyControllerProvider);
    if (state.activeChallenge != null) return;
    if (widget.gameCode != GameCodes.ludo) return _lobby.createInvite();
    await _lobby.createInvite(tokensToWin: ref.read(playerPreferencesProvider).tokensToWin);
  }

  /// Ask a ready player to play, on their terms: their stake (so their type)
  /// and, in Ludo, their goal. Confirm first when that differs from mine.
  Future<void> _play(BuildContext context, LobbyPlayer player) async {
    final state = ref.read(liveLobbyControllerProvider);
    final theirs = state.stakeById(player.gameModeId);
    final balance = ref.read(walletControllerProvider).wallet?.availableBalance;
    if (theirs != null && balance != null && balance < BigInt.from(theirs.stakeAmountMinor)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(context.l10n.lobbyNeedToPlay(MoneyFormatter.compactEtb(theirs.stakeAmountMinor), player.displayName)),
          action: SnackBarAction(label: context.l10n.addFunds, onPressed: () => context.push(depositFor(theirs.stakeAmountMinor))),
        ));
      return;
    }
    final myGoal = ref.read(playerPreferencesProvider).tokensToWin;
    final theirGoal = widget.gameCode == GameCodes.ludo ? player.tokensToWin : null;
    final goalDiffers = theirGoal != null && theirGoal != myGoal;
    if (theirs != null && (theirs.id != state.myStakeId || goalDiffers)) {
      final ok = await _confirmStakeChange(
        context,
        player,
        theirs,
        theirType: _typeOf(state, theirs),
        myType: _typeOf(state, state.myStake),
        theirGoal: goalDiffers ? theirGoal : null,
      );
      if (ok != true || !context.mounted) return;
    }
    HapticFeedback.selectionClick();
    await _lobby.challenge(player, tokensToWin: theirGoal);
  }

  /// Sit at a Karta table (back of its queue); the screen then opens it.
  Future<void> _joinTable(BuildContext context, KartaTable table) async {
    final balance = ref.read(walletControllerProvider).wallet?.availableBalance;
    if (balance != null && balance < BigInt.from(table.stakeMinor)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(context.l10n.lobbyNeedForRound(MoneyFormatter.compactEtb(table.stakeMinor))),
          action: SnackBarAction(label: context.l10n.addFunds, onPressed: () => context.push(depositFor(table.stakeMinor))),
        ));
      return;
    }
    HapticFeedback.selectionClick();
    await _lobby.joinTable(table.id);
  }

  /// Join a 3–4 player room on its terms (stake and goal); it starts when full.
  Future<void> _joinRoom(BuildContext context, LobbyRoom room) async {
    final balance = ref.read(walletControllerProvider).wallet?.availableBalance;
    if (balance != null && balance < BigInt.from(room.stake.stakeAmountMinor)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(context.l10n.lobbyNeedToJoinRoom(MoneyFormatter.compactEtb(room.stake.stakeAmountMinor))),
          action: SnackBarAction(label: context.l10n.addFunds, onPressed: () => context.push(depositFor(room.stake.stakeAmountMinor))),
        ));
      return;
    }
    // Say exactly what joining means: its terms, and that nothing is paid yet.
    final state = ref.read(liveLobbyControllerProvider);
    if (await _confirmJoinRoom(context, room, _typeOf(state, room.stake)) != true || !context.mounted) return;
    HapticFeedback.selectionClick();
    await _lobby.joinRoom(room);
  }

  /// "Create a room": players, goal and stake in one sheet (like practice).
  /// An open room at the same terms is joined instead, so rooms never split.
  Future<void> _createRoom(BuildContext context) async {
    if (widget.gameCode == GameCodes.karta) return _createKartaRoom(context);
    final picked = await showAppSheet<({int players, int amountMinor, int goal})>(context, builder: (_) => const _CreateRoomSheet());
    if (picked == null || !context.mounted) return;
    HapticFeedback.mediumImpact();
    await _lobby.createRoom(players: picked.players, amountMinor: picked.amountMinor, tokensToWin: picked.goal);
  }

  /// Karta: make a room (seats and stake); I host it and start it when others join.
  Future<void> _createKartaRoom(BuildContext context) async {
    final picked = await showAppSheet<({int seats, int amountMinor})>(context, builder: (_) => const _CreateKartaRoomSheet());
    if (picked == null || !context.mounted) return;
    HapticFeedback.mediumImpact();
    final tables = ref.read(kartaTableControllerProvider.notifier);
    if (await tables.create(stakeMinor: picked.amountMinor, maxSeats: picked.seats)) {
      _lobby.clearActiveTable();
      if (context.mounted) context.go(GameRoutes.kartaTable);
      return;
    }
    final error = ref.read(kartaTableControllerProvider).error;
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    }
  }

  /// The lobby chat, over the list; nothing in it is unread while it is open.
  Future<void> _openChat(BuildContext context) async {
    _lobby.setChatOpen(true);
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * 0.7, child: const _LobbyChat()),
      ),
    );
    _lobby.setChatOpen(false);
  }

  Future<void> _showInvite(BuildContext context) async {
    await showAppSheet<void>(context, dismissible: false, builder: (_) => const _InviteSheet());
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(children: [Icon(icon, size: 20), const SizedBox(width: 12), Text(label)]);
}

class _ConnectionStrip extends StatelessWidget {
  const _ConnectionStrip();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: palette.surfaceAlt,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const SizedBox.square(dimension: 12, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold)),
        const SizedBox(width: 10),
        Text(context.l10n.reconnecting, style: AppType.ui(size: 13.5, weight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
      ]),
    );
  }
}

//// Lobby chat in the header: an icon with the unread count.
/// Choose a game: its art, name and colours; the one I'm in is marked.
class _GameSwitchSheet extends StatelessWidget {
  const _GameSwitchSheet({required this.current});
  final String current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHeader(title: context.l10n.lobbySwitchGame),
      for (final game in liveGames) ...[
        Builder(builder: (context) {
          final here = game.code == current;
          return Material(
            color: here ? palette.selected : theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: here ? palette.gold : palette.border, width: here ? 2 : 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.pop(context, game.code),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox.square(dimension: 56, child: GameArt(code: game.code, padding: 6)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Flexible(
                            child: Text(game.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.display(size: 20, color: theme.colorScheme.onSurface))),
                        const SizedBox(width: 8),
                        GameDots(accent: GameAccent.of(game.code), dot: 5),
                      ]),
                      Text(game.tagline, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                    ]),
                  ),
                  if (here)
                    Text(context.l10n.lobbyHere, style: AppType.ui(size: 13, weight: FontWeight.w700, color: palette.money))
                  else
                    Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
                ]),
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
      ],
    ]);
  }
}

/// Refresh the lobby (and the connection when it is down). A red dot while
/// offline; spins while working.
class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.busy, required this.offline, required this.onPressed});
  final bool busy;
  final bool offline;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      style: _headerIcon,
      tooltip: offline ? context.l10n.lobbyReconnect : context.l10n.lobbyRefresh,
      onPressed: busy ? null : onPressed,
      icon: busy
          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : Badge(
              isLabelVisible: offline,
              smallSize: 8,
              backgroundColor: AppColors.danger,
              child: const Icon(Icons.refresh_rounded),
            ),
    );
  }
}

/// Header icons a little tighter than the 48 px default, so the title, the
/// game dots, chat, refresh and More all fit a 360 px phone.
final _headerIcon = IconButton.styleFrom(minimumSize: const Size(40, 40), padding: EdgeInsets.zero);

class _ChatButton extends StatelessWidget {
  const _ChatButton({required this.unread, required this.onPressed});
  final int unread;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      style: _headerIcon,
      tooltip: unread > 0 ? context.l10n.lobbyChatUnread(unread) : context.l10n.lobbyChat,
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: AppColors.danger,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.forum_outlined),
      ),
    );
  }
}

/// The lobby chat sheet: everyone in this game's lobby.
class _LobbyChat extends ConsumerWidget {
  const _LobbyChat();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(liveLobbyControllerProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 8, 4),
        child: Row(children: [
          Expanded(child: Text(context.l10n.lobbyChat, style: Theme.of(context).textTheme.titleLarge)),
          IconButton(tooltip: context.l10n.commonClose, onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
        ]),
      ),
      Expanded(
        child: ChatThread(
          lines: [
            for (final m in state.messages)
              ChatLine(
                id: m.id,
                text: m.text,
                senderName: m.sender.displayName,
                mine: m.sender.userId == state.currentUserId,
                createdAt: m.createdAt,
              ),
          ],
          sending: state.sendingMessage,
          emptyText: context.l10n.lobbyChatEmpty,
          onSend: ref.read(liveLobbyControllerProvider.notifier).sendMessage,
        ),
      ),
    ]);
  }
}

/// Everyone in one list, no sections: my own row first, then rooms (mine
/// first, then the closest to starting), Karta tables, players ready 1v1
/// (longest waiting first). Players just browsing are not shown. Badges say what each
/// row is (1v1, 3–4 players, a table), so nothing needs a heading.
class _PlayersPane extends StatelessWidget {
  const _PlayersPane({
    required this.gameCode,
    required this.state,
    required this.loading,
    required this.loadError,
    required this.onPlay,
    required this.onJoinTable,
    required this.onJoinRoom,
    required this.onCreateRoom,
    required this.onEdit,
    required this.onRefresh,
  });

  final String gameCode;
  final LiveLobbyState state;
  final bool loading;
  final String? loadError;

  final ValueChanged<LobbyPlayer> onPlay;
  final ValueChanged<KartaTable> onJoinTable;
  final ValueChanged<LobbyRoom> onJoinRoom;

  /// Open the "Create a room" sheet.
  final VoidCallback onCreateRoom;

  /// Stop waiting and change my terms (my own row's button).
  final VoidCallback onEdit;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    bool inRoom(LobbyPlayer p) => state.stakeById(p.gameModeId)?.isAutoTable ?? false;
    final players = state.visiblePlayers;
    // Ready at a 3–4 player stake: shown in their room, not one by one.
    // Only players who are ready: browsing (or busy) players are not listed.
    final ready = players.where((p) => p.isReady && !inRoom(p)).toList();
    final canPlay = !state.isChallenged && state.activeChallenge == null && !state.busy && !state.isRecovering;
    final me = state.meListed;
    final mine = me != null && !inRoom(me) ? me : null;
    final rooms = state.visibleRooms;
    final tables = state.tablesHere;
    final offersRooms = state.roomSizes.isNotEmpty;
    // Karta: player-made rooms (2–4 seats), live ones at the top.
    final kartaRooms = state.gameCode == GameCodes.karta;
    // Where 1v1 sits next to rooms or tables, its rows say "1v1" too.
    final sizeBadge = offersRooms || tables.isNotEmpty;
    final canCreate = canPlay && state.myRoom == null;

    _PlayerRow row(LobbyPlayer player, {bool mineRow = false}) => _PlayerRow(
          player: player,
          stake: mineRow ? state.myStake : state.stakeById(player.gameModeId),
          type: _typeOf(state, mineRow ? state.myStake : state.stakeById(player.gameModeId)),
          myType: mineRow ? null : _typeOf(state, state.myStake),
          showStake: true,
          sizeBadge: sizeBadge,
          connecting: state.pendingChallengeUserId == player.userId,
          canPlay: !mineRow && player.isReady && canPlay,
          mine: mineRow,
          onPlay: () => onPlay(player),
        );

    final tableRows = [
      for (final table in tables) _TableRow(table: table, enabled: !state.busy && !state.isChallenged, onJoin: () => onJoinTable(table)),
    ];
    final readyHere = ready.length;
    final rows = <Widget>[
      if (kartaRooms) ...tableRows,
      if (mine != null) row(mine, mineRow: true),
      for (final room in rooms)
        _RoomRow(
          room: room,
          type: _typeOf(state, room.stake),
          mine: room.has(state.currentUserId),
          showStake: true,
          enabled: canCreate,
          canLeave: !state.busy,
          onJoin: () => onJoinRoom(room),
          onLeave: onEdit,
        ),
      if (!kartaRooms) ...tableRows,
      for (final player in ready) row(player),
    ];
    // "Ready to play" heads the list of others; once I'm ready it gives way.
    final heading = readyHere > 0 && !state.isReady;
    // The rooms line, over everyone: how many rooms wait, and a small button.
    final roomsLine = kartaRooms || offersRooms;
    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
        if (loadError != null)
          SliverToBoxAdapter(child: AppErrorView(message: loadError!, onRetry: onRefresh))
        else if (loading)
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.separated(
              itemCount: 4,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, __) => const Row(children: [
                Skeleton(height: 44, width: 44, radius: 22),
                SizedBox(width: 12),
                Expanded(child: Skeleton(height: 18)),
              ]),
            ),
          )
        else ...[
          // Ludo: one slim line with how many wait, and New room.
          // Karta: the same line for live rooms, and Create room.
          if (roomsLine)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                child: Row(children: [
                  Expanded(
                    child: Text(
                      kartaRooms
                          ? (tables.isEmpty ? context.l10n.lobbyNoLiveRooms : context.l10n.lobbyLiveRooms(tables.length))
                          : rooms.isEmpty
                              ? context.l10n.lobbyNoGroupGames
                              : context.l10n.lobbyWaitingForPlayers(rooms.length),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Builder(builder: (context) {
                    final color = GameAccent.of(state.gameCode).pick;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: OutlinedButton.icon(
                        onPressed: (kartaRooms ? canPlay : canCreate) ? onCreateRoom : null,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          backgroundColor: GameAccent.tint(context, color),
                          foregroundColor: GameAccent.ink(context, color),
                          side: BorderSide(color: color),
                          shape: const StadiumBorder(),
                          textStyle: AppType.ui(size: 13.5, weight: FontWeight.w700),
                        ),
                        icon: const Icon(Icons.group_add_rounded, size: 18),
                        label: Text(kartaRooms ? context.l10n.lobbyCreateRoom : context.l10n.lobbyGroupButton),
                      ),
                    );
                  }),
                ]),
              ),
            ),
          // Players ready to play: a heading with how many, live.
          if (heading)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, roomsLine ? 8 : 16, 16, 10),
                child: Row(children: [
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: Text(context.l10n.lobbyReadyToPlay,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.display(size: 22, color: scheme.onSurface)),
                    ),
                  ),
                  ...[
                    const SizedBox(width: 10),
                    LiveDot(size: 7, color: palette.live),
                    const SizedBox(width: 6),
                    Text(context.l10n.lobbyReadyNowCount(readyHere), style: AppType.ui(size: 14, weight: FontWeight.w700, color: palette.live)),
                  ],
                ]),
              ),
            ),
          if (rows.isEmpty)
            SliverToBoxAdapter(
              child: _EmptyLobby(
                accent: GameAccent.of(state.gameCode),
                message: offersRooms
                    ? context.l10n.lobbyEmptyRooms
                    : kartaRooms
                        ? context.l10n.lobbyEmptyKarta
                        : context.l10n.lobbyEmptyPlain,
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.only(top: heading ? 0 : (roomsLine ? 2 : 10)),
              sliver: SliverList.list(children: rows),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ]),
    );
  }
}

/// Nobody waiting yet: a card with the game's mark and what to do.
class _EmptyLobby extends StatelessWidget {
  const _EmptyLobby({required this.accent, required this.message});
  final GameAccent accent;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppPalette.of(context).border),
          boxShadow: AppPalette.of(context).shadow,
        ),
        child: Column(children: [
          GameMarkTile(accent: accent),
          const SizedBox(height: 14),
          Text(context.l10n.lobbyEmptyTitle, textAlign: TextAlign.center, style: AppType.display(size: 21, color: theme.colorScheme.onSurface)),
          const SizedBox(height: 4),
          Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        ]),
      ),
    );
  }
}

/// Each lobby row as its own card, easy to tell apart: a soft fill with a
/// hairline border; mine outlined in gold.
BoxDecoration _rowCard(BuildContext context, {bool mine = false}) {
  final palette = AppPalette.of(context);
  return BoxDecoration(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: mine ? palette.gold : palette.border, width: mine ? 2 : 1),
    boxShadow: palette.shadow,
  );
}

/// A 3–4 player room filling up: who is in, its terms, how many more it needs,
/// and Join (or Leave, when it is mine).
class _RoomRow extends StatelessWidget {
  const _RoomRow({
    required this.room,
    required this.mine,
    required this.showStake,
    required this.enabled,
    required this.canLeave,
    required this.onJoin,
    required this.onLeave,
    this.type,
  });

  final LobbyRoom room;

  /// The room's game type, in a lobby that offers types.
  final GameVariant? type;
  final bool mine;
  final bool showStake;
  final bool enabled;
  final bool canLeave;
  final VoidCallback onJoin;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    String nameOf(LobbyPlayer p) {
      final first = p.displayName.split(' ').first;
      return !p.isSelf ? first : (p.displayName == 'You' ? context.l10n.commonYou : context.l10n.nameYou(first));
    }

    final names = room.players.map(nameOf).join(', ');
    final missing = context.l10n.roomMorePlayers(room.missing);
    final outlined = OutlinedButton.styleFrom(
      minimumSize: const Size(72, 40),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: AppType.ui(size: 15, weight: FontWeight.w700),
    );
    return Semantics(
      label: [
        mine ? context.l10n.roomYours : context.l10n.roomLabel,
        context.l10n.roomPlayersOf(room.players.length, room.seats),
        missing,
        if (type != null) type!.name,
        MoneyFormatter.compactEtb(room.stake.stakeAmountMinor),
        GoalChips.label(room.tokensToWin),
        names,
      ].join(', '),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        decoration: _rowCard(context, mine: mine),
        child: Row(children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: mine ? palette.selected : palette.surfaceAlt,
            child: Icon(Icons.groups_rounded, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(names, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                PlayersTag(count: room.seats),
                if (type != null) VariantTags(variant: type!),
                GoalCrowns(goal: room.tokensToWin),
                if (showStake || mine) Text(MoneyFormatter.compactEtb(room.stake.stakeAmountMinor), style: AppType.money(size: 16, color: palette.money)),
                _SeatDots(filled: room.players.length, seats: room.seats, colors: [for (final p in room.players) p.color]),
                Text(missing, style: theme.textTheme.bodySmall?.copyWith(color: palette.live)),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          if (mine)
            OutlinedButton(style: outlined, onPressed: canLeave ? onLeave : null, child: Text(context.l10n.commonLeave))
          else
            OutlinedButton(
              style: outlined.copyWith(
                foregroundColor: WidgetStatePropertyAll(theme.colorScheme.primary),
                side: WidgetStatePropertyAll(BorderSide(color: enabled ? palette.gold : palette.border, width: 1.5)),
              ),
              onPressed: enabled ? onJoin : null,
              child: Text(context.l10n.commonJoin),
            ),
        ]),
      ),
    );
  }
}

/// A ready player: their colour around the avatar, what they play, and one
/// "Play · amount" button. My own row shows my stake instead (Stop looking
/// is in the panel below).
class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.player,
    required this.stake,
    required this.showStake,
    required this.connecting,
    required this.canPlay,
    required this.onPlay,
    this.type,
    this.myType,
    this.mine = false,
    this.sizeBadge = false,
  });

  final LobbyPlayer player;
  final GameMode? stake;

  /// My own row: "(you)" and my stake instead of Play and Message.
  final bool mine;

  /// Show the table size even for 1v1 (the list mixes sizes).
  final bool sizeBadge;

  /// Type of the player's stake (lobbies offering types only), and mine.
  final GameVariant? type;
  final GameVariant? myType;
  final bool showStake;
  final bool connecting;
  final bool canPlay;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final status = switch (player.state) {
      LobbyPlayerState.ready => _waited(player.readyAt),
      LobbyPlayerState.challenged => context.l10n.playerInRequest,
      LobbyPlayerState.online => context.l10n.playerBrowsing,
    };
    final amount = stake == null ? null : MoneyFormatter.compactEtb(stake!.stakeAmountMinor);
    final Widget messageButton = mine
        ? const SizedBox.shrink()
        : IconButton(
            tooltip: context.l10n.playerMessage(player.displayName),
            onPressed: () => context.push('/chats/${player.userId}', extra: player.displayName),
            icon: Icon(Icons.chat_bubble_outline_rounded, size: 20, color: theme.colorScheme.onSurfaceVariant),
          );
    // 3–4 player stakes and Karta tables fill by themselves: no 1v1 requests.
    final playable = !mine && player.isReady && !(stake?.isMultiplayer ?? false);
    final Widget? trailing = mine
        ? (amount == null ? null : _StakeLabel(amount: amount))
        : playable
            ? _PlayStakeButton(
                amount: stake == null ? null : _StakeGrid._chipAmount(stake!.stakeAmountMinor),
                enabled: canPlay,
                connecting: connecting,
                onPressed: onPlay,
              )
            : null;
    // The colour they play rings the avatar (Ludo); else my gold, or none.
    final ring = player.color?.color ?? (mine ? palette.gold : null);
    return Semantics(
      label: [
        player.displayName,
        player.isReady ? context.l10n.playerReady : status,
        if (type != null) type!.name,
        if (amount != null) amount,
        if (player.color != null) context.l10n.playerPlaysColor(player.color!.label),
        if (player.color != null && !mine && (stake?.playerCount ?? 2) == 2) context.l10n.playerYouWouldPlay(player.color!.opposite.label),
      ].join(', '),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        decoration: _rowCard(context, mine: mine),
        child: LayoutBuilder(builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          return Row(children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ring ?? Colors.transparent, width: 3)),
              child: PlayerAvatar(name: player.displayName, size: 40, ready: player.isReady && !mine),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(mine ? (player.displayName != 'You' ? context.l10n.nameYou(player.displayName) : context.l10n.commonYou) : player.displayName,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: AppType.ui(size: 16, weight: FontWeight.w800, color: theme.colorScheme.onSurface)),
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  // Another type than mine stands out: playing them switches my type.
                  if (type != null) VariantTag(variant: type!, emphasized: myType != null && type!.type != myType!.type),
                  if (type?.hasCaptureChoice ?? false) CaptureTag(rule: type!.captureRule),
                  // Ludo: the goal they play (first to N home).
                  if (player.tokensToWin != null) GoalCrowns(goal: player.tokensToWin!),
                  // Ludo: the colour they asked for; in 1v1 I get the corner across.
                  if (player.color != null) LudoColorTag(color: player.color!, youGet: !mine && (stake?.playerCount ?? 2) == 2 ? player.color!.opposite : null),
                  if (stake != null && (stake!.playerCount > 2 || sizeBadge)) PlayersTag(count: stake!.playerCount),
                  // The amount is on the button (or my label); else here.
                  if (showStake && amount != null && trailing == null) Text(amount, style: AppType.money(size: 16, color: palette.money)),
                  Text(status, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                ]),
              ]),
            ),
            if (trailing != null && !mine && constraints.maxWidth < 280 * textScale)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Column(mainAxisSize: MainAxisSize.min, children: [trailing, messageButton]),
              )
            else ...[
              messageButton,
              // Longer words (Oromo, Amharic) shrink rather than squeeze the name.
              if (trailing != null) ConstrainedBox(constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.34), child: trailing),
            ],
          ]);
        }),
      ),
    );
  }

  static String _waited(DateTime? readyAt) {
    if (readyAt == null) return appL10n.readyLabel;
    final minutes = DateTime.now().toUtc().difference(readyAt.toUtc()).inMinutes;
    return minutes < 1 ? appL10n.readyNow : appL10n.readyMinutes(minutes);
  }
}

/// "Play" over the amount, outlined gold: the screen's one filled button is
/// "I'm ready".
class _PlayStakeButton extends StatelessWidget {
  const _PlayStakeButton({required this.amount, required this.enabled, required this.connecting, required this.onPressed});

  /// Short amount (50, 1K); null shows "Play" alone.
  final String? amount;
  final bool enabled;
  final bool connecting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final ink = enabled ? palette.money : Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      enabled: enabled && !connecting,
      label: context.l10n.playButton,
      excludeSemantics: true,
      child: Material(
        color: enabled ? palette.moneyTint : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: enabled ? palette.gold : palette.border, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled && !connecting ? onPressed : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 76, minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Center(
                widthFactor: 1,
                child: connecting
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold))
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(context.l10n.playButton, maxLines: 1, style: AppType.ui(size: amount == null ? 15 : 12.5, weight: FontWeight.w800, color: ink)),
                          if (amount != null) Text(amount!, maxLines: 1, style: AppType.money(size: 19, color: ink).copyWith(height: 1.05)),
                        ]),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// My own row: the stake I wait at.
class _StakeLabel extends StatelessWidget {
  const _StakeLabel({required this.amount});
  final String amount;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(amount, maxLines: 1, style: AppType.money(size: 19, color: AppPalette.of(context).money)),
      );
}

//// The thumb zone.
///
/// Not ready: choose the game type (when the game has several), the table
/// size, the Ludo goal and the stake, then one gold "I'm ready" (at a 3–4
/// player stake: "Create room" or "Join room"). Ready: what I wait for, and
/// Stop looking. Auto-match lives in the sidebar and the ⋮ menu.
class _Composer extends ConsumerStatefulWidget {
  const _Composer({required this.state, required this.onStop});
  final LiveLobbyState state;

  /// Stop waiting (and change my terms).
  final VoidCallback onStop;

  @override
  ConsumerState<_Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<_Composer> {
  /// Folded: one line of what I picked with Change, then the big "I'm ready".
  /// Change (or the arrow) opens every choice. Open at first, to set up.
  bool _folded = false;

  static bool _waiting(LiveLobbyState state) => state.isReady || state.isChallenged;

  /// The stake I last moved off (so it is moved once, not on every build).
  String? _movedFrom;

  /// A stake that isn't on the grid (an old 10 or 20) moves once to the
  /// smallest grid amount, when my balance covers it. Until then the panel
  /// shows that amount and asks for a deposit.
  void _keepOnGrid(LiveLobbyState state, BigInt? balance) {
    if (_waiting(state) || state.busy || state.loading || state.isRecovering) return;
    if (balance == null || balance < BigInt.from(firstLobbyStakeMinor)) return;
    final stake = state.panelStake;
    if (stake == null || isLobbyStake(stake.stakeAmountMinor) || _movedFrom == stake.id) return;
    _movedFrom = stake.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _playAmount(ref.read(liveLobbyControllerProvider.notifier), ref.read(liveLobbyControllerProvider), firstLobbyStakeMinor);
    });
  }

  @override
  void didUpdateWidget(covariant _Composer old) {
    super.didUpdateWidget(old);
    // Stop looking opens the choices fresh (to change my terms).
    if (_waiting(old.state) && !_waiting(widget.state)) _folded = false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final state = widget.state;
    final waiting = _waiting(state);
    _keepOnGrid(state, ref.watch(walletControllerProvider.select((s) => s.wallet?.availableBalance)));
    return AnimatedSize(
      duration: AppMotion.sheet,
      curve: AppMotion.curve,
      alignment: Alignment.bottomCenter,
      child: Container(
        decoration: BoxDecoration(
          // The card colour: ivory by day, the table at night.
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: waiting ? palette.live.withValues(alpha: 0.5) : palette.border)),
          // The panel lifts over the list (light mode).
          boxShadow: [for (final s in palette.shadow) BoxShadow(color: s.color, blurRadius: s.blurRadius + 6, offset: Offset(0, -s.offset.dy - 2))],
        ),
        child: SafeArea(
          top: false,
          child: waiting
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: _WaitingBar(state: state, onStop: state.isReady && !state.busy ? widget.onStop : null),
                )
              : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (!_folded) _FoldArrow(folded: _folded, onTap: () => setState(() => _folded = true)),
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, _folded ? 16 : 0, 16, 14),
                    child: _ReadyChoices(
                      state: state,
                      folded: _folded,
                      onChange: () => setState(() => _folded = false),
                    ),
                  ),
                ]),
        ),
      ),
    );
  }
}

/// The small arrow on top of the lobby panel: hide or show it.
class _FoldArrow extends StatelessWidget {
  const _FoldArrow({required this.folded, required this.onTap});
  final bool folded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Semantics(
        button: true,
        label: folded ? context.l10n.panelShow : context.l10n.panelHide,
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            width: 64,
            height: 28,
            child: AnimatedRotation(
              turns: folded ? 0.5 : 0,
              duration: AppMotion.state,
              curve: AppMotion.curve,
              child: Icon(Icons.keyboard_arrow_down_rounded, size: 24, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

/// Everything to choose before getting ready, and the gold "I'm ready".
class _ReadyChoices extends ConsumerWidget {
  const _ReadyChoices({required this.state, this.folded = false, this.onChange});
  final LiveLobbyState state;

  /// One line of what I picked (with Change), then the big action.
  final bool folded;

  /// Change: open every choice.
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final controller = ref.read(liveLobbyControllerProvider.notifier);
    final prefs = ref.watch(playerPreferencesProvider);
    final preferences = ref.read(playerPreferencesProvider.notifier);
    final isLudo = state.gameCode == GameCodes.ludo;
    // 1v1 (or a Karta table): rooms are made in their own sheet.
    final seat = state.panelStake;
    final balance = ref.watch(walletControllerProvider.select((s) => s.wallet?.availableBalance));
    bool canCover(GameMode mode) => balance == null || balance >= BigInt.from(mode.stakeAmountMinor);
    final locked = state.busy || state.isRecovering;
    final typed = _typed(state);

    // The fixed grid, at my type and table size. An amount with a stake shows
    // it (and who waits there); the rest are made when picked.
    final pool = state.stakesOf(rules: typed ? state.myRules : null, players: state.panelPlayers);
    final template = seat ?? pool.firstOrNull;
    final stakes = [
      if (template != null)
        for (final etb in lobbyStakesEtb)
          (pool.where((m) => m.stakeAmountMinor == etb * 100).toList()..sort((a, b) => (a.custom ? 1 : 0) - (b.custom ? 1 : 0))).firstOrNull ??
              template.asRoom(players: state.panelPlayers, amountMinor: etb * 100),
    ];
    // What "I'm ready" plays. My seat, unless it isn't on the grid (an old 10
    // or 20): then the smallest amount, which I sit at when I press.
    final stake = seat != null && isLobbyStake(seat.stakeAmountMinor) ? seat : stakes.firstOrNull;
    final affordable = stake == null || canCover(stake);

    Future<void> getReady(GameMode stake) async {
      HapticFeedback.mediumImpact();
      var id = stake.id;
      if (seat == null || seat.stakeAmountMinor != stake.stakeAmountMinor) {
        await _playAmount(controller, state, stake.stakeAmountMinor);
        final now = ref.read(liveLobbyControllerProvider).panelStake;
        if (now?.stakeAmountMinor != stake.stakeAmountMinor) return; // the move failed; the error is shown
        id = now!.id;
      }
      await controller.readyAt(id, tokensToWin: isLudo ? prefs.tokensToWin : null, autoMatch: prefs.autoMatch);
    }

    final sizes = [
      for (final size in state.offeredPlayerCounts)
        if (!state.roomSizes.contains(size)) size
    ];
    final multiplayer = stake?.isMultiplayer ?? false;

    // Full width in the panel, big in the thumb zone.
    final accent = GameAccent.of(state.gameCode);
    final ButtonStyle readyStyle = FilledButton.styleFrom(
      backgroundColor: accent.cta,
      foregroundColor: Colors.white,
      minimumSize: const Size(64, 48),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: AppType.display(size: 17),
    );
    final ButtonStyle actionStyle = FilledButton.styleFrom(
      minimumSize: const Size(64, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: AppType.display(size: 17), // like readyStyle: one turns into the other
    );
    final Widget action = !affordable
        ? FilledButton.icon(
            style: actionStyle,
            onPressed: () => context.push(depositFor(stake.stakeAmountMinor)),
            icon: const Icon(Icons.add_rounded),
            label: Text(context.l10n.addFunds),
          )
        : FilledButton(
            style: readyStyle,
            onPressed: locked || stake == null
                ? null
                : () => getReady(stake),
            child: state.busy
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.casino_outlined, size: 17),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        stake == null ? context.l10n.imReady : context.l10n.imReadyAt(MoneyFormatter.compactEtb(stake.stakeAmountMinor)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ]),
          );

    // What the winner takes, under the big button.
    final Widget? winnerLine = stake == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: context.l10n.winnerGets(MoneyFormatter.compactEtb(stake.winnerGetsMinor(isLudo ? prefs.tokensToWin : null)))),
                TextSpan(text: '  ·  ${context.l10n.secondsPerMove(stake.turnDurationSeconds)}', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
              ]),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.ui(size: 13.5, weight: FontWeight.w700, color: palette.live),
            ),
          );

    if (folded) {
      final variant = typed ? GameVariants.find(state.myRules) : null;
      final color = isLudo && ludoPlayersChooseColors(state.panelPlayers) ? prefs.ludoColor : null;
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (color != null) LudoColorTag(color: color),
              if (variant != null) VariantTags(variant: variant),
              if (stake != null && stake.playerCount > 2) PlayersTag(count: stake.playerCount),
              // The goal, in crowns and in words.
              if (isLudo)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  GoalCrowns(goal: prefs.tokensToWin),
                  const SizedBox(width: 6),
                  // Long words or large text: the words give way, the crowns stay.
                  Flexible(
                    child: ExcludeSemantics(
                      child: Text(GoalChips.label(prefs.tokensToWin),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.ui(size: 13.5, weight: FontWeight.w700, color: theme.colorScheme.onSurface)),
                    ),
                  ),
                ]),
              if (prefs.autoMatch && !multiplayer)
                Icon(Icons.bolt_rounded, size: 16, color: theme.colorScheme.primary, semanticLabel: context.l10n.autoMatchOn),
            ]),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: locked ? null : onChange,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: const StadiumBorder(),
              side: BorderSide(color: palette.border),
              foregroundColor: theme.colorScheme.onSurface,
              textStyle: AppType.ui(size: 14, weight: FontWeight.w800),
            ),
            child: Text(context.l10n.commonChange),
          ),
        ]),
        const SizedBox(height: 12),
        action,
        if (winnerLine != null) winnerLine,
      ]);
    }

    final mine = GameVariants.find(state.myRules);
    final capture = mine?.captureRule ?? CaptureRule.must;

    // My amount stays in the other type (made if it has no such stake).
    Future<void> switchTo(GameVariant variant) async {
      final amount = stake?.stakeAmountMinor;
      final same = state.stakeFor(rules: variant.rulesVersion, players: state.panelPlayers, amountMinor: amount);
      if (amount == null || same?.stakeAmountMinor == amount) return controller.switchRules(variant.rulesVersion);
      if (affordable) return _playAmount(controller, state, amount, rules: variant.rulesVersion);
      if (same != null) return controller.switchRules(variant.rulesVersion);
      // Nothing of this type to sit at until the balance covers a stake.
      if (await addFundsToPlay(context, ref, amount) && context.mounted) {
        await _playAmount(controller, ref.read(liveLobbyControllerProvider), amount, rules: variant.rulesVersion);
      }
    }

    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (state.offeredVariants.length > 1) ...[
        VariantPicker(
          compact: true,
          variants: state.offeredVariants,
          selected: mine?.type,
          readyCounts: {
            for (final variant in state.offeredVariants) variant: state.readyCountOfRules(variant.withCapture(capture).rulesVersion),
          },
          enabled: !locked,
          onChanged: (variant) => switchTo(variant.withCapture(capture)),
        ),
        const SizedBox(height: 6),
      ],
      // Dama: must capture, capture by choice, or by choice with a price for forgetting.
      if (state.freeCapture && mine != null) ...[
        CaptureChoice(
          rule: capture,
          options: [CaptureRule.must, CaptureRule.free, if (state.captureClaim) CaptureRule.claim],
          readyCounts: {
            for (final option in CaptureRule.values) option: state.readyCountOfRules(mine.withCapture(option).rulesVersion),
          },
          enabled: !locked,
          onChanged: (option) {
            if (option == CaptureRule.claim) unawaited(explainClaimOnce(context, ref));
            switchTo(mine.withCapture(option));
          },
        ),
        const SizedBox(height: 6),
      ],
      if (sizes.length > 1) ...[
        PlayerCountChips(
          counts: sizes,
          selected: state.panelPlayers,
          readyCounts: {for (final size in sizes) size: state.readyCountOfPlayers(size)},
          enabled: !locked,
          onChanged: controller.switchPlayers,
        ),
        const SizedBox(height: 6),
      ],
      if (isLudo) ...[
        GoalChips(selected: prefs.tokensToWin, enabled: !locked, onChanged: preferences.setTokensToWin),
        const SizedBox(height: 6),
        LudoColorPicker(
          selected: ludoPlayersChooseColors(state.panelPlayers) ? prefs.ludoColor : null,
          enabled: !locked && ludoPlayersChooseColors(state.panelPlayers),
          onChanged: preferences.setLudoColor,
        ),
        const SizedBox(height: 4),
        LudoColorDeal(selected: prefs.ludoColor, drawn: !ludoPlayersChooseColors(state.panelPlayers)),
        const SizedBox(height: 6),
      ],
      _StakeGrid(
        pick: accent.pick,
        stakes: stakes,
        selectedId: stakes.where((m) => m.stakeAmountMinor == stake?.stakeAmountMinor).firstOrNull?.id,
        enabled: !locked,
        canCover: canCover,
        readyAt: (stake) =>
            state.readyCountAtAmount(stake.stakeAmountMinor, rules: typed ? state.myRules : null, players: state.panelPlayers),
        onPick: (id) => _playAmount(controller, state, stakes.firstWhere((m) => m.id == id).stakeAmountMinor),
        onShort: (mode) async {
          if (await addFundsToPlay(context, ref, mode.stakeAmountMinor) && context.mounted) {
            await _playAmount(controller, ref.read(liveLobbyControllerProvider), mode.stakeAmountMinor);
          }
        },
      ),
      const SizedBox(height: 10),
      action,
      if (winnerLine != null) winnerLine,
    ]);
  }
}

/// Ready: a pulsing ring in my colour, what I wait for (at a 3–4 player stake,
/// how full my room is), and Stop looking.
class _WaitingBar extends ConsumerWidget {
  const _WaitingBar({required this.state, this.onStop});
  final LiveLobbyState state;

  /// Stop waiting; null while it can't (a request is open, or busy).
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final me = state.selfPlayer;
    final stake = state.myStake;
    // What the server holds for me (my row), else what I chose on this device.
    final prefs = ref.watch(playerPreferencesProvider);
    final bool autoMatch = me?.autoMatch ?? prefs.autoMatch;
    final int? goal = state.gameCode == GameCodes.ludo ? (me?.tokensToWin ?? prefs.tokensToWin) : null;
    final seats = stake?.isAutoTable == true ? stake!.playerCount : null;
    final fill = state.tableFill(tokensToWin: goal);
    final title = state.isChallenged
        ? context.l10n.readyRequestOpen
        : seats != null
            ? context.l10n.readyWaitingFill(fill, seats)
            : autoMatch
                ? context.l10n.readyLooking
                : context.l10n.readyWaitingSomeone;
    final type = _typeOf(state, stake);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
        container: true,
        liveRegion: true,
        label: context.l10n.readyYoureReady(title),
        excludeSemantics: true,
        child: Row(children: [
          _PulseToken(color: me?.color?.color ?? palette.live),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppType.display(size: 19, color: palette.live)),
              const SizedBox(height: 4),
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                if (type != null) VariantTags(variant: type),
                if (goal != null) GoalCrowns(goal: goal),
                if (stake != null) Text(MoneyFormatter.compactEtb(stake.stakeAmountMinor), style: AppType.money(size: 16, color: palette.money)),
                if (seats != null)
                  _SeatDots(
                    filled: fill,
                    seats: seats,
                    colors: state.gameCode == GameCodes.ludo ? [for (final p in state.myRoom?.players ?? const <LobbyPlayer>[]) p.color] : null,
                  ),
                if (autoMatch && seats == null) Icon(Icons.bolt_rounded, size: 18, color: theme.colorScheme.primary, semanticLabel: context.l10n.autoMatchOn),
              ]),
            ]),
          ),
          // Stop: small, on the side, so the list keeps the room.
          if (seats == null) ...[
            const SizedBox(width: 8),
            Tooltip(
              message: context.l10n.lobbyStopLooking,
              child: OutlinedButton.icon(
                onPressed: onStop,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: const StadiumBorder(),
                  side: BorderSide(color: palette.border),
                  foregroundColor: theme.colorScheme.onSurface,
                  textStyle: AppType.ui(size: 13.5, weight: FontWeight.w800),
                ),
                icon: const Icon(Icons.close_rounded, size: 18),
                label: Text(context.l10n.lobbyStop),
              ),
            ),
          ],
        ]),
      ),
    ]);
  }
}

/// My token with two rings pulsing out from it while I wait. A still token
/// when the phone asks for less motion.
class _PulseToken extends StatefulWidget {
  const _PulseToken({required this.color});
  final Color color;

  @override
  State<_PulseToken> createState() => _PulseTokenState();
}

class _PulseTokenState extends State<_PulseToken> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = AppPalette.of(context).live;
    final surface = Theme.of(context).colorScheme.surface;
    Widget ring(double t) => Transform.scale(
          scale: 0.55 + 0.45 * t,
          child: Container(
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: live.withValues(alpha: (1 - t) * 0.7), width: 2)),
          ),
        );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 48,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) {
            final still = !_pulse.isAnimating;
            final t = _pulse.value;
            return Stack(fit: StackFit.expand, children: [
              ring(still ? 0.9 : t),
              ring(still ? 0.5 : (t + 0.5) % 1),
              Center(
                child: Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
                  child: Container(width: 10, height: 10, decoration: BoxDecoration(color: surface, shape: BoxShape.circle)),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

/// A table filling up: one person per seat, in join order. In Ludo each
/// person wears the colour that player plays (grey: random), so you see at a
/// glance who is red, blue…; an empty seat is an outline.
class _SeatDots extends StatelessWidget {
  const _SeatDots({required this.filled, required this.seats, this.colors});
  final int filled;
  final int seats;

  /// Ludo: the colour of each seated player (null = random). Absent: other games.
  final List<LudoColor?>? colors;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final ludo = colors;
    Color seatColor(int i) {
      if (i >= filled) return palette.border;
      if (ludo == null) return palette.live;
      final color = i < ludo.length ? ludo[i] : null;
      return color?.color ?? muted;
    }

    final names =
        ludo == null ? '' : ': ${[for (var i = 0; i < filled; i++) (i < ludo.length ? ludo[i]?.label : null) ?? context.l10n.colorRandom].join(', ')}';
    return Semantics(
      label: '${context.l10n.seatsInLabel(filled, seats)}$names',
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < seats; i++)
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Icon(i < filled ? Icons.person_rounded : Icons.person_outline_rounded, size: 20, color: seatColor(i)),
          ),
      ]),
    );
  }
}

/// A Karta table with a free seat: who sits there, its stake, and Join.
class _TableRow extends StatelessWidget {
  const _TableRow({required this.table, required this.enabled, required this.onJoin});
  final KartaTable table;
  final bool enabled;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final names = table.players.map((p) => p.fullName.split(' ').first).join(', ');
    final host = table.nameOf(table.hostId ?? table.starterId).split(' ').first;
    return Semantics(
      label: context.l10n.tableRowLabel(table.seated, table.maxSeats, MoneyFormatter.compactEtb(table.stakeMinor), names),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        decoration: _rowCard(context),
        child: Row(children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: palette.surfaceAlt,
            child: Icon(Icons.table_restaurant_rounded, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.l10n.roomOfHost(host), maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
              if (table.seated > 1) Text(names, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                _SeatDots(filled: table.seated, seats: table.maxSeats),
                Text(MoneyFormatter.compactEtb(table.stakeMinor), style: AppType.money(size: 16, color: palette.money)),
                Text(table.isOpen ? context.l10n.roomWaitingToStart : context.l10n.roundNumber(table.isPlaying ? table.round : table.round + 1),
                    style: theme.textTheme.bodySmall),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(72, 40),
              foregroundColor: theme.colorScheme.primary,
              side: BorderSide(color: enabled ? palette.gold : palette.border, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: AppType.ui(size: 15, weight: FontWeight.w700),
            ),
            onPressed: enabled ? onJoin : null,
            child: Text(context.l10n.commonJoin),
          ),
        ]),
      ),
    );
  }
}

/// How many wait at a stake, on its card's corner.
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF22C07A),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            count > 9 ? '9+' : '$count',
            textScaler: TextScaler.noScaling,
            style: AppType.money(size: 10.5, color: const Color(0xFF06281A)),
          ),
        ),
      );
}

/// Stakes as small chips in a grid. The chosen one is in the game's colour.
class _StakeGrid extends StatelessWidget {
  const _StakeGrid({
    required this.pick,
    required this.stakes,
    required this.selectedId,
    required this.enabled,
    required this.canCover,
    required this.readyAt,
    required this.onPick,
    this.onShort,
  });

  /// The game's colour for the picked stake.
  final Color pick;
  final List<GameMode> stakes;
  final String? selectedId;
  final bool enabled;
  final bool Function(GameMode stake) canCover;

  /// Players waiting at a stake: the number on its badge (0 = none).
  final int Function(GameMode stake) readyAt;
  final ValueChanged<String> onPick;

  /// A stake my balance can't cover was tapped (e.g. offer a deposit); null
  /// leaves such stakes disabled.
  final ValueChanged<GameMode>? onShort;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 6.0;
      final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final columns = (constraints.maxWidth / (44 * textScale)).floor().clamp(3, 7);
      final cell = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(spacing: gap, runSpacing: 10, children: [
        for (final stake in stakes)
          Builder(builder: (context) {
            final selected = stake.id == selectedId;
            final covered = canCover(stake);
            final ready = readyAt(stake);
            final amount = _chipAmount(stake.stakeAmountMinor);
            return SizedBox(
              width: cell,
              child: Stack(clipBehavior: Clip.none, fit: StackFit.passthrough, children: [
                Semantics(
                button: true,
                selected: selected,
                enabled: enabled && (covered || onShort != null),
                label: [
                  MoneyFormatter.compactEtb(stake.stakeAmountMinor),
                  if (ready > 0) context.l10n.pickerReadyCount(ready),
                  if (!covered) context.l10n.stakeAddFundsToPlay,
                ].join(', '),
                excludeSemantics: true,
                child: Material(
                  color: selected ? GameAccent.tint(context, pick) : scheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: selected ? pick : palette.border, width: selected ? 1.5 : 1),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: !enabled || selected || (!covered && onShort == null)
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            covered ? onPick(stake.id) : onShort!(stake);
                          },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 30),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            amount,
                            maxLines: 1,
                            style: AppType.money(
                              size: 12.5,
                              color: selected
                                  ? GameAccent.ink(context, pick)
                                  : covered
                                      ? scheme.onSurface
                                      : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                    ),
                  ),
                ),
                ),
                if (ready > 0) Positioned(right: -4, top: -8, child: IgnorePointer(child: _CountBadge(count: ready))),
              ]),
            );
          }),
      ]);
    });
  }

  /// 50, 100, 1000, 10000, 25K: whole birr on a chip (ETB is implied),
  /// short above 10,000.
  static String _chipAmount(int amountMinor) {
    final etb = amountMinor / 100;
    if (etb > 10000) {
      final k = etb / 1000;
      return '${k == k.roundToDouble() ? k.toStringAsFixed(0) : k.toStringAsFixed(1)}K';
    }
    return etb == etb.roundToDouble() ? etb.toStringAsFixed(0) : etb.toStringAsFixed(2);
  }
}

/// "Create a room" (3–4 player Ludo), laid out like the practice sheet:
/// players, goal and amount, then one button. Amounts are the game's 1v1
/// stakes or any other amount; no admin setup per size. When a room is
/// already open at the same terms, the button joins it, so rooms never split.
class _CreateRoomSheet extends ConsumerStatefulWidget {
  const _CreateRoomSheet();

  @override
  ConsumerState<_CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends ConsumerState<_CreateRoomSheet> {
  late int _size;
  late int _goal;
  int? _amount;

  @override
  void initState() {
    super.initState();
    final sizes = ref.read(liveLobbyControllerProvider).roomSizes;
    _size = sizes.isEmpty ? 4 : sizes.last;
    _goal = ref.read(playerPreferencesProvider).tokensToWin;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final lobby = ref.watch(liveLobbyControllerProvider);
    final balance = ref.watch(walletControllerProvider.select((s) => s.wallet?.availableBalance));
    bool canCover(GameMode mode) => balance == null || balance >= BigInt.from(mode.stakeAmountMinor);

    final sizes = lobby.roomSizes;
    final templates = lobby.roomTemplates;
    final template = templates.firstOrNull ?? lobby.panelStake;
    // Rooms are Ludo's: the same fixed amounts as the panel, as this room size.
    final amounts = [for (final etb in lobbyStakesEtb) etb * 100];
    final choices = [
      if (template != null)
        for (final amount in amounts) template.asRoom(players: _size, amountMinor: amount)
    ];
    final stake = choices.where((c) => c.stakeAmountMinor == _amount).firstOrNull ?? choices.where(canCover).firstOrNull ?? choices.firstOrNull;
    final open = stake == null ? null : lobby.roomAt(players: _size, amountMinor: stake.stakeAmountMinor, tokensToWin: _goal);
    int waitingAt(GameMode choice) => lobby.readyCountAtAmount(choice.stakeAmountMinor, rules: lobby.myRules, players: _size);

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(text, style: theme.textTheme.titleSmall),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(context.l10n.createARoom, style: theme.textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(context.l10n.roomStartsWhen(_size), style: theme.textTheme.bodySmall),
      const SizedBox(height: 18),
      if (sizes.length > 1) ...[
        label(context.l10n.playersLabel),
        PlayerCountChips(
          counts: sizes,
          selected: _size,
          readyCounts: {for (final size in sizes) size: lobby.rooms.where((room) => room.seats == size).length},
          onChanged: (size) => setState(() => _size = size),
        ),
        const SizedBox(height: 16),
      ],
      label(context.l10n.roomGoal),
      GoalChips(selected: _goal, onChanged: (goal) => setState(() => _goal = goal)),
      const SizedBox(height: 16),
      label(context.l10n.roomYourColour),
      Builder(builder: (context) {
        final choose = ludoPlayersChooseColors(_size);
        final taken = open == null || !choose ? const <LudoColor, String>{} : _takenIn(open);
        final mine = ref.watch(playerPreferencesProvider.select((p) => p.ludoColor));
        final shown = !choose || taken.containsKey(mine) ? null : mine;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LudoColorPicker(
            selected: shown,
            taken: taken,
            enabled: choose,
            onChanged: ref.read(playerPreferencesProvider.notifier).setLudoColor,
          ),
          const SizedBox(height: 6),
          LudoColorDeal(selected: shown, room: true, drawn: !choose),
        ]);
      }),
      const SizedBox(height: 16),
      label(context.l10n.stakeLabel),
      _StakeGrid(
        pick: GameAccent.ludo.pick, // rooms are Ludo's
        stakes: choices,
        selectedId: stake?.id,
        enabled: true,
        canCover: canCover,
        readyAt: waitingAt,
        onPick: (id) => setState(() => _amount = choices.firstWhere((c) => c.id == id).stakeAmountMinor),
        // Too much for my balance: pick it anyway; the button then offers the deposit.
        onShort: (mode) => setState(() => _amount = mode.stakeAmountMinor),
      ),
      if (stake != null) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: palette.moneyTint, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Expanded(child: Text(context.l10n.winnerGetsLabel, style: theme.textTheme.bodyMedium)),
            Text(MoneyFormatter.compactEtb(stake.winnerGetsMinor(_goal)), style: AppType.money(size: 18, color: palette.money)),
          ]),
        ),
      ],
      const SizedBox(height: 16),
      if (stake != null && !canCover(stake))
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(context);
            context.push(depositFor(stake.stakeAmountMinor));
          },
          icon: const Icon(Icons.add_rounded),
          label: Text(context.l10n.addFunds),
        )
      else
        FilledButton(
          onPressed: stake == null
              ? null
              : () {
                  // A colour someone in that room has: play random instead.
                  final mine = ref.read(playerPreferencesProvider).ludoColor;
                  if (open != null && _takenIn(open).containsKey(mine)) ref.read(playerPreferencesProvider.notifier).setLudoColor(null);
                  Navigator.pop(context, (players: _size, amountMinor: stake.stakeAmountMinor, goal: _goal));
                },
          child: Text.rich(TextSpan(children: [
            TextSpan(
              text: open == null
                  ? context.l10n.lobbyCreateRoom
                  : context.l10n.joinHostRoomCount(open.players.first.displayName.split(' ').first, open.players.length, open.seats),
            ),
            if (stake != null) TextSpan(text: '  ${MoneyFormatter.compactEtb(stake.stakeAmountMinor)}', style: AppType.money(size: 18)),
          ])),
        ),
    ]);
  }
}

/// "Create room" for Karta: seats (2–4) and the stake per round, then one
/// button. Nothing is paid until a round starts; the host starts the room.
class _CreateKartaRoomSheet extends ConsumerStatefulWidget {
  const _CreateKartaRoomSheet();

  @override
  ConsumerState<_CreateKartaRoomSheet> createState() => _CreateKartaRoomSheetState();
}

class _CreateKartaRoomSheetState extends ConsumerState<_CreateKartaRoomSheet> {
  int _seats = 4;
  int? _amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final lobby = ref.watch(liveLobbyControllerProvider);
    final balance = ref.watch(walletControllerProvider.select((s) => s.wallet?.availableBalance));
    bool canCover(GameMode mode) => balance == null || balance >= BigInt.from(mode.stakeAmountMinor);

    // The same fixed amounts as the panel.
    final templates = lobby.roomTemplates;
    final template = templates.firstOrNull ?? lobby.panelStake;
    final amounts = [for (final etb in lobbyStakesEtb) etb * 100];
    final choices = [
      if (template != null)
        for (final amount in amounts) template.asRoom(players: 2, amountMinor: amount)
    ];
    final stake = choices.where((c) => c.stakeAmountMinor == _amount).firstOrNull ?? choices.where(canCover).firstOrNull ?? choices.firstOrNull;

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(text, style: theme.textTheme.titleSmall),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(context.l10n.createARoom, style: theme.textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(
        context.l10n.kartaCreateRoomText,
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 18),
      label(context.l10n.roomSeats),
      PlayerCountChips(counts: const [2, 3, 4], selected: _seats, seats: true, onChanged: (seats) => setState(() => _seats = seats)),
      const SizedBox(height: 16),
      label(context.l10n.stakePerRound),
      _StakeGrid(
        pick: GameAccent.karta.pick,
        stakes: choices,
        selectedId: stake?.id,
        enabled: true,
        canCover: canCover,
        // Players in open rooms of this size and stake.
        readyAt: (choice) => lobby.tablesHere
            .where((table) => table.maxSeats == _seats && table.stakeMinor == choice.stakeAmountMinor)
            .fold(0, (sum, table) => sum + table.seated),
        onPick: (id) => setState(() => _amount = choices.firstWhere((c) => c.id == id).stakeAmountMinor),
        // Too much for my balance: pick it anyway; the button then offers the deposit.
        onShort: (mode) => setState(() => _amount = mode.stakeAmountMinor),
      ),
      if (stake != null) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: palette.moneyTint, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Expanded(child: Text(context.l10n.eachRoundWinnerGets, style: theme.textTheme.bodyMedium)),
            Text(MoneyFormatter.compactEtb(stake.estimatedWinnerPayoutMinor), style: AppType.money(size: 18, color: palette.money)),
          ]),
        ),
      ],
      const SizedBox(height: 16),
      if (stake != null && !canCover(stake))
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(context);
            context.push(depositFor(stake.stakeAmountMinor));
          },
          icon: const Icon(Icons.add_rounded),
          label: Text(context.l10n.addFunds),
        )
      else
        FilledButton(
          onPressed: stake == null ? null : () => Navigator.pop(context, (seats: _seats, amountMinor: stake.stakeAmountMinor)),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: context.l10n.createRoomSeats(_seats)),
            if (stake != null) TextSpan(text: '  ${MoneyFormatter.compactEtb(stake.stakeAmountMinor)}', style: AppType.money(size: 18)),
          ])),
        ),
    ]);
  }
}

/// Colours players in [room] asked for, with their first names.
Map<LudoColor, String> _takenIn(LobbyRoom room) => {
      for (final player in room.players)
        if (player.color != null) player.color!: player.displayName.split(' ').first,
    };

/// Joining a room: its terms in full, and that the stake locks only at the start.
Future<bool?> _confirmJoinRoom(BuildContext context, LobbyRoom room, GameVariant? type) {
  final theme = Theme.of(context);
  final host = room.players.first.displayName.split(' ').first;
  return showAppSheet<bool>(
    context,
    builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(context.l10n.joinHostRoomQ(host), style: theme.textTheme.titleLarge),
      const SizedBox(height: 6),
      Text(
        context.l10n.joinRoomText(room.players.length, room.seats),
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        PlayersTag(count: room.seats),
        if (type != null) VariantTag(variant: type, emphasized: true),
        GoalCrowns(goal: room.tokensToWin, size: 16),
        Text(GoalChips.label(room.tokensToWin), style: theme.textTheme.titleSmall),
        _SeatDots(filled: room.players.length, seats: room.seats, colors: [for (final p in room.players) p.color]),
      ]),
      const SizedBox(height: 16),
      Text(context.l10n.roomYourColour, style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),
      Consumer(builder: (context, ref, _) {
        final choose = ludoPlayersChooseColors(room.seats);
        final taken = choose ? _takenIn(room) : const <LudoColor, String>{};
        final mine = ref.watch(playerPreferencesProvider.select((p) => p.ludoColor));
        final shown = !choose || taken.containsKey(mine) ? null : mine;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LudoColorPicker(
            selected: shown,
            taken: taken,
            enabled: choose,
            onChanged: ref.read(playerPreferencesProvider.notifier).setLudoColor,
          ),
          const SizedBox(height: 6),
          LudoColorDeal(selected: shown, room: true, drawn: !choose),
        ]);
      }),
      const SizedBox(height: 12),
      Row(children: [
        StakePill(amountMinor: room.stake.stakeAmountMinor, prefix: context.l10n.stakeLabel, large: true),
        const SizedBox(width: 8),
        StakePill(amountMinor: room.stake.winnerGetsMinor(room.tokensToWin), prefix: context.l10n.prizeLabel, large: true),
      ]),
      const SizedBox(height: 20),
      Consumer(
          builder: (context, ref, _) => FilledButton(
                onPressed: () {
                  // A colour someone in the room has: play random instead.
                  final mine = ref.read(playerPreferencesProvider).ludoColor;
                  if (_takenIn(room).containsKey(mine)) ref.read(playerPreferencesProvider.notifier).setLudoColor(null);
                  Navigator.pop(context, true);
                },
                child: Text(context.l10n.joinAmount(MoneyFormatter.compactEtb(room.stake.stakeAmountMinor))),
              )),
      const SizedBox(height: 8),
      TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.notNow)),
    ]),
  );
}

/// My open invite: the code to share, its countdown, and cancel.
class _InviteSheet extends ConsumerWidget {
  const _InviteSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(liveLobbyControllerProvider);
    final invite = state.activeChallenge;
    final theme = Theme.of(context);
    ref.listen(liveLobbyControllerProvider.select((s) => s.activeChallenge?.id), (previous, next) {
      if (previous != null && next != previous && Navigator.canPop(context)) Navigator.pop(context);
    });
    if (invite == null || !invite.isInvite) {
      return const SizedBox(height: 80);
    }
    final code = invite.displayInviteCode ?? '';
    final stake = state.stakeById(invite.gameModeId);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(context.l10n.lobbyInviteFriend, style: theme.textTheme.titleLarge)),
        CountdownRing(expiresAt: invite.expiresAt, total: invite.expiresAt.difference(invite.createdAt), size: 44),
      ]),
      const SizedBox(height: 6),
      Text(
        context.l10n.inviteText,
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 18),
      Material(
        color: AppPalette.of(context).surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _copy(context, code),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            child: Row(children: [
              Expanded(
                child: Text(
                  code,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(letterSpacing: 3, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
              const Icon(Icons.copy_rounded),
            ]),
          ),
        ),
      ),
      if (stake != null) ...[
        const SizedBox(height: 12),
        if (_typeOf(state, stake) case final type?) ...[
          Center(child: VariantTags(variant: type, emphasized: true)),
          const SizedBox(height: 8),
        ],
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          StakePill(amountMinor: stake.stakeAmountMinor, prefix: context.l10n.stakeLabel),
          const SizedBox(width: 8),
          StakePill(amountMinor: stake.winnerGetsMinor(ref.watch(playerPreferencesProvider).tokensToWin), prefix: context.l10n.prizeLabel),
        ]),
      ],
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: () => _copy(context, code), icon: const Icon(Icons.copy_rounded), label: Text(context.l10n.copyCode)),
      const SizedBox(height: 10),
      OutlinedButton(
        onPressed: state.busy ? null : () => ref.read(liveLobbyControllerProvider.notifier).cancel(),
        child: Text(state.busy ? context.l10n.cancelling : context.l10n.cancelInvite),
      ),
    ]);
  }

  void _copy(BuildContext context, String code) {
    Clipboard.setData(ClipboardData(text: code.replaceAll('-', '')));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.codeCopied)));
  }
}

/// Playing someone on their terms when they differ from mine: their stake
/// (and type) and, in Ludo, their goal ([theirGoal] when it differs).
Future<bool?> _confirmStakeChange(
  BuildContext context,
  LobbyPlayer player,
  GameMode stake, {
  GameVariant? theirType,
  GameVariant? myType,
  int? theirGoal,
}) {
  final theme = Theme.of(context);
  // The type I switch to, when it differs from mine.
  final GameVariant? newType = theirType != null && theirType != myType ? theirType : null;
  final what = [
    if (newType != null) context.l10n.termGameType,
    context.l10n.termStake,
    if (theirGoal != null) context.l10n.termGoal,
  ];
  return showAppSheet<bool>(
    context,
    builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
        context.l10n.playNameForAmount(player.displayName, MoneyFormatter.compactEtb(stake.stakeAmountMinor)),
        style: theme.textTheme.titleLarge,
      ),
      const SizedBox(height: 6),
      Text(
        newType != null
            ? context.l10n.theirTypeTerms(player.displayName, newType.name, newType.rule, what.join(', '))
            : context.l10n.theirTerms(player.displayName, what.join(', ')),
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 16),
      if (theirGoal != null) ...[
        Row(children: [
          GoalCrowns(goal: theirGoal, size: 16),
          const SizedBox(width: 8),
          Text(GoalChips.label(theirGoal), style: theme.textTheme.titleSmall),
        ]),
        const SizedBox(height: 10),
      ],
      if (newType != null) ...[
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if (myType != null) ...[
            VariantTags(variant: myType, large: true),
            Icon(Icons.arrow_forward_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
          ],
          VariantTags(variant: newType, emphasized: true, large: true),
        ]),
        const SizedBox(height: 10),
      ],
      Row(children: [
        StakePill(amountMinor: stake.stakeAmountMinor, prefix: context.l10n.stakeLabel, large: true),
        const SizedBox(width: 8),
        StakePill(amountMinor: stake.winnerGetsMinor(theirGoal ?? player.tokensToWin), prefix: context.l10n.prizeLabel, large: true),
      ]),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: Text(context.l10n.playForAmount(MoneyFormatter.compactEtb(stake.stakeAmountMinor))),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.notNow)),
    ]),
  );
}

Future<bool?> _confirmLeaveReady(BuildContext context) => showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.leaveLobbyTitle),
        content: Text(context.l10n.leaveLobbyText),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.commonStay)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.l10n.commonLeave)),
        ],
      ),
    );

/// Enter a friend's invite code; joining starts the match.
Future<void> _joinWithCode(BuildContext context, WidgetRef ref, String gameCode) async {
  final joined = await showAppSheet<({String matchId, String? gameCode})>(context, builder: (_) => const _JoinCodeSheet());
  // The code decides the game (a friend may have sent a code for another game).
  if (joined != null && context.mounted) context.go(GameRoutes.match(joined.gameCode ?? gameCode, joined.matchId));
}

/// Shared with Home: open the "join with a code" sheet from anywhere.
Future<void> showJoinWithCode(BuildContext context, WidgetRef ref) => _joinWithCode(context, ref, GameCodes.ludo);

class _JoinCodeSheet extends ConsumerStatefulWidget {
  const _JoinCodeSheet();
  @override
  ConsumerState<_JoinCodeSheet> createState() => _JoinCodeSheetState();
}

class _JoinCodeSheetState extends ConsumerState<_JoinCodeSheet> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _code.text.trim().length < 4) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final joined = await ref.read(liveLobbyControllerProvider.notifier).joinInvite(_code.text.replaceAll('-', ''));
      if (mounted) Navigator.pop(context, joined);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error is InviteJoinException ? error.message : context.l10n.joinCouldNot;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(context.l10n.lobbyJoinWithCode, style: theme.textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(context.l10n.joinCodeText, style: theme.textTheme.bodySmall),
      const SizedBox(height: 16),
      TextField(
        controller: _code,
        autofocus: true,
        textAlign: TextAlign.center,
        textCapitalization: TextCapitalization.characters,
        style: theme.textTheme.headlineSmall?.copyWith(letterSpacing: 3),
        decoration: InputDecoration(hintText: 'ABCDE-FGHJK', errorText: _error),
        onSubmitted: (_) => _submit(),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _busy ? null : _submit,
        child: _busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4)) : Text(context.l10n.joinMatch),
      ),
    ]);
  }
}

/// Square art for a game (kept for the result screen and others).
Widget gameHeroArt(String gameCode) => GameArt(code: gameCode);
