import 'package:flutter/material.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';

/// Each game's own colours in its lobby (flat, no gradients): four marks for
/// the colour-coded choices (rule icons, crowns, the title dots), the colour
/// of "I'm ready", and the colour of the picked stake.
///
/// Ludo: its four token colours. Dama: wood and ink. Karta: card red and felt.
class GameAccent {
  const GameAccent._({required this.marks, required this.cta, required this.pick, required this.deep});

  /// The game's own deep colour: its home card, the lobby header and its
  /// big moments (white text on it, in light and dark).
  final Color deep;

  /// Four colours, in order (Ludo: red, green, blue, gold).
  final List<Color> marks;

  /// "I'm ready": filled with this, white text.
  final Color cta;

  /// The picked stake: tinted with this, outlined in it.
  final Color pick;

  static const red = Color(0xFFD9383A);
  static const green = Color(0xFF1D8F52);
  static const blue = Color(0xFF1E6FD9);
  static const gold = Color(0xFFE5A93C);

  static const ludo = GameAccent._(marks: [red, green, blue, gold], cta: Color(0xFF11693A), pick: blue, deep: Color(0xFF16264F));
  static const dama = GameAccent._(
    marks: [Color(0xFF9A6233), Color(0xFF3B302A), Color(0xFFB3362F), gold],
    cta: Color(0xFF5C3A1E),
    pick: Color(0xFF9A6233),
    deep: Color(0xFF4A2C14),
  );
  static const karta = GameAccent._(
    marks: [Color(0xFFC62828), Color(0xFF2B2B2B), green, gold],
    cta: Color(0xFF0F5A36),
    pick: Color(0xFFC62828),
    deep: Color(0xFF0E3B2A),
  );

  static GameAccent of(String? gameCode) => switch (gameCode) {
        GameCodes.dama => dama,
        GameCodes.karta => karta,
        _ => ludo,
      };

  /// [color] as a soft flat fill on this theme's surface.
  static Color tint(BuildContext context, Color color) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Color.alphaBlend(color.withValues(alpha: dark ? 0.18 : 0.12), Theme.of(context).colorScheme.surface);
  }

  /// Text and icons on [tint] of [color]: deeper on light, lighter on dark.
  static Color ink(BuildContext context, Color color) =>
      Theme.of(context).brightness == Brightness.dark ? Color.lerp(color, Colors.white, 0.45)! : Color.lerp(color, Colors.black, 0.3)!;
}

/// The game's four dots in a little square (next to the lobby title).
class GameDots extends StatelessWidget {
  const GameDots({super.key, required this.accent, this.dot = 6});
  final GameAccent accent;
  final double dot;

  @override
  Widget build(BuildContext context) {
    Widget d(Color c) => Container(width: dot, height: dot, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
    final gap = dot / 3;
    return ExcludeSemantics(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [d(accent.marks[0]), SizedBox(width: gap), d(accent.marks[1])]),
        SizedBox(height: gap),
        Row(mainAxisSize: MainAxisSize.min, children: [d(accent.marks[2]), SizedBox(width: gap), d(accent.marks[3])]),
      ]),
    );
  }
}

/// A big game mark: four tinted squares with a dot each, an icon in the middle
/// (the lobby's "no one is ready yet").
class GameMarkTile extends StatelessWidget {
  const GameMarkTile({super.key, required this.accent, this.icon = Icons.hourglass_empty_rounded, this.size = 80});
  final GameAccent accent;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final border = Theme.of(context).colorScheme.outlineVariant;
    final card = Theme.of(context).brightness == Brightness.dark ? scheme.surfaceContainerHigh : scheme.surface;
    Widget quarter(Color c) => Expanded(
          child: Container(
            margin: const EdgeInsets.all(2),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: GameAccent.tint(context, c), borderRadius: BorderRadius.circular(8)),
            child: Container(width: size * 0.15, height: size * 0.15, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          ),
        );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: border)),
            child: Column(children: [
              Expanded(child: Row(children: [quarter(accent.marks[0]), quarter(accent.marks[1])])),
              Expanded(child: Row(children: [quarter(accent.marks[2]), quarter(accent.marks[3])])),
            ]),
          ),
          Container(
            width: size * 0.45,
            height: size * 0.45,
            decoration: BoxDecoration(color: card, shape: BoxShape.circle, border: Border.all(color: border)),
            child: Icon(icon, size: size * 0.25, color: scheme.onSurface),
          ),
        ]),
      ),
    );
  }
}
