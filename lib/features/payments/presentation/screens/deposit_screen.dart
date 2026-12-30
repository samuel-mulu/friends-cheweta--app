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
import 'package:friends_game_app/features/payments/domain/telebirr_sms.dart';
import 'package:friends_game_app/features/payments/presentation/controllers/payment_controller.dart';
import 'package:friends_game_app/features/wallet/presentation/add_funds_to_play.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Deposit in two steps: choose how you pay, then send and confirm. Step two
/// shows the number to send to (one copy icon, the receiver's name under it),
/// then, for telebirr, two ways to confirm: paste the whole SMS (the app reads
/// the transaction number and amount) or type them (Regular).
///
/// Opened for a game ([needMinor], see [depositFor]): the missing amount is
/// filled in, and the screen goes back to the game (with true) by itself once
/// the balance covers it.
class DepositScreen extends ConsumerStatefulWidget {
  const DepositScreen({super.key, this.needMinor});

  /// The balance a game needs (a stake), if a game opened this screen.
  final int? needMinor;

  @override
  ConsumerState<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends ConsumerState<DepositScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _note = TextEditingController();
  final _sms = TextEditingController();
  String? _selectedChannel;

  /// Telebirr: paste the whole SMS (default) or type amount and reference.
  bool _smsMode = true;
  TelebirrSms _parsed = TelebirrSms.parse('');
  String? _preview;
  bool _previewing = false;

  /// What a game still needs, in minor units (0: nothing, or not from a game).
  int _shortMinor = 0;

  @override
  void initState() {
    super.initState();
    final need = widget.needMinor;
    if (need == null) return;
    _shortMinor = shortfallMinor(need, ref.read(walletControllerProvider).wallet?.availableBalance);
    if (_shortMinor > 0) _amount.text = '${_shortMinor ~/ 100}';
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    _note.dispose();
    _sms.dispose();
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

  /// Telebirr's SMS way is on for this provider.
  bool _usesSms(DepositProvider provider) => provider.channel == 'TELEBIRR' && _smsMode;

  Future<void> _submit(DepositProvider provider) async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    final sms = _usesSms(provider);
    final sent = await ref.read(paymentControllerProvider.notifier).submitDeposit(
          amountMinor: sms ? (_parsed.amountMinor ?? paymentAmountMinor(_amount.text)!) : paymentAmountMinor(_amount.text)!,
          channel: provider.channel,
          reference: sms ? _parsed.reference! : _reference.text,
          note: _note.text,
        );
    if (!sent || !mounted) return;
    _amount.clear();
    _reference.clear();
    _note.clear();
    _sms.clear();
    setState(() {
      _preview = null;
      _parsed = TelebirrSms.parse('');
    });
  }

  void _choose(String? channel) => setState(() {
        _selectedChannel = channel;
        _preview = null;
      });

  void _readSms(String text) => setState(() => _parsed = TelebirrSms.parse(text));

  Future<void> _pasteSms() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
    if (!mounted) return;
    if (text == null || text.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.depositNothingToPasteSms)));
      return;
    }
    _sms.text = text;
    _readSms(text);
  }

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

    // From a game: back to it as soon as the balance covers what it needs.
    final need = widget.needMinor;
    if (need != null) {
      ref.listen(walletControllerProvider.select((s) => s.wallet?.availableBalance), (_, balance) {
        if (balance != null && balance >= BigInt.from(need) && context.canPop()) context.pop(true);
      });
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.depositTitle), actions: [
        IconButton(tooltip: context.l10n.depositHistory, icon: const Icon(Icons.history_rounded), onPressed: () => context.push('/deposit-history')),
      ]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, AppSpacing.screen),
          children: [
            if (_shortMinor > 0) ...[
              _Banner(message: context.l10n.depositToPlay(MoneyFormatter.compactEtb(_shortMinor)), icon: Icons.sports_esports_outlined, neutral: true),
              const SizedBox(height: 12),
            ],
            if (attempts.hasError)
              TextButton.icon(
                onPressed: () => ref.invalidate(activeDepositAttemptsProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(context.l10n.depositReloadPending),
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
              error: (_, __) => AppErrorView(message: context.l10n.depositProvidersUnavailable, onRetry: () => ref.invalidate(depositConfigProvider)),
              data: (available) {
                if (available.isEmpty) return _Banner(message: context.l10n.depositsUnavailable, icon: Icons.info_outline_rounded);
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
        _StepHeader(step: 2, title: context.l10n.depositSendConfirm),
        const SizedBox(height: 12),
        // The chosen provider, and the way back to the list.
        Row(children: [
          _ProviderMark(provider: provider, size: 36),
          const SizedBox(width: 10),
          Expanded(child: Text(paymentChannelLabel(provider.channel), style: theme.textTheme.titleMedium)),
          if (canChange) TextButton(onPressed: busy ? null : () => _choose(null), child: Text(context.l10n.commonChange)),
        ]),
        const SizedBox(height: 12),
        _SendToCard(provider: provider),
        if (provider.channel == 'TELEBIRR') ...[
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: true, label: Text(context.l10n.depositPasteSms), icon: const Icon(Icons.sms_outlined, size: 18)),
              ButtonSegment(value: false, label: Text(context.l10n.depositRegular), icon: const Icon(Icons.edit_outlined, size: 18)),
            ],
            selected: {_smsMode},
            onSelectionChanged: busy
                ? null
                : (value) => setState(() {
                      _smsMode = value.first;
                      _preview = null;
                    }),
          ),
        ],
        const SizedBox(height: 16),
        if (_usesSms(provider)) ..._smsFields(busy) else ..._regularFields(provider, busy),
        const SizedBox(height: 20),
        AppButton(
          label: context.l10n.depositSubmit,
          loading: loading,
          onPressed: busy || provider.account.isEmpty || (_usesSms(provider) && !_parsed.ok) ? null : () => _submit(provider),
        ),
      ]),
    );
  }

  /// Paste the whole telebirr SMS; the app shows what it read.
  List<Widget> _smsFields(bool busy) {
    final palette = AppPalette.of(context);
    final issue = _sms.text.trim().isEmpty ? null : _parsed.issue;
    return [
      AppTextField(
        controller: _sms,
        label: context.l10n.depositSmsLabel,
        hint: context.l10n.depositSmsHint,
        maxLines: 4,
        minLines: 3,
        readOnly: busy,
        onChanged: _readSms,
        validator: (_) => _parsed.ok ? null : context.l10n.depositSmsRequired,
        suffix: TextButton(onPressed: busy ? null : _pasteSms, child: Text(context.l10n.commonPaste)),
      ),
      if (issue != null) ...[
        const SizedBox(height: 10),
        _Banner(
          message: issue == TelebirrSmsIssue.otherProvider
              ? context.l10n.depositSmsBank
              : context.l10n.depositSmsNoTx,
        ),
      ],
      if (_parsed.ok) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: palette.liveTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.live.withValues(alpha: 0.5)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _ReadRow(label: context.l10n.depositTransaction, value: _parsed.reference!),
            if (_parsed.amountMinor != null) ...[
              const SizedBox(height: 6),
              _ReadRow(label: context.l10n.fieldAmount, value: MoneyFormatter.minorToEtb(BigInt.parse(_parsed.amountMinor!)), money: true),
            ],
          ]),
        ),
        if (_parsed.amountMinor == null) ...[
          const SizedBox(height: 12),
          AppTextField(
            controller: _amount,
            label: context.l10n.depositAmountSent,
            prefixIcon: Icons.payments_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            readOnly: busy,
            validator: (value) => paymentAmountMinor(value) == null ? context.l10n.depositAmountInvalid : null,
          ),
        ],
      ],
    ];
  }

  /// Type the amount and the receipt reference.
  List<Widget> _regularFields(DepositProvider provider, bool busy) => [
        AppTextField(
          onChanged: (_) => _clearPreview(),
          controller: _amount,
          label: context.l10n.depositAmountSent,
          prefixIcon: Icons.payments_outlined,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          readOnly: busy,
          validator: (value) => paymentAmountMinor(value) == null ? context.l10n.depositAmountInvalid : null,
        ),
        const SizedBox(height: 16),
        AppTextField(
          onChanged: (_) => _clearPreview(),
          controller: _reference,
          label: context.l10n.depositReceiptRef,
          hint: provider.channel == 'CBE' ? context.l10n.depositRefHintCbe : context.l10n.depositRefHintSms,
          prefixIcon: Icons.receipt_long_outlined,
          readOnly: busy,
          validator: (value) => Validators.required(value, label: context.l10n.depositReceiptRef),
          suffix: TextButton(onPressed: busy ? null : _paste, child: Text(context.l10n.commonPaste)),
        ),
        if (provider.approvalMode == 'MANUAL') ...[
          const SizedBox(height: 16),
          AppTextField(controller: _note, label: context.l10n.depositNote, readOnly: busy),
        ],
        if (provider.approvalMode == 'LOCAL') ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: busy || provider.account.isEmpty ? null : () => _previewReceipt(provider.channel),
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: Text(_previewing ? context.l10n.depositCheckingReceipt : context.l10n.depositPreviewReceipt),
            ),
          ),
        ],
        if (_preview != null) ...[
          const SizedBox(height: 4),
          _Banner(message: _preview!, icon: Icons.receipt_long_outlined, neutral: true),
        ],
      ];

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(context.l10n.depositNothingToPasteRef)));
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
        title: Text(context.l10n.depositCancelVerifyQ),
        content: Text(context.l10n.depositCancelVerifyText),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(context.l10n.depositKeepChecking)),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(context.l10n.depositCancelVerify)),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(paymentControllerProvider.notifier).updateAttempt(id, cancel: true);
    }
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
      label: context.l10n.stepOfLabel(step, title),
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (var i = 1; i <= 2; i++) ...[
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(color: i <= step ? palette.gold : palette.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            if (i == 1) const SizedBox(width: 6),
          ],
        ]),
        const SizedBox(height: 10),
        Text(context.l10n.stepOfUpper(step), style: AppType.ui(size: 12, weight: FontWeight.w700, color: theme.colorScheme.onSurfaceVariant).copyWith(letterSpacing: 1.2)),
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
      _StepHeader(step: 1, title: context.l10n.depositChooseHow),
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
                    Text(mobile ? context.l10n.depositMobileMoney : context.l10n.depositBankTransfer, style: theme.textTheme.bodySmall),
                    if (!available)
                      _Tag(label: context.l10n.commonUnavailable, color: AppColors.muted)
                    else
                      _Tag(label: manual ? context.l10n.depositTeamReview : context.l10n.depositInstantCheck, color: manual ? AppColors.muted : palette.live),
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

/// Where to send the money: the number (one copy icon) with the receiver's
/// name just under it.
class _SendToCard extends StatelessWidget {
  const _SendToCard({required this.provider});
  final DepositProvider provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    if (provider.account.isEmpty) {
      return _Banner(message: context.l10n.depositNoInstructions, icon: Icons.info_outline_rounded);
    }
    final what = provider.channel == 'TELEBIRR' ? context.l10n.depositPhoneNumber : context.l10n.depositAccountNumber;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      decoration: BoxDecoration(color: palette.surfaceAlt, borderRadius: BorderRadius.circular(18), border: Border.all(color: palette.border)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: SelectableText(
                provider.account,
                semanticsLabel: '${what[0].toUpperCase()}${what.substring(1)} ${provider.account}',
                style: AppType.money(size: 28, color: theme.colorScheme.onSurface).copyWith(letterSpacing: 1),
              ),
            ),
            if (provider.receiver.isNotEmpty)
              Text(provider.receiver, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ]),
        ),
        const SizedBox(width: 8),
        _CopyIcon(value: provider.account, what: what),
      ]),
    );
  }
}

/// One copy icon (a check for a moment once copied).
class _CopyIcon extends StatefulWidget {
  const _CopyIcon({required this.value, required this.what});
  final String value;
  final String what;

  @override
  State<_CopyIcon> createState() => _CopyIconState();
}

class _CopyIconState extends State<_CopyIcon> {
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
    final palette = AppPalette.of(context);
    final color = _copied ? palette.live : palette.money;
    return Semantics(
      button: true,
      label: _copied ? context.l10n.copiedWhat(widget.what) : context.l10n.copyWhat(widget.what),
      excludeSemantics: true,
      child: IconButton(
        onPressed: _copy,
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: BorderSide(color: color.withValues(alpha: 0.7), width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(_copied ? Icons.check_rounded : Icons.copy_rounded, size: 20, color: color),
      ),
    );
  }
}

/// "Transaction  DJA1B2C3D4" in the read-back from the SMS.
class _ReadRow extends StatelessWidget {
  const _ReadRow({required this.label, required this.value, this.money = false});
  final String label;
  final String value;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(children: [
      Text(label, style: theme.textTheme.bodySmall),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: money ? AppType.money(size: 18, color: AppPalette.of(context).money) : theme.textTheme.titleSmall,
        ),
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
          Expanded(child: Text(context.l10n.channelVerification(paymentChannelLabel(attempt.channel ?? '')), style: theme.textTheme.titleMedium)),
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
          FilledButton.tonal(onPressed: busy ? null : onCheck, child: Text(context.l10n.checkAgain)),
          TextButton(onPressed: busy ? null : onCancel, child: Text(context.l10n.depositCancelVerify)),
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
                      ? context.l10n.depositCredited
                      : context.l10n.depositSeeHistory,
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
