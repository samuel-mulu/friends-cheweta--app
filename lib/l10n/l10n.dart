import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:friends_game_app/core/l10n/app_language.dart';
import 'package:friends_game_app/l10n/gen/app_localizations.dart';

export 'package:friends_game_app/l10n/gen/app_localizations.dart';

final _english = lookupAppLocalizations(const Locale('en'));

/// The app's texts in the current language, for code without a BuildContext
/// (validators, error mapping, controllers). Widgets use `context.l10n`.
AppLocalizations get appL10n => lookupAppLocalizations(AppLanguage.current.locale);

/// A message the server wrote (always English): shown as-is in English,
/// dropped in the other languages so the caller shows its own words.
String? serverText(String? message) => AppLanguage.current == AppLanguage.en ? message : null;

/// A place in line in the app's language: 1st / 1ኛ / 1ይ / 1ffaa.
String ordinalOf(int n) => switch (AppLanguage.current) {
      AppLanguage.am => '$nኛ',
      AppLanguage.ti => '$nይ',
      AppLanguage.om => '${n}ffaa',
      AppLanguage.en => switch (n % 100) {
          11 || 12 || 13 => '${n}th',
          _ => switch (n % 10) { 1 => '${n}st', 2 => '${n}nd', 3 => '${n}rd', _ => '${n}th' },
        },
    };

extension AppL10nContext on BuildContext {
  /// The app's texts in the current language. Without localizations in the
  /// tree (a bare MaterialApp in tests) it falls back to English.
  AppLocalizations get l10n => Localizations.of<AppLocalizations>(this, AppLocalizations) ?? _english;
}

/// Everything MaterialApp needs for the app's four languages.
abstract final class AppL10n {
  static final supportedLocales = [for (final language in AppLanguage.values) language.locale];

  static const delegates = <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    _FallbackMaterialDelegate(),
    _FallbackCupertinoDelegate(),
  ];
}

/// Flutter has no built-in Tigrinya or Oromo texts for its own widgets (back
/// tooltips, copy/paste, date pickers): those few words come in English. The
/// app's own texts are fully translated.
const _withoutBuiltIns = {'ti', 'om'};

class _FallbackMaterialDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const _FallbackMaterialDelegate();

  @override
  bool isSupported(Locale locale) => _withoutBuiltIns.contains(locale.languageCode);

  @override
  Future<MaterialLocalizations> load(Locale locale) => GlobalMaterialLocalizations.delegate.load(const Locale('en'));

  @override
  bool shouldReload(covariant LocalizationsDelegate<MaterialLocalizations> old) => false;
}

class _FallbackCupertinoDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  const _FallbackCupertinoDelegate();

  @override
  bool isSupported(Locale locale) => _withoutBuiltIns.contains(locale.languageCode);

  @override
  Future<CupertinoLocalizations> load(Locale locale) => GlobalCupertinoLocalizations.delegate.load(const Locale('en'));

  @override
  bool shouldReload(covariant LocalizationsDelegate<CupertinoLocalizations> old) => false;
}

@visibleForTesting
AppLocalizations l10nFor(AppLanguage language) => lookupAppLocalizations(language.locale);
