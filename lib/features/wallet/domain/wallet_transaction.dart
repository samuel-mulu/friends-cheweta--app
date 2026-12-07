import 'package:friends_game_app/l10n/l10n.dart';

/// Which way a wallet row moved the spendable balance.
enum MoneyFlow { inflow, outflow, neutral }

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.type,
    required this.amountMinor,
    required this.createdAt,
    this.availableDelta,
  });

  final String id;
  final String type;
  final BigInt amountMinor;
  final DateTime createdAt;

  /// Change to the available (spendable) balance, from the server's ledger.
  /// Null on older payloads.
  final BigInt? availableDelta;

  factory WalletTransaction.fromJson(Map<String, dynamic> json) => WalletTransaction(
        id: json['id'].toString(),
        type: json['type']?.toString() ?? 'UNKNOWN',
        amountMinor: BigInt.parse(json['amount']?.toString() ?? json['amountMinor']?.toString() ?? '0'),
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
        availableDelta: BigInt.tryParse(json['availableDelta']?.toString() ?? ''),
      );

  /// A stake held then spent shows once as money out (the hold), and the spend
  /// itself as neutral, so the list never looks like it was charged twice.
  MoneyFlow get flow {
    final delta = availableDelta;
    if (delta != null) {
      if (delta > BigInt.zero) return MoneyFlow.inflow;
      if (delta < BigInt.zero) return MoneyFlow.outflow;
      return MoneyFlow.neutral;
    }
    return switch (type) {
      'DEPOSIT' || 'GAME_WIN' || 'GAME_ENTRY_RELEASE' || 'WITHDRAWAL_RELEASE' || 'REFUND' => MoneyFlow.inflow,
      'GAME_ENTRY_LOCK' || 'WITHDRAWAL_LOCK' || 'WITHDRAWAL' => MoneyFlow.outflow,
      _ => MoneyFlow.neutral,
    };
  }

  /// Bookkeeping a player does not need to see: the stake held at "Match
  /// stake" being used up. It moves no available money, and listed it reads
  /// like a second charge.
  bool get isBookkeeping => type == 'GAME_ENTRY_SPEND';

  /// What a player reads in the activity list.
  String get label => switch (type) {
        'DEPOSIT' => appL10n.txDeposit,
        'WITHDRAWAL' => appL10n.txWithdrawal,
        'WITHDRAWAL_LOCK' => appL10n.txWithdrawalRequested,
        'WITHDRAWAL_RELEASE' => appL10n.txWithdrawalReturned,
        'WITHDRAWAL_PAYOUT' => appL10n.txWithdrawalPaid,
        'GAME_ENTRY_LOCK' => appL10n.txMatchStake,
        'GAME_ENTRY_RELEASE' => appL10n.txStakeReturned,
        'GAME_ENTRY_SPEND' => appL10n.txStakePlayed,
        'GAME_WIN' => appL10n.txMatchWin,
        'GAME_FEE' => appL10n.txPlatformFee,
        'REFUND' => appL10n.txRefund,
        'ADMIN_ADJUSTMENT' => appL10n.txAdjustment,
        'SIDE_STAKE_LOCK' => appL10n.txSideStake,
        'SIDE_STAKE_RELEASE' => appL10n.txSideStakeReturned,
        'SIDE_STAKE_SPEND' => appL10n.txSideStakePlayed,
        'SIDE_STAKE_WIN' => appL10n.txSideStakeWin,
        _ => _titleCase(type),
      };

  static String _titleCase(String raw) {
    final words = raw.toLowerCase().split('_').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return appL10n.txTransaction;
    return '${words.first[0].toUpperCase()}${words.first.substring(1)} ${words.skip(1).join(' ')}'.trim();
  }
}
