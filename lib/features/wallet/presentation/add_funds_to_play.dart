import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// The deposit screen for a game that needs [needMinor] in the balance: the
/// missing amount is filled in, and the screen comes back (with true) by
/// itself once the balance covers it.
String depositFor(int needMinor) => '/deposit?need=$needMinor';

/// Whole birr still missing to have [needMinor] (rounded up); 0 when covered.
int shortfallMinor(int needMinor, BigInt? balance) {
  final short = needMinor - (balance ?? BigInt.zero).toInt();
  return short <= 0 ? 0 : (short + 99) ~/ 100 * 100;
}

/// Not enough to play for [stakeMinor]: say how much is missing and offer to
/// deposit it. True once the balance covers the stake (already, or after the
/// deposit), so the caller can go on and pick it.
Future<bool> addFundsToPlay(BuildContext context, WidgetRef ref, int stakeMinor) async {
  final balance = ref.read(walletControllerProvider).wallet?.availableBalance;
  final short = shortfallMinor(stakeMinor, balance);
  if (short == 0) return true;
  final go = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.account_balance_wallet_outlined),
      title: Text(context.l10n.fundsShortTitle),
      content: Text(context.l10n.fundsShortText(
        MoneyFormatter.compactEtb(short),
        MoneyFormatter.compactEtb(stakeMinor),
        MoneyFormatter.compactEtb((balance ?? BigInt.zero).toInt()),
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.commonCancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.l10n.fundsDepositAmount(MoneyFormatter.compactEtb(short)))),
      ],
    ),
  );
  if (go != true || !context.mounted) return false;
  return await context.push<bool>(depositFor(stakeMinor)) == true;
}
