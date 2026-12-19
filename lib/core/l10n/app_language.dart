import 'package:flutter/widgets.dart';

/// The languages the app speaks. Each one is shown in its own script in the
/// language picker, with its English name under it.
enum AppLanguage {
  en('en', 'English', 'English'),
  am('am', 'አማርኛ', 'Amharic'),
  ti('ti', 'ትግርኛ', 'Tigrinya'),
  om('om', 'Afaan Oromoo', 'Oromo');

  const AppLanguage(this.code, this.nativeName, this.englishName);

  final String code;

  /// The language's own name, in its own script.
  final String nativeName;
  final String englishName;

  Locale get locale => Locale(code);

  /// Written in Ge'ez script (needs the Ethiopic font and a little more line height).
  bool get isEthiopic => this == am || this == ti;

  /// `intl` has dates for Amharic only: Tigrinya reads Amharic month names,
  /// Oromo English ones.
  String get dateLocale => switch (this) {
        AppLanguage.am || AppLanguage.ti => 'am',
        _ => 'en',
      };

  static AppLanguage? fromCode(String? code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }

  /// First start: Amharic, unless the phone is set to Tigrinya or Oromo.
  /// (Most phones here are set to English; players switch in the menu.)
  static AppLanguage fromDevice(Iterable<Locale> deviceLocales) {
    for (final locale in deviceLocales) {
      final match = fromCode(locale.languageCode);
      if (match == AppLanguage.ti || match == AppLanguage.om) return match!;
    }
    return AppLanguage.am;
  }

  /// The language in use right now, for code without a BuildContext or
  /// provider (HTTP and socket headers). Kept in step by [LocaleController].
  static AppLanguage current = AppLanguage.en;
}
