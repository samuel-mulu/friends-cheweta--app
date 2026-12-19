import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/auth/domain/auth_state.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/auth/presentation/screens/login_screen.dart';
import 'package:friends_game_app/l10n/l10n.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';

/// Signed out, with an optional error; records sign-in attempts.
class _SignedOut extends AuthController {
  _SignedOut([this.error]);
  final String? error;
  final logins = <String>[];

  @override
  AuthState build() => AuthState(status: AuthStatus.unauthenticated, error: error);

  @override
  Future<bool> login({required String phoneNumber, required String password}) async {
    logins.add(phoneNumber);
    return true;
  }
}

Future<_SignedOut> _show(WidgetTester tester, {Size size = const Size(412, 900), double textScale = 1, String? error, AppLanguage language = AppLanguage.en}) async {
  AppLanguage.current = language;
  addTearDown(() => AppLanguage.current = AppLanguage.en);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final auth = _SignedOut(error);
  await tester.pumpWidget(ProviderScope(
    overrides: [authControllerProvider.overrideWith(() => auth)],
    child: MaterialApp(
      theme: AppTheme.dark(),
      locale: language.locale,
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: AppL10n.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const LoginScreen(),
    ),
  ));
  await tester.pumpAndSettle();
  return auth;
}

void main() {
  for (final (size, scale) in [(const Size(320, 640), 1.3), (const Size(412, 900), 1.0), (const Size(360, 740), 1.5)]) {
    testWidgets('fits a ${size.width.toInt()}×${size.height.toInt()} phone at text ×$scale', (tester) async {
      await _show(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Create an account'), findsOneWidget);
      // The brand sits on the night band, over the form.
      expect(find.bySemanticsLabel('Friends Chewata'), findsOneWidget);
    });
  }

  for (final language in [AppLanguage.am, AppLanguage.ti, AppLanguage.om]) {
    testWidgets('${language.englishName}: sign in fits a 320×640 phone at text ×1.3', (tester) async {
      await _show(tester, size: const Size(320, 640), textScale: 1.3, language: language);
      expect(tester.takeException(), isNull);
      final l = lookupAppLocalizations(language.locale);
      expect(find.text(l.authWelcomeBack), findsOneWidget);
      expect(find.text(l.authSignIn), findsOneWidget);
      // The language button is in reach before signing in.
      expect(find.byIcon(Icons.language_rounded), findsOneWidget);
    });
  }

  testWidgets('checks the fields, then signs in; the eye shows the password', (tester) async {
    final auth = await _show(tester);
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(auth.logins, isEmpty);
    expect(find.textContaining('Phone number'), findsWidgets);

    await tester.enterText(find.widgetWithText(TextFormField, 'Phone number'), '0911234567');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'secret123');
    expect(tester.widget<EditableText>(find.descendant(of: find.widgetWithText(TextFormField, 'Password'), matching: find.byType(EditableText))).obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(tester.widget<EditableText>(find.descendant(of: find.widgetWithText(TextFormField, 'Password'), matching: find.byType(EditableText))).obscureText, isFalse);

    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(auth.logins, ['0911234567']);
  });

  testWidgets('a sign-in error shows as a clear banner', (tester) async {
    await _show(tester, error: 'Wrong phone number or password.');
    expect(find.text('Wrong phone number or password.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
  });
}
