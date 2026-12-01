import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/errors/app_failure.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_spacing.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/core/utils/validators.dart';
import 'package:friends_game_app/core/widgets/app_button.dart';
import 'package:friends_game_app/core/widgets/app_error_view.dart';
import 'package:friends_game_app/core/widgets/app_text_field.dart';
import 'package:friends_game_app/features/payments/data/payment_repository.dart';
import 'package:friends_game_app/features/payments/domain/payment.dart';
import 'package:friends_game_app/features/payments/presentation/controllers/payment_controller.dart';

/// Deposit in two steps: choose how you pay, then send and confirm. Step two
/// puts everything to copy first (the number to send to, the receiver), then
/// the amount and the receipt reference (with Paste), then one gold action.
class DepositScreen extends ConsumerStatefulWidget {
  const DepositScreen({super.key});

  @override
  ConsumerState<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends ConsumerState<DepositScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _note = TextEditingController();
  String? _selectedChannel;
  String? _preview;
  bool _previewing = false;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _previewReceipt(String channel) async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _previewing = true;
      _preview = null;
    });
    try {
      final preview = await ref.read(paymentRepositoryProvider).preview(channel, _reference.text, paymentAmountMinor(_amount.text)!);
      if (mounted) setState(() => _preview = preview);
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _preview = failure.message);
    } finally {
      if (mounted) setState(() => _previewing = false);
    }
  }

  Future<void> _submit(String channel) async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    final sent = await ref.read(paymentControllerProvider.notifier).submitDeposit(
          amountMinor: paymentAmountMinor(_amount.text)!,
          channel: channel,
          reference: _reference.text,
          note: _note.text,
        );
    if (!sent || !mounted) return;
    _amount.clear();
    _reference.clear();
    _note.clear();
    setState(() => _preview = null);
  }

  void _choose(String? channel) => setState(() {
        _selectedChannel = channel;
        _preview = null;
      });

  @override
  Widget build(BuildContext context) {
    final providers = ref.watch(depositConfigProvider);
    final attempts = ref.watch(activeDepositAttemptsProvider);
    final state = ref.watch(paymentControllerProvider);
    final latest = state.submission;
    final pending = {
      for (final attempt in attempts.valueOrNull ?? <PaymentSubmission>[])
        if (attempt.canCheck) attempt.id: attempt,
      if (latest != null && latest.canCheck) latest.id: latest,
    };
    if (latest != null && !latest.canCheck) pending.remove(latest.id);

    return Scaffold(
      appBar: AppBar(title: const Text('Deposit'), actions: [
        IconButton(tooltip: 'Deposit history', icon: const Icon(Icons.history_rounded), onPressed: () => context.push('/deposit-history')),
      ]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, AppSpacing.screen),
          children: [
            if (attempts.hasError)
              TextButton.icon(
                onPressed: () => ref.invalidate(activeDepositAttemptsProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reload pending verification'),
              ),
            for (final attempt in pending.values) ...[
              _AttemptCard(
                attempt: attempt,
                busy: state.loading,
                onCheck: () => ref.read(paymentControllerProvider.notifier).updateAttempt(attempt.id, cancel: false),
                onCancel: () => _cancelAttempt(attempt.id),
              ),
              const SizedBox(height: 12),
            ],
            if (latest != null && !latest.canCheck) ...[
              _ResultCard(submission: latest),
              const SizedBox(height: 12),
            ],
            if (state.error != null) ...[
              _Banner(message: state.error!),
              const SizedBox(height: 12),
            ],
            providers.when(
              loading: () => const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator())),
              error: (_, __) => AppErrorView(message: 'Deposit providers are unavailable.', onRetry: () => ref.invalidate(depositConfigProvider)),
              data: (available) {
                if (available.isEmpty) return const _Banner(message: 'Deposits are temporarily unavailable.', icon: Icons.info_outline_rounded);
                // One provider: nothing to choose.
                final chosen = available.length == 1 ? available.first : available.where((p) => p.channel == _selectedChannel).firstOrNull;
                if (chosen == null) {
                  return _ProviderPicker(providers: available, onPick: (p) => _choose(p.channel));
                }
                return _depositForm(chosen, canChange: available.length > 1, loading: state.loading);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _depositForm(DepositProvider provider, {required bool canChange, required bool loading}) {
    final busy = loading || _previewing;
    final theme = Theme.of(context);
    return Form(
      key: _form,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _StepHeader(step: 2, title: 'Send and confirm'),
        const SizedBox(height: 12),
        // The chosen provider, and the way back to the list.
        Row(children: [
          _ProviderMark(provider: provider, size: 36),
          const SizedBox(width: 10),
          Expanded(child: Text(paymentChannelLabel(provider.channel), style: theme.textTheme.titleMedium)),
          if (canChange) TextButton(onPressed: busy ? null : () => _choose(null), child: const Text('Change')),
        ]),
        const SizedBox(height: 12),
        _SendToCard(provider: provider),
        const SizedBox(height: 18),
        AppTextField(
          onChanged: (_) => _clearPreview(),
          controller: _amount,
          label: 'Amount you sent (ETB)',
          prefixIcon: Icons.payments_outlined,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          readOnly: busy,
          validator: (value) => paymentAmountMinor(value) == null ? 'Enter a positive amount with up to two decimals.' : null,
        ),
        const SizedBox(height: 10),
        // Quick amounts: four equal tiles on one line (ETB is in the label).
        Row(children: [
          for (final (index, etb) in const [100, 200, 500, 1000].indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(
              child: _AmountTile(
                etb: etb,
                onTap: busy
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        _amount.text = '$etb';
                        _clearPreview();
                      },
              ),
            ),
          ],
        ]),
        const SizedBox(height: 16),
        AppTextField(
          onChanged: (_) => _clearPreview(),
          controller: _reference,
          label: 'Receipt reference',
          hint: provider.channel == 'CBE' ? 'Reference or CBE receipt link' : 'Transaction ID from the SMS',
          prefixIcon: Icons.receipt_long_outlined,
          readOnly: busy,
          validator: (value) => Validators.required(value, label: 'Receipt reference'),
          suffix: TextButton(onPressed: busy ? null : _paste, child: const Text('Paste')),
        ),
        if (provider.approvalMode == 'MANUAL') ...[
          const SizedBox(height: 16),
          AppTextField(controller: _note, label: 'Note (optional)', readOnly: busy),
        ],
        if (provider.approvalMode == 'LOCAL') ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: busy || provider.account.isEmpty ? null : () => _previewReceipt(provider.channel),
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: Text(_previewing ? 'Checking receipt…' : 'Preview receipt'),
            ),
          ),
        ],
        if (_preview != null) ...[
          const SizedBox(height: 4),
          _Banner(message: _preview!, icon: Icons.receipt_long_outlined, neutral: true),
        ],
        const SizedBox(height: 20),
        AppButton(
          label: 'Submit deposit',
          loading: loading,
          onPressed: busy || provider.account.isEmpty ? null : () => _submit(provider.channel),
        ),
        const SizedBox(height: 10),
        Text(
          provider.approvalMode == 'MANUAL'
              ? 'Our team checks the receipt, then credits your wallet.'
              : 'We check the receipt with ${paymentChannelLabel(provider.channel)}, then credit your wallet.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ]),
    );
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Nothing to paste. Copy the reference from the SMS first.')));
      }
      return;
    }
    _reference.text = text;
    _clearPreview();
  }

  void _clearPreview() {
    if (_preview != null) setState(() => _preview = null);
  }

  Future<void> _cancelAttempt(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel verification?'),
        content: const Text('You can submit the receipt again after cancellation.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Keep checking')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Cancel verification')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(paymentControllerProvider.notifier).updateAttempt(id, cancel: true);
    }
  }
}

/// One quick amount.
class _AmountTile extends StatelessWidget {
  const _AmountTile({required this.etb, required this.onTap});
  final int etb;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      label: '$etb ETB',
      excludeSemantics: true,
      child: Material(
        color: palette.surfaceAlt,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: palette.border)),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 42,
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(MoneyFormatter.compactEtb(etb * 100).replaceAll(' ETB', ''), style: AppType.money(size: 17, color: Theme.of(context).colorScheme.onSurface)),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Step 1 of 2 · Choose how you pay", with a two-part progress line.
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.title});
  final int step;
  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      label: 'Step $step of 2, $title',
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (var i = 1; i <= 2; i++) ...[
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(color: i <= step ? AppColors.gold : palette.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            if (i == 1) const SizedBox(width: 6),
          ],
        ]),
        const SizedBox(height: 10),
        Text('STEP $step OF 2', style: AppType.ui(size: 12, weight: FontWeight.w700, color: theme.colorScheme.onSurfaceVariant).copyWith(letterSpacing: 1.2)),
        const SizedBox(height: 2),
        Text(title, style: AppType.display(size: 24, color: theme.colorScheme.onSurface)),
      ]),
    );
  }
}

/// Step 1: one tile per provider.
class _ProviderPicker extends StatelessWidget {
  const _ProviderPicker({required this.providers, required this.onPick});
  final List<DepositProvider> providers;
  final ValueChanged<DepositProvider> onPick;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const _StepHeader(step: 1, title: 'Choose how you pay'),
      const SizedBox(height: 14),
      for (final provider in providers) ...[
        _ProviderTile(provider: provider, onTap: provider.account.isEmpty ? null : () => onPick(provider)),
        const SizedBox(height: 10),
      ],
    ]);
  }
}

class _ProviderTile extends StatelessWidget {
  const _ProviderTile({required this.provider, required this.onTap});
  final DepositProvider provider;

  /// Null: the provider has no account to send to right now.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final mobile = provider.channel == 'TELEBIRR';
    final manual = provider.approvalMode == 'MANUAL';
    final available = onTap != null;
    return Opacity(
      opacity: available ? 1 : 0.5,
      child: Material(
        color: palette.surfaceAlt,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: palette.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              _ProviderMark(provider: provider),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(paymentChannelLabel(provider.channel), style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text(mobile ? 'Mobile money' : 'Bank transfer', style: theme.textTheme.bodySmall),
                    if (!available)
                      const _Tag(label: 'Unavailable', color: AppColors.muted)
                    else
                      _Tag(label: manual ? 'Team review' : 'Instant check', color: manual ? AppColors.muted : palette.live),
                  ]),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A provider's flat round mark: its short name on the raised table colour.
class _ProviderMark extends StatelessWidget {
  const _ProviderMark({required this.provider, this.size = 44});
  final DepositProvider provider;
  final double size;

  static String short(String channel) => switch (channel) {
        'TELEBIRR' => 'tb',
        'CBE' => 'CBE',
        'AWASH' => 'AW',
        'BOA' => 'BoA',
        _ => channel.characters.take(3).toString(),
      };

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: palette.background, shape: BoxShape.circle, border: Border.all(color: palette.money.withValues(alpha: 0.6))),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Text(short(provider.channel), style: AppType.display(size: size * 0.36, color: palette.money)),
          ),
        ),
      ),
    );
  }
}

/// Where to send the money, ready to copy, and the three steps.
class _SendToCard extends StatelessWidget {
  const _SendToCard({required this.provider});
  final DepositProvider provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    if (provider.account.isEmpty) {
      return const _Banner(message: 'Settlement instructions are unavailable for this provider.', icon: Icons.info_outline_rounded);
    }
    final mobile = provider.channel == 'TELEBIRR';
    final app = mobile ? 'your Telebirr app' : 'your ${paymentChannelLabel(provider.channel)} app or branch';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: palette.surfaceAlt, borderRadius: BorderRadius.circular(18), border: Border.all(color: palette.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('SEND MONEY TO', style: AppType.ui(size: 12, weight: FontWeight.w700, color: theme.colorScheme.onSurfaceVariant).copyWith(letterSpacing: 1.2)),
        const SizedBox(height: 8),
        _CopyRow(
          label: mobile ? 'Phone number' : 'Account number',
          value: provider.account,
          big: true,
        ),
        if (provider.receiver.isNotEmpty) ...[
          Divider(height: 22, color: palette.border),
          _CopyRow(label: 'Receiver name', value: provider.receiver),
        ],
        const SizedBox(height: 14),
        _Steps(steps: [
          'Copy the ${mobile ? 'phone' : 'account'} number.',
          'Send the amount in $app.',
          'Paste the receipt reference below.',
        ]),
      ]),
    );
  }
}

/// A value with its own Copy button (turns into "Copied" for a moment).
class _CopyRow extends StatefulWidget {
  const _CopyRow({required this.label, required this.value, this.big = false});
  final String label;
  final String value;
  final bool big;

  @override
  State<_CopyRow> createState() => _CopyRowState();
}

class _CopyRowState extends State<_CopyRow> {
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    setState(() => _copied = true);
    _reset?.cancel();
    _reset = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 2),
          SelectableText(
            widget.value,
            style: widget.big
                ? AppType.money(size: 26, color: theme.colorScheme.onSurface).copyWith(letterSpacing: 1)
                : theme.textTheme.titleMedium,
          ),
        ]),
      ),
      const SizedBox(width: 10),
      OutlinedButton.icon(
        onPressed: _copy,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          foregroundColor: _copied ? palette.live : palette.money,
          side: BorderSide(color: _copied ? palette.live : palette.money, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(_copied ? Icons.check_rounded : Icons.copy_rounded, size: 18),
        label: Text(_copied ? 'Copied' : 'Copy', semanticsLabel: _copied ? '${widget.label} copied' : 'Copy ${widget.label.toLowerCase()}'),
      ),
    ]);
  }
}

/// 1 · 2 · 3: what to do, in order.
class _Steps extends StatelessWidget {
  const _Steps({required this.steps});
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gold = AppPalette.of(context).money;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (index, step) in steps.indexed)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: gold.withValues(alpha: 0.16), shape: BoxShape.circle),
              child: Text('${index + 1}', style: AppType.ui(size: 12, weight: FontWeight.w700, color: gold)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Padding(padding: const EdgeInsets.only(top: 2), child: Text(step, style: theme.textTheme.bodyMedium))),
          ]),
        ),
    ]);
  }
}

/// A receipt the provider is still checking: amount, reference, and actions.
class _AttemptCard extends StatelessWidget {
  const _AttemptCard({required this.attempt, required this.busy, required this.onCheck, required this.onCancel});
  final PaymentSubmission attempt;
  final bool busy;
  final VoidCallback onCheck;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final amount = BigInt.tryParse(attempt.amountMinor ?? '');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.money.withValues(alpha: 0.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.hourglass_top_rounded, size: 20, color: palette.money),
          const SizedBox(width: 10),
          Expanded(child: Text('${paymentChannelLabel(attempt.channel ?? '')} verification', style: theme.textTheme.titleMedium)),
          if (amount != null) Text(MoneyFormatter.minorToEtb(amount), style: AppType.money(size: 18, color: palette.money)),
        ]),
        if (attempt.reference != null) ...[
          const SizedBox(height: 6),
          Text(attempt.reference!, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 6),
        Text(depositIssueLabel(attempt.verificationCode), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          FilledButton.tonal(onPressed: busy ? null : onCheck, child: const Text('Check again')),
          TextButton(onPressed: busy ? null : onCancel, child: const Text('Cancel verification')),
        ]),
      ]),
    );
  }
}

/// The last deposit's outcome (credited, rejected…).
class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.submission});
  final PaymentSubmission submission;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final ok = submission.status == PaymentStatus.approved;
    final color = ok ? palette.live : AppColors.dangerSoft;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(ok ? Icons.check_circle_rounded : Icons.info_outline_rounded, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(submission.statusLabel(withdrawal: false), style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              submission.verificationCode != null
                  ? depositIssueLabel(submission.verificationCode)
                  : ok
                      ? 'Your wallet has been credited.'
                      : 'See deposit history for details.',
              style: theme.textTheme.bodyMedium,
            ),
          ]),
        ),
      ]),
    );
  }
}

/// A short message in a tinted strip (red for errors, neutral otherwise).
class _Banner extends StatelessWidget {
  const _Banner({required this.message, this.icon = Icons.error_outline_rounded, this.neutral = false});
  final String message;
  final IconData icon;
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = neutral || icon != Icons.error_outline_rounded ? Theme.of(context).colorScheme.onSurfaceVariant : AppColors.dangerSoft;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: neutral || icon != Icons.error_outline_rounded ? palette.surfaceAlt : AppColors.danger.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: neutral || icon != Icons.error_outline_rounded ? palette.border : AppColors.danger.withValues(alpha: 0.45)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: AppType.ui(size: 14, weight: FontWeight.w600, color: color))),
        ]),
      ),
    );
  }
}

/// A small outlined label (e.g. "Instant check").
class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: color.withValues(alpha: 0.7))),
        child: Text(label, style: AppType.ui(size: 11.5, weight: FontWeight.w700, color: color)),
      );
}
