import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/theme/app_spacing.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/core/utils/validators.dart';
import 'package:friends_game_app/core/widgets/app_button.dart';
import 'package:friends_game_app/core/widgets/app_text_field.dart';
import 'package:friends_game_app/features/payments/domain/payment.dart';
import 'package:friends_game_app/features/payments/presentation/controllers/payment_controller.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

class WithdrawalScreen extends ConsumerStatefulWidget {
  const WithdrawalScreen({super.key});

  @override
  ConsumerState<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends ConsumerState<WithdrawalScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _destination = TextEditingController();
  final _password = TextEditingController();
  String _channel = 'TELEBIRR';

  @override
  void dispose() {
    _amount.dispose();
    _destination.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final sent =
        await ref.read(paymentControllerProvider.notifier).submitWithdrawal(
              amountMinor: paymentAmountMinor(_amount.text)!,
              channel: _channel,
              destination: _destination.text,
              password: _password.text,
            );
    if (!sent || !mounted) return;
    _password.clear();
    _amount.clear();
    _destination.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.withdrawalRequested)),
    );
    context.pushReplacement('/withdrawal-history');
  }

  @override
  Widget build(BuildContext context) {
    final action = ref.watch(paymentControllerProvider);
    final wallet = ref.watch(walletControllerProvider).wallet;
    final telebirr = _channel == 'TELEBIRR';

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.withdrawTitle), actions: [
        IconButton(
            tooltip: context.l10n.withdrawalHistory,
            icon: const Icon(Icons.history_rounded),
            onPressed: () => context.push('/withdrawal-history')),
      ]),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Form(
            key: _form,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (wallet != null)
                    Text(
                        context.l10n.availableAmount(MoneyFormatter.minorToEtb(wallet.availableBalance)),
                        style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _channel,
                    decoration: InputDecoration(labelText: context.l10n.withdrawProvider),
                    items: [
                      DropdownMenuItem(value: 'TELEBIRR', child: Text(context.l10n.channelTelebirr)),
                      DropdownMenuItem(value: 'CBE', child: Text(context.l10n.channelCbe)),
                    ],
                    onChanged: action.loading
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() {
                                _channel = value;
                                _destination.clear();
                              });
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _amount,
                    label: context.l10n.withdrawAmountEtb,
                    readOnly: action.loading,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      final minor = paymentAmountMinor(value);
                      if (minor == null) {
                        return context.l10n.depositAmountInvalid;
                      }
                      if (wallet != null &&
                          BigInt.parse(minor) > wallet.availableBalance) {
                        return context.l10n.withdrawInsufficient;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _destination,
                    label: telebirr
                        ? context.l10n.withdrawTelebirrPhone
                        : context.l10n.withdrawCbeAccount,
                    readOnly: action.loading,
                    keyboardType:
                        telebirr ? TextInputType.phone : TextInputType.number,
                    validator: telebirr
                        ? Validators.phone
                        : (value) =>
                            RegExp(r'^\d{6,32}$').hasMatch(value?.trim() ?? '')
                                ? null
                                : context.l10n.withdrawCbeInvalid,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _password,
                    label: context.l10n.withdrawConfirmPassword,
                    obscureText: true,
                    readOnly: action.loading,
                    prefixIcon: Icons.lock_outline_rounded,
                    validator: Validators.password,
                  ),
                  if (action.error != null) ...[
                    const SizedBox(height: 12),
                    Text(action.error!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  AppButton(
                      label: context.l10n.withdrawRequest,
                      loading: action.loading,
                      onPressed: _submit),
                ]),
          ),
        ),
      ),
    );
  }
}
