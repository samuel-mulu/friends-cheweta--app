import 'package:flutter/material.dart';
import 'package:friends_game_app/l10n/l10n.dart';

enum LudoColor { red, green, yellow, blue }

extension LudoColorX on LudoColor {
  /// Vivid classic Ludo palette: game colors, independent of the app theme.
  Color get color => switch (this) {
        LudoColor.red => const Color(0xFFE53935),
        LudoColor.green => const Color(0xFF1FA35A),
        LudoColor.yellow => const Color(0xFFF5B800),
        LudoColor.blue => const Color(0xFF1E88E5),
      };

  /// The board and the balls: flat and bright, like the classic printed board.
  Color get boardColor => switch (this) {
        LudoColor.red => const Color(0xFFED1C24),
        LudoColor.green => const Color(0xFF00A046),
        LudoColor.yellow => const Color(0xFFFFDD15),
        LudoColor.blue => const Color(0xFF2AA9FF),
      };

  /// Darker shade for rims, pips on light faces and pressed states.
  Color get deepColor => Color.lerp(color, Colors.black, 0.28)!;

  /// Quieter variant for inactive seats.
  Color get mutedColor => Color.lerp(color, const Color(0xFF8A8A8A), 0.35)!;

  int get startIndex => switch (this) {
        LudoColor.red => 0,
        LudoColor.green => 13,
        LudoColor.yellow => 26,
        LudoColor.blue => 39,
      };

  /// "Red", "Green"…
  String get label => switch (this) {
        LudoColor.red => appL10n.colorRed,
        LudoColor.green => appL10n.colorGreen,
        LudoColor.yellow => appL10n.colorYellow,
        LudoColor.blue => appL10n.colorBlue,
      };

  /// As the server writes it: RED, GREEN, YELLOW, BLUE.
  String get wire => name.toUpperCase();

  /// The corner across the board: in 1v1 the other player always sits there.
  LudoColor get opposite => switch (this) {
        LudoColor.red => LudoColor.yellow,
        LudoColor.yellow => LudoColor.red,
        LudoColor.green => LudoColor.blue,
        LudoColor.blue => LudoColor.green,
      };
}

/// A colour from the server (RED…); null for none or anything unknown.
LudoColor? ludoColorFromWire(Object? value) {
  final text = value?.toString().toLowerCase();
  return LudoColor.values.where((color) => color.name == text).firstOrNull;
}

enum LudoDiceVisualState {
  disabled,
  waiting,
  ready,
  rolling,
  result,
}

class LudoBoardTokenView {
  const LudoBoardTokenView({
    required this.id,
    required this.color,
    required this.progress,
    required this.baseIndex,
    this.highlighted = false,
    this.pending = false,
    this.finished = false,
    this.stackIndex = 0,
    this.stackCount = 1,
    this.onTap,
  });

  final String id;
  final LudoColor color;
  final int progress;
  final int baseIndex;
  final bool highlighted;
  final bool pending;
  final bool finished;
  final int stackIndex;
  final int stackCount;
  final VoidCallback? onTap;

  bool get isSelectable => onTap != null && highlighted;
}

/// Where a legal token would land: drawn as a faint pin on the board.
class LudoGhostView {
  const LudoGhostView({required this.tokenId, required this.color, required this.toProgress, this.captures = false, this.safe = false, this.onTap});

  final String tokenId;
  final LudoColor color;
  final int toProgress;
  final bool captures;
  final bool safe;
  final VoidCallback? onTap;
}
