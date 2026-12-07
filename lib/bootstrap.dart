import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:friends_game_app/app/app.dart';
import 'package:friends_game_app/core/device/screen_awake.dart';
import 'package:friends_game_app/core/storage/preferences_storage.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  ScreenAwake.start();
  final preferences = await PreferencesStorage.create();
  // Month and day names for dates (Amharic and English; see AppLanguage.dateLocale).
  await initializeDateFormatting();

  runApp(
    ProviderScope(
      overrides: [preferencesStorageProvider.overrideWithValue(preferences)],
      child: const FriendsGameApp(),
    ),
  );
}
