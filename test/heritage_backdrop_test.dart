import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:friends_game_app/core/storage/preferences_storage.dart';
import 'package:friends_game_app/core/theme/app_theme.dart';
import 'package:friends_game_app/features/match/domain/table_scene.dart';
import 'package:friends_game_app/features/match/presentation/widgets/heritage_backdrop.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The three game tables: Ludo night, Dama wood, Karta felt.
const _bases = [Color(0xFF0B1120), Color(0xFF140A05), Color(0xFF07331F)];

Future<ProviderContainer> _container(Map<String, Object> stored) async {
  SharedPreferences.setMockInitialValues(stored);
  final storage = await PreferencesStorage.create();
  return ProviderContainer(overrides: [preferencesStorageProvider.overrideWithValue(storage)]);
}

void main() {
  for (final size in const [Size(320, 640), Size(412, 900), Size(800, 1280)]) {
    testWidgets('every scene draws on every game table at ${size.width.toInt()}×${size.height.toInt()}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      for (final scene in TableScene.values) {
        for (final (i, game) in TableGame.values.indexed) {
          await tester.pumpWidget(
            Directionality(textDirection: TextDirection.ltr, child: HeritageBackdrop(scene: scene, base: _bases[i], game: game)),
          );
          expect(tester.takeException(), isNull, reason: '${scene.name} for ${game.name}');
        }
      }
    });
  }

  test('Buna by default; the choice is kept; an old or unknown value falls back to Buna', () async {
    var container = await _container({});
    expect(container.read(playerPreferencesProvider).tableScene, TableScene.buna);
    await container.read(playerPreferencesProvider.notifier).setTableScene(TableScene.gondar);
    container.dispose();

    container = await _container({'table_scene': 'gondar'});
    expect(container.read(playerPreferencesProvider).tableScene, TableScene.gondar);
    container.dispose();

    // A phone that chose a removed scene gets the default.
    for (final old in ['harar', 'no-such-scene']) {
      container = await _container({'table_scene': old});
      expect(container.read(playerPreferencesProvider).tableScene, TableScene.buna);
      container.dispose();
    }
  });

  testWidgets('the settings sheet shows every table and saves the choice', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    final container = await tester.runAsync(() => _container({}));
    addTearDown(container!.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.dark(), home: const Scaffold(body: SingleChildScrollView(child: TableSceneSheet()))),
    ));
    expect(find.bySemanticsLabel('Coffee ceremony, Default'), findsOneWidget);
    expect(find.text('Mesob basket'), findsOneWidget);
    expect(find.text('Woven border'), findsOneWidget);
    expect(find.text('Gondar'), findsOneWidget);
    expect(find.text('Lalibela'), findsOneWidget);
    expect(find.text('Axum'), findsOneWidget);
    expect(find.text('Orbit'), findsOneWidget);
    expect(find.text('Aurora'), findsOneWidget);
    expect(find.text('Reef'), findsOneWidget);
    expect(find.text('Neon'), findsOneWidget);
    expect(find.text('Relic'), findsOneWidget);
    expect(find.text('Classic'), findsOneWidget);

    await tester.tap(find.text('Mesob basket'));
    await tester.pump();
    expect(container.read(playerPreferencesProvider).tableScene, TableScene.mesob);
    expect(tester.takeException(), isNull);
  });
}
