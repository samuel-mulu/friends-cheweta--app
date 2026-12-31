import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';
import 'package:friends_game_app/core/storage/preferences_storage.dart';
import 'package:friends_game_app/l10n/gen/app_localizations.dart';
import 'package:intl/intl.dart';

/// The app's language: saved on the phone, applied everywhere at once.
/// First start follows the phone's language when the app speaks it.
class LocaleController extends Notifier<AppLanguage> {
  static const storageKey = 'app_language';

  @override
  AppLanguage build() {
    final saved = AppLanguage.fromCode(_storage?.getString(storageKey));
    return _apply(saved ?? AppLanguage.fromDevice(ui.PlatformDispatcher.instance.locales));
  }

  Future<void> set(AppLanguage language) async {
    if (language == state) {
      // Choosing the language already shown keeps it, whatever the phone is set to later.
      await _storage?.setString(storageKey, language.code);
      return;
    }
    state = _apply(language);
    // Names held outside widgets (game types, scenes, saved messages) read
    // the language when built: rebuild every screen once, keeping its state.
    WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll());
    await _storage?.setString(storageKey, language.code);
  }

  static void _rebuildAll() {
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
  }

  /// The phone's saved settings (absent in widget tests that don't provide them).
  PreferencesStorage? get _storage {
    try {
      return ref.read(preferencesStorageProvider);
    } on StateError {
      return null;
    }
  }

  AppLanguage _apply(AppLanguage language) {
    AppLanguage.current = language;
    Intl.defaultLocale = language.dateLocale;
    return language;
  }
}

final localeProvider = NotifierProvider<LocaleController, AppLanguage>(LocaleController.new);

/// The app's texts in the current language, for code without a BuildContext
/// (controllers building messages). Widgets use `context.l10n`.
final l10nProvider = Provider<AppLocalizations>((ref) => lookupAppLocalizations(ref.watch(localeProvider).locale));
