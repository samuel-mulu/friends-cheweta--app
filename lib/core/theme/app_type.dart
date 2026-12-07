import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typefaces: one family. Sofia Sans for reading (real weights), Sofia Sans
/// Condensed for titles, money and stakes (even figures, the scoreboard
/// voice), Noto Sans Ethiopic for Amharic.
abstract final class AppType {
  static const _figures = [FontFeature.tabularFigures()];

  /// Ge'ez script (Amharic, Tigrinya) in any text style: the Latin faces
  /// have no Ethiopic letters, so every style falls back to Noto Sans Ethiopic.
  static final List<String> ethiopicFallback = [GoogleFonts.notoSansEthiopic().fontFamily!];

  /// Body and UI text.
  static TextStyle ui({double size = 14, FontWeight weight = FontWeight.w400, Color? color, double? height}) =>
      GoogleFonts.sofiaSans(fontSize: size, fontWeight: weight, color: color, height: height == null ? null : height / size)
          .copyWith(fontFamilyFallback: ethiopicFallback);

  /// Titles and big labels (condensed, bold).
  static TextStyle display({double size = 24, FontWeight weight = FontWeight.w800, Color? color, double? height}) =>
      GoogleFonts.sofiaSansCondensed(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height == null ? 1.1 : height / size,
        letterSpacing: -0.2,
      ).copyWith(fontFamilyFallback: ethiopicFallback);

  /// Amounts: condensed with even figures so numbers don't jump.
  static TextStyle money({double size = 18, FontWeight weight = FontWeight.w800, Color? color}) =>
      display(size: size, weight: weight, color: color).copyWith(fontFeatures: _figures, letterSpacing: 0.2);

  /// Names that may be in Ge'ez script (game types, the brand): Noto Sans
  /// Ethiopic for Ethiopic letters, Sofia Sans for Latin ones.
  static TextStyle amharic({double size = 14, FontWeight weight = FontWeight.w700, Color? color}) =>
      GoogleFonts.sofiaSans(fontSize: size, fontWeight: weight, color: color, height: 1.25).copyWith(fontFamilyFallback: ethiopicFallback);
}
