import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/app/router.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';
import 'package:friends_game_app/core/l10n/locale_controller.dart';
import 'package:friends_game_app/core/storage/preferences_storage.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/core/theme/theme_controller.dart';
import 'package:friends_game_app/features/auth/domain/auth_state.dart';
import 'package:friends_game_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:friends_game_app/features/auth/presentation/screens/login_screen.dart';
import 'package:friends_game_app/features/match/domain/table_scene.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/features/welcome/presentation/controllers/setup_controller.dart';
import 'package:friends_game_app/features/welcome/presentation/screens/welcome_screen.dart';
import 'package:friends_game_app/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SignedOut extends AuthController {
  @override
  AuthState build() => const AuthState(status: AuthStatus.unauthenticated);
}

class _App extends ConsumerWidget {
  const _App();
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        locale: ref.watch(localeProvider).locale,
        supportedLocales: AppL10n.supportedLocales,
        localizationsDelegates: AppL10n.delegates,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ref.watch(themeModeProvider),
        routerConfig: ref.watch(routerProvider),
      );
}

Future<(ProviderContainer, PreferencesStorage)> _open(WidgetTester tester, Map<String, Object> saved, {Size size = const Size(390, 844)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(() => AppLanguage.current = AppLanguage.en);
  SharedPreferences.setMockInitialValues(saved);
  final storage = await PreferencesStorage.create();
  final container = ProviderContainer(overrides: [
    preferencesStorageProvider.overrideWithValue(storage),
    authControllerProvider.overrideWith(_SignedOut.new),
    splashIntroDoneProvider.overrideWith((ref) => true),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const _App()));
  await tester.pumpAndSettle();
  return (container, storage);
}

void main() {
  testWidgets('first open: choices show at once, are saved, then sign in; the next open skips it', (tester) async {
    final (container, storage) = await _open(tester, {});
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(container.read(localeProvider), AppLanguage.am);

    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(WelcomeScreen))).brightness, Brightness.dark);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mesob basket'));
    await tester.pumpAndSettle();

    // The phone's back goes one step back, not out.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Choose your look'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(container.read(playerPreferencesProvider).tableScene, TableScene.mesob);
    expect(storage.getBool(SetupController.storageKey), isTrue);
    expect(storage.getString('app_language'), 'en');
    expect(storage.getString('theme_mode'), 'dark');
  });

  testWidgets('Skip keeps the defaults', (tester) async {
    final (container, storage) = await _open(tester, {});
    await tester.tap(find.text('ዝለል'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(container.read(playerPreferencesProvider).tableScene, TableScene.buna);
    expect(storage.getString('app_language'), 'am');
  });

  testWidgets('phones that already use the app never see it', (tester) async {
    await _open(tester, {'theme_mode': 'dark'});
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('closed half-way: the setup opens again with the choices kept', (tester) async {
    await _open(tester, {SetupController.storageKey: false, 'theme_mode': 'dark', 'app_language': 'en'});
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('every step fits a small phone with large text, in every language', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final language in AppLanguage.values) {
      final (_, _) = await _open(tester, {SetupController.storageKey: false, 'app_language': language.code}, size: const Size(320, 568));
      for (var step = 0; step < 4; step++) {
        expect(tester.takeException(), isNull, reason: '${language.code} step $step');
        if (step < 3) await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox());
    }
  });
}
