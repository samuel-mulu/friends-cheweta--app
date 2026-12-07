import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_motion.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// The player's balance, always in reach: the amount opens the wallet, the
/// gold + adds funds.
class BalancePill extends ConsumerWidget {
  const BalancePill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(walletControllerProvider.select((state) => state.wallet?.availableBalance));
    final palette = AppPalette.of(context);
    final money = palette.money;
    final text = balance == null ? '—' : MoneyFormatter.compactEtb(balance.toInt());
    final label = balance == null ? context.l10n.openWallet : context.l10n.balanceOpenWallet(text);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final compact = MediaQuery.sizeOf(context).width < 360 * textScale.clamp(1, 1.5);

    return Container(
      height: 40,
      decoration: ShapeDecoration(
        color: Theme.of(context).colorScheme.surface,
        shape: StadiumBorder(side: BorderSide(color: palette.border)),
        shadows: palette.shadow,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => context.go('/wallet'),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40, minWidth: 40, maxWidth: 128),
              child: Padding(
                padding: EdgeInsets.only(left: compact ? 10 : 12, right: 6),
                child: Center(
                  widthFactor: 1,
                  child: compact
                      ? Icon(Icons.account_balance_wallet_rounded, size: 18, color: money)
                      : AnimatedSwitcher(
                          duration: AppMotion.state,
                          child: Text(
                            text,
                            key: ValueKey(text),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.money(size: 17, color: money),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
        // A 40 px target around the 30 px gold disc.
        Semantics(
          button: true,
          label: context.l10n.addFunds,
          excludeSemantics: true,
          child: Tooltip(
            message: context.l10n.addFunds,
            child: InkResponse(
              radius: 20,
              onTap: () => context.push('/deposit'),
              child: SizedBox.square(
                dimension: 40,
                child: Center(
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: palette.gold, shape: BoxShape.circle),
                    child: const Icon(Icons.add_rounded, size: 18, color: AppColors.onGold),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
