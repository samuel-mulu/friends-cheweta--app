import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/payments/data/payment_repository.dart';
import 'package:friends_game_app/features/payments/domain/payment.dart';
import 'package:friends_game_app/features/payments/presentation/screens/deposit_screen.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';

class _Payments implements PaymentRepository {
  _Payments(this.providers);
  final List<DepositProvider> providers;

  @override
  Future<List<DepositProvider>> depositConfig() async => providers;

  @override
  Future<List<PaymentSubmission>> activeAttempts() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Wallet extends WalletController {
  @override
  WalletViewState build() => const WalletViewState();

  @override
  Future<void> refresh() async {}
}

const _telebirr = DepositProvider(channel: 'TELEBIRR', approvalMode: 'AUTOMATIC', account: '0911223344', receiver: 'Friends Chewata');
const _cbe = DepositProvider(channel: 'CBE', approvalMode: 'MANUAL', account: '1000123456789', receiver: 'Friends Chewata PLC');
const _boa = DepositProvider(channel: 'BOA', approvalMode: 'LOCAL', account: '', receiver: '');

String? _clipboard;

Future<void> _show(WidgetTester tester, List<DepositProvider> providers, {Size size = const Size(412, 900), double textScale = 1}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  _clipboard = null;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') _clipboard = (call.arguments as Map)['text'] as String?;
    if (call.method == 'Clipboard.getData') return {'text': _clipboard};
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      paymentRepositoryProvider.overrideWithValue(_Payments(providers)),
      walletControllerProvider.overrideWith(_Wallet.new),
    ],
    child: MaterialApp(
      theme: AppTheme.dark(),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)), child: child!),
      home: const DepositScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('step 1 lists the providers; one without an account cannot be chosen', (tester) async {
    await _show(tester, [_telebirr, _cbe, _boa]);
    expect(find.text('Choose how you pay'), findsOneWidget);
    expect(find.text('Telebirr'), findsOneWidget);
    expect(find.text('Commercial Bank of Ethiopia'), findsOneWidget);
    expect(find.text('Instant check'), findsOneWidget);
    expect(find.text('Team review'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);

    await tester.tap(find.text('Bank of Abyssinia'));
    await tester.pumpAndSettle();
    expect(find.text('Choose how you pay'), findsOneWidget); // still on step 1
  });

  testWidgets('step 2: copy the number, quick amount, paste the reference; Change goes back', (tester) async {
    await _show(tester, [_telebirr, _cbe]);
    await tester.tap(find.text('Telebirr'));
    await tester.pumpAndSettle();

    expect(find.text('Send and confirm'), findsOneWidget);
    expect(find.text('0911223344'), findsOneWidget);
    expect(find.text('Copy the phone number.'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Copy phone number'));
    await tester.pump();
    expect(_clipboard, '0911223344');
    expect(find.text('Copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));

    await tester.tap(find.bySemanticsLabel('500 ETB'));
    await tester.pump();
    expect(find.widgetWithText(TextFormField, '500'), findsOneWidget);

    _clipboard = 'CHK8A1B2C3';
    await tester.ensureVisible(find.text('Paste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'CHK8A1B2C3'), findsOneWidget);

    await tester.ensureVisible(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.text('Choose how you pay'), findsOneWidget);
  });

  testWidgets('a single provider skips straight to step 2 (no Change)', (tester) async {
    await _show(tester, [_cbe]);
    expect(find.text('Send and confirm'), findsOneWidget);
    expect(find.text('Change'), findsNothing);
    expect(find.text('Copy the account number.'), findsOneWidget);
    expect(find.text('Note (optional)'), findsOneWidget); // team review: a note helps
  });

  for (final (size, scale) in [(const Size(320, 640), 1.3), (const Size(360, 740), 1.5)]) {
    testWidgets('fits ${size.width.toInt()} px at text ×$scale (both steps)', (tester) async {
      await _show(tester, [_telebirr, _cbe, _boa], size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Commercial Bank of Ethiopia'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('1000123456789'), findsOneWidget);
    });
  }
}
