import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';
import 'package:friends_game_app/core/l10n/language_sheet.dart';
import 'package:friends_game_app/core/l10n/locale_controller.dart';
import 'package:friends_game_app/core/storage/preferences_storage.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _arb(String lang) => jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

Set<String> _placeholders(String text) =>
    RegExp(r'\{([A-Za-z_]\w*)\s*[,}]').allMatches(text).map((m) => m.group(1)!).toSet();

Future<ProviderContainer> _container() async {
  final storage = await PreferencesStorage.create();
  return ProviderContainer(overrides: [preferencesStorageProvider.overrideWithValue(storage)]);
}

/// A small app wired like the real one: MaterialApp follows the language.
class _App extends ConsumerWidget {
  const _App();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
        locale: ref.watch(localeProvider).locale,
        supportedLocales: AppL10n.supportedLocales,
        localizationsDelegates: AppL10n.delegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(children: [
              Text(context.l10n.navWallet),
              Text(GameVariants.damaClassic.name),
              const BackButton(), // a Material widget with its own built-in text
              TextButton(onPressed: () => showLanguageSheet(context), child: const Text('open')),
            ]),
          ),
        ),
      );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.current = AppLanguage.en;
  });
  tearDown(() => AppLanguage.current = AppLanguage.en);

  group('translations', () {
    final en = _arb('en');
    final keys = en.keys.where((k) => !k.startsWith('@')).toSet();

    for (final lang in ['am', 'ti', 'om']) {
      test('$lang has every key, nothing extra, and the same placeholders', () {
        final arb = _arb(lang);
        final theirs = arb.keys.where((k) => !k.startsWith('@') && !k.startsWith('@@')).toSet();
        expect(theirs.difference(keys), isEmpty, reason: 'extra keys');
        expect(keys.difference(theirs), isEmpty, reason: 'missing keys');
        for (final key in keys) {
          final value = arb[key] as String;
          expect(value.trim(), isNotEmpty, reason: '$lang.$key is empty');
          expect(_placeholders(value), _placeholders(en[key] as String), reason: '$lang.$key placeholders');
        }
      });
    }

    test('Amharic and Tigrinya are written in Ge\'ez, Oromo in Latin script', () {
      final ethiopic = RegExp('[ሀ-፿]');
      expect(ethiopic.hasMatch(_arb('am')['navWallet'] as String), isTrue);
      expect(ethiopic.hasMatch(_arb('ti')['navWallet'] as String), isTrue);
      expect(ethiopic.hasMatch(_arb('om')['navWallet'] as String), isFalse);
    });
  });

  group('language setting', () {
    test('first start is Amharic, unless the phone is set to Tigrinya or Oromo', () {
      expect(AppLanguage.fromDevice(const [Locale('ti', 'ER'), Locale('en')]), AppLanguage.ti);
      expect(AppLanguage.fromDevice(const [Locale('fr'), Locale('om')]), AppLanguage.om);
      expect(AppLanguage.fromDevice(const [Locale('en', 'US')]), AppLanguage.am);
      expect(AppLanguage.fromDevice(const [Locale('fr')]), AppLanguage.am);
    });

    test('a choice is saved and comes back on the next start', () async {
      final first = await _container();
      await first.read(localeProvider.notifier).set(AppLanguage.am);
      expect(AppLanguage.current, AppLanguage.am);
      expect(first.read(l10nProvider).navWallet, 'ቦርሳ');
      first.dispose();

      final restarted = await _container();
      addTearDown(restarted.dispose);
      expect(restarted.read(localeProvider), AppLanguage.am);
    });

    test('dates: Tigrinya reads Amharic month names, Oromo English', () {
      expect(AppLanguage.ti.dateLocale, 'am');
      expect(AppLanguage.om.dateLocale, 'en');
    });

    test('ordinals in each language', () {
      expect(ordinalOf(1), '1st');
      expect(ordinalOf(12), '12th');
      expect(ordinalOf(23), '23rd');
      AppLanguage.current = AppLanguage.am;
      expect(ordinalOf(2), '2ኛ');
      AppLanguage.current = AppLanguage.om;
      expect(ordinalOf(2), '2ffaa');
    });

    test('server texts (English) show only in English', () {
      expect(serverText('Insufficient balance'), 'Insufficient balance');
      AppLanguage.current = AppLanguage.ti;
      expect(serverText('Insufficient balance'), isNull);
    });
  });

  testWidgets('switching from the language sheet changes the live screen at once, in every language', (tester) async {
    final container = await _container();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const _App()));
    await tester.pumpAndSettle();
    // First start (an English phone): Amharic.
    expect(find.text('ቦርሳ'), findsOneWidget);
    expect(find.text('ታንከኛ'), findsOneWidget);

    for (final (language, wallet, damaType) in [
      (AppLanguage.am, 'ቦርሳ', 'ታንከኛ'),
      (AppLanguage.ti, 'ቦርሳ', 'ታንከኛ'),
      (AppLanguage.om, 'Waalleetii', 'Kan kallattii hundaa'),
      (AppLanguage.en, 'Wallet', 'All-way captures'),
    ]) {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(language.nativeName));
      await tester.pumpAndSettle();
      expect(container.read(localeProvider), language);
      expect(find.text(wallet), findsOneWidget, reason: language.code);
      // A name held outside widgets (game types) refreshes too.
      expect(find.text(damaType), findsOneWidget, reason: language.code);
      expect(tester.takeException(), isNull, reason: 'Material texts load for ${language.code}');
    }
  });

  testWidgets('the sheet lists each language in its own script', (tester) async {
    final container = await _container();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const _App()));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    for (final language in AppLanguage.values) {
      expect(find.text(language.nativeName), findsOneWidget);
    }
    expect(find.text('Amharic'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
  });
}
