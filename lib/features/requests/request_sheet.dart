import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/app/router.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_accent.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/variant_picker.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/game_hub/domain/game_mode.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/game_hub/presentation/controllers/game_hub_controller.dart';
import 'package:friends_game_app/features/live_lobby/domain/lobby_challenge.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/goal_picker.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_color_picker.dart';
import 'package:friends_game_app/features/match/presentation/widgets/crown_icon.dart';
import 'package:friends_game_app/features/requests/request_center.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Shows the open game request as a card in the middle of whatever screen is
/// up, and opens the match once a request is accepted. Sits once above the
/// app's navigator.
class RequestSheetHost extends ConsumerStatefulWidget {
  const RequestSheetHost({super.key, required this.child, this.blocked = false});
  final Widget child;
  final bool blocked;

  @override
  ConsumerState<RequestSheetHost> createState() => _RequestSheetHostState();
}

class _RequestSheetHostState extends ConsumerState<RequestSheetHost> {
  String? _shownId;
  DialogRoute<void>? _requestRoute;

  BuildContext? get _navigatorContext => ref.read(routerProvider).routerDelegate.navigatorKey.currentContext;

  String get _location => ref.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

  void _onChange(RequestCenterState? previous, RequestCenterState next) {
    if (widget.blocked) return;
    final request = next.request;
    if (request != null && request.id != _shownId) _show(request);
    if (request == null && _shownId != null) _close();

    final open = next.openMatch;
    if (open != null) {
      final code = open.gameCode ?? _gameCodeOf(previous?.request) ?? GameCodes.ludo;
      final target = GameRoutes.match(code, open.matchId);
      if (_location != target) ref.read(routerProvider).go(target);
      HapticFeedback.mediumImpact();
    }
    final notice = next.notice;
    final context = _navigatorContext;
    if (notice != null && context != null) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(notice)));
    }
    if (open != null || notice != null) ref.read(requestCenterProvider.notifier).consumed();
  }

  String? _gameCodeOf(LobbyChallenge? request) =>
      request == null ? null : _stakeOf(ref, request.gameModeId)?.gameCode;

  void _show(LobbyChallenge request) {
    // A rematch for the match on screen is answered on the result screen itself.
    if (request.isRematch && request.sourceMatchId != null && _location.endsWith('/result/${request.sourceMatchId}')) return;
    final context = _navigatorContext;
    if (context == null) return;
    if (_shownId != null) _close();
    _shownId = request.id;
    if (request.opponentId == ref.read(authControllerProvider).user?.id) HapticFeedback.heavyImpact();
    final navigator = Navigator.of(context, rootNavigator: true);
    // A card in the middle: Accept and Decline sit inside it, clear of the
    // phone's navigation bar.
    final route = DialogRoute<void>(
      context: navigator.context,
      barrierDismissible: false,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: _RequestSheet(),
          ),
        ),
      ),
    );
    _requestRoute = route;
    navigator.push(route).whenComplete(() {
      if (_requestRoute == route) {
        _requestRoute = null;
        _shownId = null;
      }
    });
  }

  void _close() {
    final route = _requestRoute;
    _shownId = null;
    _requestRoute = null;
    if (route?.isActive == true) route!.navigator?.removeRoute(route);
  }

  @override
  void didUpdateWidget(covariant RequestSheetHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.blocked == widget.blocked) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.blocked) {
        _close();
      } else {
        _onChange(null, ref.read(requestCenterProvider));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(requestCenterProvider, _onChange);
    return widget.child;
  }
}

GameMode? _stakeOf(WidgetRef ref, String stakeId) {
  for (final modes in ref.read(gameHubControllerProvider).modesByGame.values) {
    for (final mode in modes) {
      if (mode.id == stakeId) return mode;
    }
  }
  return null;
}

class _RequestSheet extends ConsumerWidget {
  const _RequestSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(requestCenterProvider);
    final center = ref.read(requestCenterProvider.notifier);
    final request = state.request;
    if (request == null) return const SizedBox(height: 120);

    final me = ref.watch(authControllerProvider.select((auth) => auth.user?.id));
    final incoming = state.isIncomingFor(me);
    final group = request.isGroup;
    final other = group
        ? request.nameOf(request.challengerId)
        : (request.opponentId == me ? request.challengerName : request.opponentName) ?? context.l10n.commonPlayer;
    final stake = _stakeOf(ref, request.gameModeId);
    final game = GameRoutes.displayName(stake?.gameCode ?? GameCodes.ludo);
    final theme = Theme.of(context);
    final total = request.expiresAt.difference(request.createdAt);

    final waiting = request.waitingFor;
    final title = incoming
        ? (request.isRematch ? context.l10n.reqWantsRematch(other) : context.l10n.reqWantsToPlay(other))
        : group
            ? context.l10n.reqYoureIn
            : context.l10n.reqWaitingFor(other);
    final subtitle = group
        ? (incoming
            ? context.l10n.reqGroupIncoming
            : context.l10n.rematchWaitingMore(waiting))
        : incoming
            ? context.l10n.reqAcceptToStart
            : context.l10n.reqTheyHaveMoment;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 4),
      Center(
        child: Stack(alignment: Alignment.center, children: [
          CountdownRing(expiresAt: request.expiresAt, total: total, size: 92),
          PlayerAvatar(name: other, size: 70),
        ]),
      ),
      const SizedBox(height: 16),
      Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(subtitle, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
      const SizedBox(height: 20),
      _Terms(
        game: game,
        stake: stake,
        tokensToWin: stake?.gameCode == GameCodes.ludo ? request.tokensToWin : null,
        color: request.colorOf(me),
      ),
      if (state.error != null) ...[
        const SizedBox(height: 12),
        Text(state.error!, textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error)),
      ],
      const SizedBox(height: 20),
      if (incoming)
        Row(children: [
          Expanded(
            child: OutlinedButton(onPressed: state.busy ? null : center.decline, child: Text(context.l10n.commonDecline)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FilledButton(
              onPressed: state.busy ? null : center.accept,
              child: state.busy
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
                  : Text(context.l10n.acceptAndPlay),
            ),
          ),
        ])
      else if (group && request.challengerId != me)
        // I said yes to a 3–4 player rematch: I can still back out (ends it for all).
        OutlinedButton(onPressed: state.busy ? null : center.decline, child: Text(context.l10n.backOut))
      else
        OutlinedButton(
          onPressed: state.busy ? null : center.cancel,
          child: Text(state.busy ? context.l10n.cancelling : context.l10n.cancelRequest),
        ),
    ]);
  }
}

/// What the match is played for: game, stake, prize and (Ludo) goal.
class _Terms extends StatelessWidget {
  const _Terms({required this.game, required this.stake, this.tokensToWin, this.color});
  final String game;
  final GameMode? stake;
  final int? tokensToWin;

  /// My Ludo colour in the match (a rematch: one corner on from the last).
  final LudoColor? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    Widget row(String label, Widget value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
            value,
          ]),
        );
    final bold = theme.textTheme.titleSmall;
    // A stake of a named type (Dama እግረኛ, Ludo መመለስ የሌለበት…): say what differs.
    final type = GameVariants.find(stake?.rulesVersion);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(children: [
        row(context.l10n.reqGame, Text(game, style: bold)),
        if (type != null) ...[
          row(context.l10n.reqType, VariantTag(variant: type, emphasized: true, large: true)),
          if (type.hasCaptureChoice) row(context.l10n.captureRuleLabel, CaptureTag(free: type.freeCapture, large: true)),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Align(alignment: Alignment.centerRight, child: Text(type.rule, textAlign: TextAlign.end, style: theme.textTheme.bodySmall)),
          ),
        ],
        if (stake != null) ...[
          row(context.l10n.reqYourStake, Text(MoneyFormatter.compactEtb(stake!.stakeAmountMinor), style: AppType.money(size: 19, color: theme.colorScheme.onSurface))),
          row(
            context.l10n.winnerGetsLabel,
            Text(MoneyFormatter.compactEtb(stake!.winnerGetsMinor(tokensToWin)), style: AppType.money(size: 21, color: palette.money)),
          ),
        ],
        if (tokensToWin != null)
          row(
            context.l10n.roomGoal,
            Row(mainAxisSize: MainAxisSize.min, children: [
              CrownRow(count: tokensToWin!, size: 16),
              const SizedBox(width: 6),
              Text(goalLabel(tokensToWin!), style: bold),
            ]),
          ),
        if (color != null)
          row(
            context.l10n.colorYouPlay,
            Row(mainAxisSize: MainAxisSize.min, children: [
              LudoColorDot(color: color!, size: 22),
              const SizedBox(width: 8),
              Text(color!.label, style: AppType.ui(size: 17, weight: FontWeight.w800, color: GameAccent.ink(context, color!.color))),
            ]),
          ),
      ]),
    );
  }
}
