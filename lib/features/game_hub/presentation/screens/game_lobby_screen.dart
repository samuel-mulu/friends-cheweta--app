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
import 'package:friends_game_app/core/widgets/token_hop_loader.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/chat/presentation/widgets/chat_thread.dart';
import 'package:friends_game_app/features/dama/presentation/screens/dama_match_screen.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/variant_picker.dart';
import 'package:friends_game_app/features/game_hub/domain/game_mode.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/game_hub/presentation/controllers/game_hub_controller.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_grid.dart';
import 'package:friends_game_app/features/karta/domain/karta_table.dart';
import 'package:friends_game_app/features/karta/presentation/screens/karta_match_screen.dart';
import 'package:friends_game_app/features/live_lobby/domain/lobby_player.dart';
import 'package:friends_game_app/features/live_lobby/presentation/controllers/live_lobby_controller.dart';
import 'package:friends_game_app/features/match/application/practice_launcher.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/features/shell/presentation/widgets/app_sidebar.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:friends_game_app/features/wallet/presentation/widgets/balance_pill.dart';

/// A lobby offers a type picker and type badges once two or more of its game's
/// types have stakes (Dama እግረኛ / ታንከኛ; Ludo መመለስ ያለበት / የሌለበት / የረሳ ይሸነፋል).
bool _typed(LiveLobbyState state) => state.offeredVariants.length > 1;

/// The type of a stake, in a lobby that offers types (null otherwise).
GameVariant? _typeOf(LiveLobbyState state, GameMode? stake) => _typed(state) ? GameVariants.find(stake?.rulesVersion) : null;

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
    unawaited(_lobby.open(widget.gameCode, stakes: stakes, stakeId: widget.initialStakeId ?? _lastVariantStake(stakes)));
  }

  /// A game with types opens on the type played last (its classic type the
  /// first time): that type's smallest stake. Null: the server's default.
  String? _lastVariantStake(List<GameMode> stakes) {
    final catalog = stakes.where((stake) => !stake.custom).toList();
    final offered = GameVariants.of(widget.gameCode).where((v) => catalog.any((s) => s.rulesVersion == v.rulesVersion));
    if (offered.length < 2) return null;
    final variant = ref.read(playerPreferencesProvider).variantFor(widget.gameCode);
    final ofType = catalog.where((stake) => stake.rulesVersion == variant?.rulesVersion).toList()
      ..sort((a, b) => a.stakeAmountMinor.compareTo(b.stakeAmountMinor));
    return ofType.isEmpty ? null : ofType.first.id;
  }

  Future<void> _reloadLobby() async {
    final wasOpened = _opened;
    await ref.read(gameHubControllerProvider.notifier).load();
    if (!mounted || !wasOpened) return;

    final stakes = ref.read(gameHubControllerProvider).modesFor(widget.gameCode);
    final current = ref.read(liveLobbyControllerProvider);
    if (stakes.isNotEmpty) {
      await _lobby.open(widget.gameCode, stakes: stakes, stakeId: current.myStakeId ?? widget.initialStakeId);
    }
  }

  @override
  void dispose() {
    // Lobby membership lives exactly as long as this screen (also on the way
    // into a match; the server already removed us then, so this is a no-op).
    Future.microtask(_lobby.leave);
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
            ? hub.error ?? 'No stakes are available for ${entry.name} right now.'
            : state.gameCode == widget.gameCode && state.myStakeId == null
                ? state.error
                : null;
    final showTabs = hasStakes && lobbyError == null;

    // Back goes one step: to the screen below, or Home when the lobby was
    // opened on its own (after a match); never out of the app from here.
    final hasScreenBelow = context.canPop();
    return PopScope(
      canPop: !state.isChallenged && !state.isReady && hasScreenBelow,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (state.isChallenged) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Answer the request first.')));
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
        // The app's sidebar, here too (Games is where the lobby belongs).
        drawer: Drawer(
          width: AppSidebar.width,
          child: AppSidebar(selectedIndex: 0, onDestinationSelected: (index) => _goFromSidebar(context, index)),
        ),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leadingWidth: 96,
          // Back (one step, through the checks below) and the sidebar.
          leading: Row(children: [
            IconButton(tooltip: 'Back', onPressed: () => Navigator.maybePop(context), icon: const BackButtonIcon()),
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Menu',
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu_rounded),
              ),
            ),
          ]),
          titleSpacing: 4,
          title: Text(entry.name),
          actions: [
            if (practiceGameCodes.contains(widget.gameCode))
              IconButton(
                tooltip: 'Practice with a bot (free)',
                onPressed: () => showPracticeSheet(context, ref, gameCode: widget.gameCode),
                icon: const Icon(Icons.smart_toy_outlined),
              ),
            if (showTabs) _ChatButton(unread: state.chatUnread, onPressed: () => _openChat(context)),
            const BalancePill(),
            PopupMenuButton<String>(
              tooltip: 'More',
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (value) => switch (value) {
                'code' => _joinWithCode(context, ref, widget.gameCode),
                'invite' => _invite(context),
                _ => _rules(context),
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'code', child: _MenuRow(Icons.key_rounded, 'Join with a code')),
                const PopupMenuItem(value: 'invite', child: _MenuRow(Icons.person_add_alt_1_rounded, 'Invite a friend')),
                if (widget.gameCode != GameCodes.ludo) const PopupMenuItem(value: 'rules', child: _MenuRow(Icons.menu_book_rounded, 'How to play')),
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
        // The thumb zone: type, stake and the one gold action.
        bottomNavigationBar: showTabs ? _Composer(state: state, onOtherAmount: () => _pickCustomStake(context)) : null,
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
          content: Text('You need ${MoneyFormatter.compactEtb(theirs.stakeAmountMinor)} to play ${player.displayName}.'),
          action: SnackBarAction(label: 'Add funds', onPressed: () => context.push('/deposit')),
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
          content: Text('You need ${MoneyFormatter.compactEtb(table.stakeMinor)} for a round at this table.'),
          action: SnackBarAction(label: 'Add funds', onPressed: () => context.push('/deposit')),
        ));
      return;
    }
    HapticFeedback.selectionClick();
    await _lobby.joinTable(table.id);
  }

  /// A sidebar destination: leave the lobby for it (asking first while I wait,
  /// as Back does).
  Future<void> _goFromSidebar(BuildContext context, int index) async {
    final router = GoRouter.of(context);
    Navigator.of(context).pop(); // close the sidebar
    final state = ref.read(liveLobbyControllerProvider);
    if (state.isChallenged) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Answer the request first.')));
      return;
    }
    if (state.isReady) {
      if (await _confirmLeaveReady(context) != true || !mounted) return;
      await _lobby.leave();
    }
    router.go(AppSidebar.paths[index]);
  }

  /// Join a 3–4 player room on its terms (stake and goal); it starts when full.
  Future<void> _joinRoom(BuildContext context, LobbyRoom room) async {
    final balance = ref.read(walletControllerProvider).wallet?.availableBalance;
    if (balance != null && balance < BigInt.from(room.stake.stakeAmountMinor)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('You need ${MoneyFormatter.compactEtb(room.stake.stakeAmountMinor)} to join this room.'),
          action: SnackBarAction(label: 'Add funds', onPressed: () => context.push('/deposit')),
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
    final picked = await showAppSheet<({int players, int amountMinor, int goal})>(context, builder: (_) => const _CreateRoomSheet());
    if (picked == null || !context.mounted) return;
    HapticFeedback.mediumImpact();
    await _lobby.createRoom(players: picked.players, amountMinor: picked.amountMinor, tokensToWin: picked.goal);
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

  /// Any amount: the stake appears in the lobby for everyone while I sit at it.
  Future<void> _pickCustomStake(BuildContext context) async {
    if (ref.read(liveLobbyControllerProvider).isChallenged) return;
    final amount = await showAppSheet<int>(context, builder: (_) => const _CustomStakeSheet());
    if (amount == null) return;
    // In a typed Dama lobby the custom stake is of the type I play.
    final state = ref.read(liveLobbyControllerProvider);
    await _lobby.playCustomStake(amount, rulesVersion: _typed(state) ? state.myRules : null, playerCount: state.panelPlayers);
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
        Text('Reconnecting…', style: AppType.ui(size: 13.5, weight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
      ]),
    );
  }
}

//// Lobby chat in the header: an icon with the unread count.
class _ChatButton extends StatelessWidget {
  const _ChatButton({required this.unread, required this.onPressed});
  final int unread;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: unread > 0 ? 'Lobby chat, $unread unread' : 'Lobby chat',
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
          Expanded(child: Text('Lobby chat', style: Theme.of(context).textTheme.titleLarge)),
          IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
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
          emptyText: 'No messages yet. Say hello to the lobby.',
          onSend: ref.read(liveLobbyControllerProvider.notifier).sendMessage,
        ),
      ),
    ]);
  }
}

/// Everyone in one list, no sections: my own row first, then rooms (mine
/// first, then the closest to starting), Karta tables, players ready 1v1
/// (longest waiting first), then players just browsing. Badges say what each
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
    final ready = players.where((p) => p.isReady && !inRoom(p)).toList();
    final browsing = players.where((p) => !p.isReady).toList();
    final canPlay = !state.isChallenged && state.activeChallenge == null && !state.busy && !state.isRecovering;
    final me = state.meListed;
    final mine = me != null && !inRoom(me) ? me : null;
    final rooms = state.visibleRooms;
    final tables = state.tablesHere;
    final offersRooms = state.roomSizes.isNotEmpty;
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
          canEdit: !state.busy && state.isReady,
          onEdit: onEdit,
          onPlay: () => onPlay(player),
        );

    final rows = <Widget>[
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
      for (final table in tables)
        _TableRow(table: table, enabled: !state.busy && !state.isChallenged, onJoin: () => onJoinTable(table)),
      for (final player in ready) row(player),
      for (final player in browsing) row(player),
    ];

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
          if (offersRooms)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                child: Row(children: [
                  Expanded(
                    child: Text(
                      rooms.isEmpty ? 'No 3–4 player games yet' : '${rooms.length} waiting for players',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: canCreate ? onCreateRoom : null,
                    icon: const Icon(Icons.group_add_rounded, size: 20),
                    label: const Text('3–4 players'),
                  ),
                ]),
              ),
            ),
          if (rows.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.hourglass_empty_rounded,
                title: 'No one is ready yet',
                message: offersRooms
                    ? "Tap \"I'm ready\" below for 1v1, or 3–4 players above to play in a group."
                    : state.myStake?.isKartaTable == true
                        ? "Tap \"I'm ready\" below: you sit at a table with a free seat, or open one."
                        : "Tap \"I'm ready\" below so others can play you.",
              ),
            )
          else
            SliverList.list(children: rows),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ]),
    );
  }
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
      return !p.isSelf ? first : (p.displayName == 'You' ? 'You' : '$first (you)');
    }

    final names = room.players.map(nameOf).join(', ');
    final missing = room.missing == 1 ? '1 more player to start' : '${room.missing} more players to start';
    final outlined = OutlinedButton.styleFrom(
      minimumSize: const Size(72, 40),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: AppType.ui(size: 15, weight: FontWeight.w700),
    );
    return Semantics(
      label: '${mine ? 'Your room' : 'Room'}, ${room.players.length} of ${room.seats} players, $missing, '
          '${type == null ? '' : '${type!.name}, '}'
          '${MoneyFormatter.compactEtb(room.stake.stakeAmountMinor)}, ${GoalChips.label(room.tokensToWin)}, $names',
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: palette.surfaceAlt))),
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
                if (type != null) VariantTag(variant: type!),
                GoalCrowns(goal: room.tokensToWin),
                if (showStake || mine) Text(MoneyFormatter.compactEtb(room.stake.stakeAmountMinor), style: AppType.money(size: 16, color: palette.money)),
                _SeatDots(filled: room.players.length, seats: room.seats),
                Text(missing, style: theme.textTheme.bodySmall?.copyWith(color: palette.live)),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          if (mine)
            OutlinedButton(style: outlined, onPressed: canLeave ? onLeave : null, child: const Text('Leave'))
          else
            OutlinedButton(
              style: outlined.copyWith(
                foregroundColor: WidgetStatePropertyAll(theme.colorScheme.primary),
                side: WidgetStatePropertyAll(BorderSide(color: enabled ? AppColors.gold : palette.border, width: 1.5)),
              ),
              onPressed: enabled ? onJoin : null,
              child: const Text('Join'),
            ),
        ]),
      ),
    );
  }
}

/// My own row's button: stop waiting and change my terms.
class _EditButton extends StatelessWidget {
  const _EditButton({required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(72, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('Edit'),
      );
}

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
    this.canEdit = false,
    this.onEdit,
    this.sizeBadge = false,
  });

  final LobbyPlayer player;
  final GameMode? stake;

  /// My own row: "You", and Edit (stop waiting) instead of Play and Message.
  final bool mine;
  final bool canEdit;
  final VoidCallback? onEdit;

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
      LobbyPlayerState.challenged => 'In a request',
      LobbyPlayerState.online => 'Browsing',
    };
    final Widget messageButton = mine
        ? const SizedBox.shrink()
        : IconButton(
            tooltip: 'Message ${player.displayName}',
            onPressed: () => context.push('/chats/${player.userId}', extra: player.displayName),
            icon: Icon(Icons.chat_bubble_outline_rounded, size: 20, color: theme.colorScheme.onSurfaceVariant),
          );
    // Outlined gold: the screen's one filled gold button is "I'm ready".
    // 3–4 player stakes and Karta tables fill by themselves: no 1v1 requests.
    final playButton = mine
        ? _EditButton(onPressed: canEdit ? onEdit : null)
        : player.isReady && !(stake?.isMultiplayer ?? false)
            ? OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(72, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  foregroundColor: theme.colorScheme.primary,
                  side: BorderSide(color: canPlay ? AppColors.gold : palette.border, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: AppType.ui(size: 15, weight: FontWeight.w700),
                ),
                onPressed: canPlay && !connecting ? onPlay : null,
                child: connecting
                    ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold))
                    : const Text('Play'),
              )
            : null;
    return Semantics(
      label: '${player.displayName}, ${player.isReady ? 'ready' : status}'
          '${type == null ? '' : ', ${type!.name}'}'
          '${stake == null ? '' : ', ${MoneyFormatter.compactEtb(stake!.stakeAmountMinor)}'}',
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: palette.surfaceAlt))),
        child: LayoutBuilder(builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          return Row(children: [
            PlayerAvatar(name: player.displayName, ready: player.isReady, ring: mine),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(mine && player.displayName != 'You' ? '${player.displayName} (you)' : player.displayName,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  // Another type than mine stands out: playing them switches my type.
                  if (type != null) VariantTag(variant: type!, emphasized: myType != null && type != myType),
                  // Ludo: the goal they play (first to N home).
                  if (player.tokensToWin != null) GoalCrowns(goal: player.tokensToWin!),
                  if (stake != null && (stake!.playerCount > 2 || sizeBadge)) PlayersTag(count: stake!.playerCount, table: stake!.isKartaTable),
                  if (showStake && stake != null)
                    Text(MoneyFormatter.compactEtb(stake!.stakeAmountMinor), style: AppType.money(size: 16, color: palette.money)),
                  Text(status, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                ]),
              ]),
            ),
            if (playButton != null && constraints.maxWidth < 280 * textScale)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Column(mainAxisSize: MainAxisSize.min, children: [playButton, messageButton]),
              )
            else ...[
              messageButton,
              if (playButton != null) playButton,
            ],
          ]);
        }),
      ),
    );
  }

  static String _waited(DateTime? readyAt) {
    if (readyAt == null) return 'Ready';
    final minutes = DateTime.now().toUtc().difference(readyAt.toUtc()).inMinutes;
    return minutes < 1 ? 'Ready now' : 'Ready ${minutes}m';
  }
}

//// The thumb zone.
///
/// Not ready: choose the game type (when the game has several), the table
/// size, the Ludo goal and the stake, then one gold "I'm ready" (at a 3–4
/// player stake: "Create room" or "Join room"). Ready: one status line; my own
/// row in the list has Edit. Auto-match lives in the sidebar and the ⋮ menu.
class _Composer extends ConsumerStatefulWidget {
  const _Composer({required this.state, required this.onOtherAmount});
  final LiveLobbyState state;
  final VoidCallback onOtherAmount;

  @override
  ConsumerState<_Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<_Composer> {
  /// Folded by the arrow: one line (what I picked and the gold action).
  bool _folded = false;

  static bool _waiting(LiveLobbyState state) => state.isReady || state.isChallenged;

  @override
  void didUpdateWidget(covariant _Composer old) {
    super.didUpdateWidget(old);
    // Tapping Edit opens the choices fresh.
    if (_waiting(old.state) != _waiting(widget.state)) _folded = false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final state = widget.state;
    final waiting = _waiting(state);
    return AnimatedSize(
      duration: AppMotion.sheet,
      curve: AppMotion.curve,
      alignment: Alignment.bottomCenter,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: waiting ? palette.live.withValues(alpha: 0.5) : palette.border)),
        ),
        child: SafeArea(
          top: false,
          child: waiting
              ? Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 14), child: _WaitingBar(state: state))
              : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _FoldArrow(folded: _folded, onTap: () => setState(() => _folded = !_folded)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: _ReadyChoices(state: state, onOtherAmount: widget.onOtherAmount, folded: _folded),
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
        label: folded ? 'Show the panel' : 'Hide the panel',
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
  const _ReadyChoices({required this.state, required this.onOtherAmount, this.folded = false});
  final LiveLobbyState state;
  final VoidCallback onOtherAmount;

  /// One line: what I picked, and the gold action.
  final bool folded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final controller = ref.read(liveLobbyControllerProvider.notifier);
    final prefs = ref.watch(playerPreferencesProvider);
    final preferences = ref.read(playerPreferencesProvider.notifier);
    final isLudo = state.gameCode == GameCodes.ludo;
    // 1v1 (or a Karta table): rooms are made in their own sheet.
    final stake = state.panelStake;
    final balance = ref.watch(walletControllerProvider.select((s) => s.wallet?.availableBalance));
    bool canCover(GameMode mode) => balance == null || balance >= BigInt.from(mode.stakeAmountMinor);
    final affordable = stake == null || canCover(stake);
    final locked = state.busy || state.isRecovering;
    final typed = _typed(state);

    // Catalog stakes of my type and table size, plus the custom amount I sit at.
    final stakes = [
      for (final mode in state.stakesOf(rules: typed ? state.myRules : null, players: state.panelPlayers))
        if (!mode.custom || mode.id == state.myStakeId) mode,
    ];
    final sizes = [
      for (final size in state.offeredPlayerCounts)
        if (!state.roomSizes.contains(size)) size
    ];
    final multiplayer = stake?.isMultiplayer ?? false;

    // Full width in the panel; sized to its label on the folded line.
    final ButtonStyle? actionStyle =
        folded ? FilledButton.styleFrom(minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 18)) : null;
    final Widget action = !affordable
        ? FilledButton.icon(
            style: actionStyle,
            onPressed: () => context.push('/deposit'),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add funds'),
          )
        : FilledButton(
            style: actionStyle,
            onPressed: locked || stake == null
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    controller.readyAt(stake.id, tokensToWin: isLudo ? prefs.tokensToWin : null, autoMatch: prefs.autoMatch);
                  },
            child: state.busy
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.onGold))
                : Text.rich(TextSpan(children: [
                    const TextSpan(text: "I'm ready"),
                    if (stake != null) TextSpan(text: '  ${MoneyFormatter.compactEtb(stake.stakeAmountMinor)}', style: AppType.money(size: 18)),
                  ])),
          );

    if (folded) {
      final variant = typed ? GameVariants.find(state.myRules) : null;
      return Row(children: [
        Expanded(
          child: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (variant != null) VariantTag(variant: variant),
            if (stake != null && stake.playerCount > 2) PlayersTag(count: stake.playerCount, table: stake.isKartaTable),
            if (isLudo) GoalCrowns(goal: prefs.tokensToWin),
            if (prefs.autoMatch && !multiplayer) Icon(Icons.bolt_rounded, size: 16, color: theme.colorScheme.primary, semanticLabel: 'Auto-match on'),
          ]),
        ),
        const SizedBox(width: 10),
        action,
      ]);
    }

    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (typed) ...[
        VariantPicker(
          compact: true,
          variants: state.offeredVariants,
          selected: GameVariants.find(state.myRules),
          readyCounts: {for (final variant in state.offeredVariants) variant: state.readyCountOfRules(variant.rulesVersion)},
          enabled: !locked,
          onChanged: (variant) => controller.switchRules(variant.rulesVersion),
        ),
        const SizedBox(height: 10),
      ],
      if (sizes.length > 1) ...[
        PlayerCountChips(
          counts: sizes,
          selected: state.panelPlayers,
          seats: stake?.isKartaTable ?? false,
          readyCounts: {for (final size in sizes) size: state.readyCountOfPlayers(size)},
          enabled: !locked,
          onChanged: controller.switchPlayers,
        ),
        const SizedBox(height: 10),
      ],
      if (isLudo) ...[
        GoalChips(selected: prefs.tokensToWin, enabled: !locked, onChanged: preferences.setTokensToWin),
        const SizedBox(height: 10),
      ],
      _StakeGrid(
        stakes: stakes,
        selectedId: stake?.id,
        enabled: !locked,
        canCover: canCover,
        readyAt: state.readyCountAt,
        onPick: controller.changeStake,
        onOther: onOtherAmount,
      ),
      const SizedBox(height: 10),
      action,
      if (stake != null) ...[
        const SizedBox(height: 8),
        DefaultTextStyle.merge(
          style: theme.textTheme.bodySmall,
          child: Row(children: [
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: stake.isKartaTable ? 'Each round, the winner gets ' : 'Winner gets '),
                  TextSpan(text: MoneyFormatter.compactEtb(stake.estimatedWinnerPayoutMinor), style: AppType.money(size: 15, color: palette.money)),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text('${stake.turnDurationSeconds}s per move'),
          ]),
        ),
      ],
    ]);
  }
}

/// Ready: one line saying that I'm waiting (and, at a 3–4 player stake, how
/// full my room is). Edit is on my own row in the list.
class _WaitingBar extends ConsumerWidget {
  const _WaitingBar({required this.state});
  final LiveLobbyState state;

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
        ? 'A request is open…'
        : seats != null
            ? 'Waiting for players $fill/$seats'
            : stake?.isKartaTable == true
                ? 'Looking for a table…'
                : autoMatch
                    ? 'Looking for a player…'
                    : 'Waiting for someone to play you';
    return Semantics(
      container: true,
      liveRegion: true,
      label: "You're ready. $title",
      child: Row(children: [
        const TokenHopLoader(cell: 10),
        const SizedBox(width: 14),
        Expanded(
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall?.copyWith(color: palette.live)),
        ),
        if (seats != null) ...[const SizedBox(width: 10), _SeatDots(filled: fill, seats: seats)],
        if (autoMatch && seats == null && stake?.isKartaTable != true)
          Icon(Icons.bolt_rounded, size: 18, color: theme.colorScheme.primary, semanticLabel: 'Auto-match on'),
      ]),
    );
  }
}

// A 3–4 player table filling up: one dot per seat, filled when taken.
class _SeatDots extends StatelessWidget {
  const _SeatDots({required this.filled, required this.seats});
  final int filled;
  final int seats;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      label: '$filled of $seats players ready',
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < seats; i++)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Icon(
              i < filled ? Icons.person_rounded : Icons.person_outline_rounded,
              size: 16,
              color: i < filled ? palette.live : palette.border,
            ),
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
    return Semantics(
      label: 'Table, ${table.seated} of ${table.maxSeats} seats, ${MoneyFormatter.compactEtb(table.stakeMinor)} a round, $names',
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: palette.surfaceAlt))),
        child: Row(children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: palette.surfaceAlt,
            child: Icon(Icons.table_restaurant_rounded, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(names, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                _SeatDots(filled: table.seated, seats: table.maxSeats),
                Text(MoneyFormatter.compactEtb(table.stakeMinor), style: AppType.money(size: 16, color: palette.money)),
                Text('Round ${table.round}', style: theme.textTheme.bodySmall),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(72, 40),
              foregroundColor: theme.colorScheme.primary,
              side: BorderSide(color: enabled ? AppColors.gold : palette.border, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: AppType.ui(size: 15, weight: FontWeight.w700),
            ),
            onPressed: enabled ? onJoin : null,
            child: const Text('Join'),
          ),
        ]),
      ),
    );
  }
}

/// Stakes as chips in a grid, then "Other amount". The chosen one is gold.
class _StakeGrid extends StatelessWidget {
  const _StakeGrid({
    required this.stakes,
    required this.selectedId,
    required this.enabled,
    required this.canCover,
    required this.readyAt,
    required this.onPick,
    this.onOther,
  });

  final List<GameMode> stakes;
  final String? selectedId;
  final bool enabled;
  final bool Function(GameMode stake) canCover;
  final int Function(String stakeId) readyAt;
  final ValueChanged<String> onPick;

  /// "Other amount" (custom stake); null hides it.
  final VoidCallback? onOther;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 8.0;
      final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final columns = (constraints.maxWidth / (68 * textScale)).floor().clamp(3, 6);
      final cell = (constraints.maxWidth - gap * (columns - 1)) / columns;
      final otherSpan = columns >= 4 ? 2 : columns;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final stake in stakes)
          Builder(builder: (context) {
            final selected = stake.id == selectedId;
            final covered = canCover(stake);
            final ready = readyAt(stake.id);
            final amount = _chipAmount(stake.stakeAmountMinor);
            return SizedBox(
              width: cell,
              child: Semantics(
                button: true,
                selected: selected,
                enabled: enabled && covered,
                label: '${MoneyFormatter.compactEtb(stake.stakeAmountMinor)}${ready > 0 ? ', $ready ready' : ''}'
                    '${covered ? '' : ', add funds to play'}',
                excludeSemantics: true,
                child: Material(
                  color: selected ? palette.selected : palette.surfaceAlt,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: selected ? AppColors.gold : palette.border, width: selected ? 1.5 : 1),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: enabled && covered && !selected
                        ? () {
                            HapticFeedback.selectionClick();
                            onPick(stake.id);
                          }
                        : null,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 46),
                      alignment: Alignment.center,
                      child: Stack(clipBehavior: Clip.none, children: [
                        Text(
                          amount,
                          maxLines: 1,
                          style: AppType.money(
                            size: 19,
                            color: selected
                                ? scheme.primary
                                : covered
                                    ? scheme.onSurface
                                    : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                          ),
                        ),
                        if (ready > 0) Positioned(right: -9, top: -2, child: LiveDot(size: 6, color: palette.live)),
                      ]),
                    ),
                  ),
                ),
              ),
            );
          }),
        if (onOther != null)
          SizedBox(
            width: cell * otherSpan + gap * (otherSpan - 1),
            child: Material(
              color: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: palette.border)),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: enabled ? onOther : null,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 46),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.edit_outlined, size: 16, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Other amount',
                          maxLines: 1,
                          style: AppType.ui(size: 14.5, weight: FontWeight.w600, color: scheme.onSurface),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
      ]);
    });
  }

  /// 50, 100, 1K, 2.5K, 10K: whole birr, short on a chip (ETB is implied).
  static String _chipAmount(int amountMinor) {
    final etb = amountMinor / 100;
    if (etb >= 1000) {
      final k = etb / 1000;
      return '${k == k.roundToDouble() ? k.toStringAsFixed(0) : k.toStringAsFixed(1)}K';
    }
    return etb == etb.roundToDouble() ? etb.toStringAsFixed(0) : etb.toStringAsFixed(2);
  }
}

const _customMinEtb = 5;
const _customMaxEtb = 10000;

/// Type any whole amount (5 to 10,000 ETB) up to the balance.
class _CustomStakeSheet extends ConsumerStatefulWidget {
  const _CustomStakeSheet({this.players});

  /// A room's size (its prize); null: the stake I play in the panel.
  final int? players;

  @override
  ConsumerState<_CustomStakeSheet> createState() => _CustomStakeSheetState();
}

class _CustomStakeSheetState extends ConsumerState<_CustomStakeSheet> {
  final _amount = TextEditingController();

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final balanceMinor = ref.watch(walletControllerProvider.select((s) => s.wallet?.availableBalance))?.toInt();
    final balanceEtb = balanceMinor == null ? null : balanceMinor ~/ 100;
    final lobby = ref.read(liveLobbyControllerProvider);
    final stakes = lobby.stakes;
    final feeBps = stakes.isEmpty ? 0 : stakes.first.platformFeeBps;
    // Everyone in one match puts in the stake (a Karta table round: two).
    final inMatch = widget.players ?? lobby.panelStake?.matchPlayers ?? 2;

    final etb = int.tryParse(_amount.text);
    final String? problem = switch (etb) {
      null => null,
      final value when value < _customMinEtb => 'The smallest stake is $_customMinEtb ETB.',
      final value when value > _customMaxEtb => 'The largest stake is ${MoneyFormatter.compactEtb(_customMaxEtb * 100)}.',
      final value when balanceEtb != null && value > balanceEtb => 'Your balance is ${MoneyFormatter.compactEtb(balanceMinor!)}.',
      _ => null,
    };
    final valid = etb != null && problem == null;
    final prizeMinor = valid ? etb * 100 * inMatch - (etb * 100 * inMatch * feeBps ~/ 10000) : null;

    final quick = [100, 200, 500, 1000].where((v) => balanceEtb == null || v <= balanceEtb).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Play for any amount', style: theme.textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(
        'Your stake shows in the lobby for everyone. Anyone ready at this amount can play you.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 18),
      TextField(
        controller: _amount,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
        textAlign: TextAlign.center,
        style: theme.textTheme.headlineMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        decoration: InputDecoration(
          hintText: '0',
          suffixText: 'ETB',
          errorText: problem,
          helperText: balanceMinor == null ? null : 'Balance ${MoneyFormatter.compactEtb(balanceMinor)}',
        ),
      ),
      if (quick.isNotEmpty) ...[
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (final value in quick)
            ActionChip(
              label: Text('$value ETB'),
              onPressed: () => _amount.text = '$value',
            ),
        ]),
      ],
      const SizedBox(height: 16),
      AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: prizeMinor == null ? 0 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: palette.moneyTint, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Expanded(child: Text('Winner gets', style: theme.textTheme.bodyMedium)),
            Text(
              prizeMinor == null ? '' : MoneyFormatter.compactEtb(prizeMinor),
              style: theme.textTheme.titleMedium?.copyWith(color: palette.money, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: valid ? () => Navigator.pop(context, etb * 100) : null,
        child: Text(valid ? 'Play for ${MoneyFormatter.compactEtb(etb * 100)}' : 'Enter an amount'),
      ),
      if (balanceMinor != null && balanceEtb! < _customMinEtb) ...[
        const SizedBox(height: 8),
        TextButton(onPressed: () => context.push('/deposit'), child: const Text('Add funds')),
      ],
    ]);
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

  /// An amount typed under "Other amount" (shown as one more chip).
  int? _other;

  @override
  void initState() {
    super.initState();
    final sizes = ref.read(liveLobbyControllerProvider).roomSizes;
    _size = sizes.isEmpty ? 4 : sizes.last;
    _goal = ref.read(playerPreferencesProvider).tokensToWin;
  }

  Future<void> _pickOther() async {
    final amount = await showAppSheet<int>(context, builder: (_) => _CustomStakeSheet(players: _size));
    if (amount != null && mounted) setState(() => _amount = _other = amount);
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
    // The 1v1 amounts (and an amount I typed), as this room size.
    final amounts = {for (final t in templates) t.stakeAmountMinor, if (_other != null) _other!}.toList()..sort();
    final choices = [if (template != null) for (final amount in amounts) template.asRoom(players: _size, amountMinor: amount)];
    final stake = choices.where((c) => c.stakeAmountMinor == _amount).firstOrNull ?? choices.where(canCover).firstOrNull ?? choices.firstOrNull;
    final open = stake == null ? null : lobby.roomAt(players: _size, amountMinor: stake.stakeAmountMinor, tokensToWin: _goal);
    int roomsAt(String id) {
      final amount = choices.where((c) => c.id == id).firstOrNull?.stakeAmountMinor;
      return lobby.rooms.where((room) => room.seats == _size && room.stake.stakeAmountMinor == amount).length;
    }

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(text, style: theme.textTheme.titleSmall),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Create a room', style: theme.textTheme.titleLarge),
      const SizedBox(height: 4),
      Text('It starts when $_size players are in. Nothing is paid until it starts.', style: theme.textTheme.bodySmall),
      const SizedBox(height: 18),
      if (sizes.length > 1) ...[
        label('Players'),
        PlayerCountChips(
          counts: sizes,
          selected: _size,
          readyCounts: {for (final size in sizes) size: lobby.rooms.where((room) => room.seats == size).length},
          onChanged: (size) => setState(() => _size = size),
        ),
        const SizedBox(height: 16),
      ],
      label('Goal'),
      GoalChips(selected: _goal, onChanged: (goal) => setState(() => _goal = goal)),
      const SizedBox(height: 16),
      label('Stake'),
      _StakeGrid(
        stakes: choices,
        selectedId: stake?.id,
        enabled: true,
        canCover: canCover,
        readyAt: roomsAt,
        onPick: (id) => setState(() => _amount = choices.firstWhere((c) => c.id == id).stakeAmountMinor),
        onOther: _pickOther,
      ),
      if (stake != null) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: palette.moneyTint, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Expanded(child: Text('Winner gets', style: theme.textTheme.bodyMedium)),
            Text(MoneyFormatter.compactEtb(stake.estimatedWinnerPayoutMinor), style: AppType.money(size: 18, color: palette.money)),
          ]),
        ),
      ],
      const SizedBox(height: 16),
      if (stake != null && !canCover(stake))
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(context);
            context.push('/deposit');
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add funds'),
        )
      else
        FilledButton(
          onPressed: stake == null ? null : () => Navigator.pop(context, (players: _size, amountMinor: stake.stakeAmountMinor, goal: _goal)),
          child: Text.rich(TextSpan(children: [
            TextSpan(
              text: open == null ? 'Create room' : "Join ${open.players.first.displayName.split(' ').first}'s room ${open.players.length}/${open.seats}",
            ),
            if (stake != null) TextSpan(text: '  ${MoneyFormatter.compactEtb(stake.stakeAmountMinor)}', style: AppType.money(size: 18)),
          ])),
        ),
    ]);
  }
}

/// Joining a room: its terms in full, and that the stake locks only at the start.
Future<bool?> _confirmJoinRoom(BuildContext context, LobbyRoom room, GameVariant? type) {
  final theme = Theme.of(context);
  final host = room.players.first.displayName.split(' ').first;
  return showAppSheet<bool>(
    context,
    builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text("Join $host's room?", style: theme.textTheme.titleLarge),
      const SizedBox(height: 6),
      Text(
        '${room.players.length} of ${room.seats} are in. It starts when ${room.seats} players are in; '
        'your stake is paid only then. You can leave until it starts.',
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        PlayersTag(count: room.seats),
        if (type != null) VariantTag(variant: type, emphasized: true),
        GoalCrowns(goal: room.tokensToWin, size: 16),
        Text(GoalChips.label(room.tokensToWin), style: theme.textTheme.titleSmall),
        _SeatDots(filled: room.players.length, seats: room.seats),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        StakePill(amountMinor: room.stake.stakeAmountMinor, prefix: 'Stake', large: true),
        const SizedBox(width: 8),
        StakePill(amountMinor: room.stake.estimatedWinnerPayoutMinor, prefix: 'Prize', large: true),
      ]),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: Text('Join · ${MoneyFormatter.compactEtb(room.stake.stakeAmountMinor)}'),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Not now')),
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
        Expanded(child: Text('Invite a friend', style: theme.textTheme.titleLarge)),
        CountdownRing(expiresAt: invite.expiresAt, total: invite.expiresAt.difference(invite.createdAt), size: 44),
      ]),
      const SizedBox(height: 6),
      Text(
        'Send this code to your friend. They enter it under "Got a code from a friend?" and the match starts.',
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
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (_typeOf(state, stake) case final type?) ...[VariantTag(variant: type, emphasized: true), const SizedBox(width: 8)],
          StakePill(amountMinor: stake.stakeAmountMinor, prefix: 'Stake'),
          const SizedBox(width: 8),
          StakePill(amountMinor: stake.estimatedWinnerPayoutMinor, prefix: 'Prize'),
        ]),
      ],
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: () => _copy(context, code), icon: const Icon(Icons.copy_rounded), label: const Text('Copy code')),
      const SizedBox(height: 10),
      OutlinedButton(
        onPressed: state.busy ? null : () => ref.read(liveLobbyControllerProvider.notifier).cancel(),
        child: Text(state.busy ? 'Cancelling…' : 'Cancel invite'),
      ),
    ]);
  }

  void _copy(BuildContext context, String code) {
    Clipboard.setData(ClipboardData(text: code.replaceAll('-', '')));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Code copied')));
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
    if (newType != null) 'game type',
    'stake',
    if (theirGoal != null) 'goal',
  ];
  return showAppSheet<bool>(
    context,
    builder: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
        'Play ${player.displayName} for ${MoneyFormatter.compactEtb(stake.stakeAmountMinor)}?',
        style: theme.textTheme.titleLarge,
      ),
      const SizedBox(height: 6),
      Text(
        newType != null
            ? '${player.displayName} plays ${newType.name}: ${newType.rule.toLowerCase()} '
                'You play on their terms (${what.join(', ')}).'
            : 'You play on ${player.displayName}\'s terms (${what.join(', ')}).',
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
            VariantTag(variant: myType, large: true),
            Icon(Icons.arrow_forward_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
          ],
          VariantTag(variant: newType, emphasized: true, large: true),
        ]),
        const SizedBox(height: 10),
      ],
      Row(children: [
        StakePill(amountMinor: stake.stakeAmountMinor, prefix: 'Stake', large: true),
        const SizedBox(width: 8),
        StakePill(amountMinor: stake.estimatedWinnerPayoutMinor, prefix: 'Prize', large: true),
      ]),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: Text('Play for ${MoneyFormatter.compactEtb(stake.stakeAmountMinor)}'),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Not now')),
    ]),
  );
}

Future<bool?> _confirmLeaveReady(BuildContext context) => showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave the lobby?'),
        content: const Text('Other players will no longer see you as ready.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave')),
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
          _error = error is InviteJoinException ? error.message : 'Could not join. Check your connection.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Join with a code', style: theme.textTheme.titleLarge),
      const SizedBox(height: 4),
      Text('Enter the code your friend sent. The match starts right away.', style: theme.textTheme.bodySmall),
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
        child: _busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4)) : const Text('Join match'),
      ),
    ]);
  }
}

/// Square art for a game (kept for the result screen and others).
Widget gameHeroArt(String gameCode) => GameArt(code: gameCode);
