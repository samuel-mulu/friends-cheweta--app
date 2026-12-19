import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/features/home/presentation/widgets/home_game_cards.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/game_hub/presentation/controllers/game_hub_controller.dart';
import 'package:friends_game_app/features/game_hub/presentation/screens/game_lobby_screen.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_grid.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// The hub: games you can play now first, then a friend's code, then what is coming.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async {
        await Future.wait([
          ref.read(gameHubControllerProvider.notifier).load(),
          ref.read(walletControllerProvider.notifier).refresh(),
        ]);
      },
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          // Phone width even on tablets: the cards read as one column.
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Semantics(
                header: true,
                child: Text(context.l10n.playNow, style: AppType.display(size: 32, color: Theme.of(context).colorScheme.onSurface)),
              ),
              const SizedBox(height: 14),
              const HomeGameCards(),
              const SizedBox(height: 12),
              const _JoinCodeCard(),
              const SizedBox(height: 22),
              Text(context.l10n.comingSoon,
                  style: AppType.ui(size: 14, weight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 10),
              const _ComingSoonChips(),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Got a code from a friend?": one quiet row.
class _JoinCodeCard extends ConsumerWidget {
  const _JoinCodeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return AppPanel(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      radius: 18,
      onTap: () => showJoinWithCode(context, ref),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: palette.moneyTint, borderRadius: BorderRadius.circular(12)),
          child: Icon(Icons.key_rounded, size: 20, color: palette.money),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.l10n.gotCode, style: AppType.ui(size: 15, weight: FontWeight.w800, color: theme.colorScheme.onSurface)),
            Text(context.l10n.gotCodeText, style: theme.textTheme.bodySmall),
          ]),
        ),
        Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
      ]),
    );
  }
}

/// Games on the way: small quiet chips (a tap says it is coming).
class _ComingSoonChips extends StatelessWidget {
  const _ComingSoonChips();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final game in upcomingGames)
        Semantics(
          button: true,
          label: context.l10n.gameComingSoonLabel(game.name),
          excludeSemantics: true,
          child: Material(
            color: palette.surfaceAlt,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(context.l10n.gameComingSoonSnack(game.name)))),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Text(game.name, style: AppType.ui(size: 13.5, weight: FontWeight.w600, color: theme.colorScheme.onSurfaceVariant)),
              ),
            ),
          ),
        ),
    ]);
  }
}
