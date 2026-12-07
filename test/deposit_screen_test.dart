import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/payments/data/payment_repository.dart';
import 'package:friends_game_app/features/payments/domain/payment.dart';
import 'package:friends_game_app/features/payments/presentation/screens/deposit_screen.dart';
import 'package:friends_game_app/features/wallet/presentation/controllers/wallet_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';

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

Future<void> _show(WidgetTester tester, List<DepositProvider> providers, {Size size = const Size(412, 900), double textScale = 1, AppLanguage language = AppLanguage.en}) async {
  AppLanguage.current = language;
  addTearDown(() => AppLanguage.current = AppLanguage.en);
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
      locale: language.locale,
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: AppL10n.delegates,
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)), child: child!),
      home: const DepositScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  for (final language in [AppLanguage.am, AppLanguage.ti, AppLanguage.om]) {
    testWidgets('${language.englishName}: both deposit steps fit a 320×640 phone', (tester) async {
      await _show(tester, [_telebirr, _cbe], size: const Size(320, 640), language: language);
      expect(tester.takeException(), isNull, reason: 'step 1');
      final l = lookupAppLocalizations(language.locale);
      expect(find.text(l.depositChooseHow), findsOneWidget);
      await tester.tap(find.text(l.channelTelebirr));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'step 2');
      expect(find.text(l.depositSendConfirm), findsOneWidget);
    });
  }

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

  testWidgets('step 2: the number with one copy icon and the name under it; no helper steps or quick amounts', (tester) async {
    await _show(tester, [_telebirr, _cbe]);
    await tester.tap(find.text('Telebirr'));
    await tester.pumpAndSettle();

    expect(find.text('Send and confirm'), findsOneWidget);
    expect(find.text('0911223344'), findsOneWidget);
    expect(find.text('Friends Chewata'), findsOneWidget);
    expect(find.text('Copy the phone number.'), findsNothing);
    expect(find.bySemanticsLabel('500 ETB'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Copy phone number'));
    await tester.pump();
    expect(_clipboard, '0911223344');
    expect(find.bySemanticsLabel('phone number copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));

    await tester.ensureVisible(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.text('Choose how you pay'), findsOneWidget);
  });

  testWidgets('telebirr SMS: paste the whole message, the app reads the number and amount', (tester) async {
    await _show(tester, [_telebirr]);
    expect(find.text('Paste SMS'), findsOneWidget);
    expect(find.text('Regular'), findsOneWidget);
    final submit = find.widgetWithText(FilledButton, 'Submit deposit');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull); // nothing read yet

    _clipboard = 'Dear Customer, You have transferred ETB 1,250.00 to Friends Chewata (2519****3344) on 03/12/2026. '
        'Your transaction number is DJA1B2C3D4. Receipt: https://transactioninfo.ethiotelecom.et/receipt/DJA1B2C3D4. Thank you for using telebirr';
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    expect(find.text('DJA1B2C3D4'), findsOneWidget);
    expect(find.text('1,250.00 ETB'), findsOneWidget);
    expect(find.text('Amount you sent (ETB)'), findsNothing); // read from the SMS
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
  });

  testWidgets('telebirr SMS without an amount asks for it; a bank message is refused; Regular has the typed fields', (tester) async {
    await _show(tester, [_telebirr]);
    await tester.enterText(find.widgetWithText(TextFormField, 'telebirr SMS'), 'DJA1B2C3D4');
    await tester.pumpAndSettle();
    expect(find.text('Amount you sent (ETB)'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'telebirr SMS'), 'Commercial Bank of Ethiopia FT26123ABC');
    await tester.pumpAndSettle();
    expect(find.textContaining('bank message'), findsOneWidget);

    await tester.tap(find.text('Regular'));
    await tester.pumpAndSettle();
    expect(find.text('Amount you sent (ETB)'), findsOneWidget);
    expect(find.text('Receipt reference'), findsOneWidget);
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
