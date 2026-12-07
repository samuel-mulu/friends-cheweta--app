import 'package:friends_game_app/l10n/l10n.dart';

/// A game type a stake can be, as players know it. The server keys every
/// rule off the stake's rules version; this only names and explains it.
///
/// Add a game's types here and the lobby (type cards, badges, stake lists),
/// practice, requests and match screens pick them up.
class GameVariant {
  const GameVariant({
    required this.gameCode,
    required this.rulesVersion,
    this.isDefault = false,
  });

  /// LUDO, DAMA, …
  final String gameCode;

  /// The server rules version of stakes of this type.
  final String rulesVersion;

  /// The name players know it by (in Amharic: the type's own name).
  String get name => _texts(appL10n).name;

  /// Short description under the name.
  String get hint => _texts(appL10n).hint;

  /// What differs, in a sentence (rules sheets, requests).
  String get rule => _texts(appL10n).rule;

  ({String name, String hint, String rule}) _texts(AppLocalizations l) => switch (rulesVersion) {
        'DAMA_ET_FORWARD_V1' => (name: l.variantDamaForwardName, hint: l.variantDamaForwardHint, rule: l.variantDamaForwardRule),
        'DAMA_ET_V1' => (name: l.variantDamaClassicName, hint: l.variantDamaClassicHint, rule: l.variantDamaClassicRule),
        'LUDO_NO_CAPTURE_V1' => (name: l.variantLudoNoCaptureName, hint: l.variantLudoNoCaptureHint, rule: l.variantLudoNoCaptureRule),
        'LUDO_MISSED_CAPTURE_V1' => (name: l.variantLudoMissedName, hint: l.variantLudoMissedHint, rule: l.variantLudoMissedRule),
        'KARTA_LATLAT_V1' => (name: l.variantKartaClassicName, hint: l.variantKartaClassicHint, rule: l.variantKartaClassicRule),
        'KARTA_TABLE_V1' => (name: l.variantKartaTableName, hint: l.variantKartaTableHint, rule: l.variantKartaTableRule),
        _ => (name: l.variantLudoClassicName, hint: l.variantLudoClassicHint, rule: l.variantLudoClassicRule),
      };

  /// The classic type: what older stakes and matches are, and the first-time choice.
  final bool isDefault;

  @override
  bool operator ==(Object other) => other is GameVariant && other.rulesVersion == rulesVersion;

  @override
  int get hashCode => rulesVersion.hashCode;

  @override
  String toString() => 'GameVariant($rulesVersion)';
}

abstract final class GameVariants {
  // Dama: only how men capture differs; kings are the same.
  static const damaForward = GameVariant(
    gameCode: 'DAMA',
    rulesVersion: 'DAMA_ET_FORWARD_V1',
  );
  static const damaClassic = GameVariant(
    gameCode: 'DAMA',
    rulesVersion: 'DAMA_ET_V1',
    isDefault: true,
  );

  // Ludo: what happens when a token lands on an opponent.
  static const ludoClassic = GameVariant(
    gameCode: 'LUDO',
    rulesVersion: 'LUDO_CLASSIC_V3',
    isDefault: true,
  );
  static const ludoNoCapture = GameVariant(
    gameCode: 'LUDO',
    rulesVersion: 'LUDO_NO_CAPTURE_V1',
  );
  static const ludoMissedCapture = GameVariant(
    gameCode: 'LUDO',
    rulesVersion: 'LUDO_MISSED_CAPTURE_V1',
  );

  // Karta: a 1v1 match, or a queue table where the round winner keeps dealing.
  static const kartaClassic = GameVariant(
    gameCode: 'KARTA',
    rulesVersion: 'KARTA_LATLAT_V1',
    isDefault: true,
  );
  static const kartaTable = GameVariant(
    gameCode: 'KARTA',
    rulesVersion: 'KARTA_TABLE_V1',
  );

  static const _byGame = <String, List<GameVariant>>{
    'DAMA': [damaForward, damaClassic],
    'LUDO': [ludoClassic, ludoNoCapture, ludoMissedCapture],
    'KARTA': [kartaClassic, kartaTable],
  };

  /// A game's types in the order players see them (empty: the game has none).
  static List<GameVariant> of(String gameCode) => _byGame[gameCode] ?? const [];

  /// The type of a rules version; null for a version that isn't a named type.
  static GameVariant? find(String? rulesVersion) {
    if (rulesVersion == null) return null;
    for (final variants in _byGame.values) {
      for (final variant in variants) {
        if (variant.rulesVersion == rulesVersion) return variant;
      }
    }
    return null;
  }

  /// The classic type of [gameCode] (null when the game has no types).
  static GameVariant? defaultOf(String gameCode) {
    for (final variant in of(gameCode)) {
      if (variant.isDefault) return variant;
    }
    return null;
  }

  /// [find], else the game's classic type (older matches and stakes).
  static GameVariant? resolve(String gameCode, String? rulesVersion) {
    final found = find(rulesVersion);
    return found != null && found.gameCode == gameCode ? found : defaultOf(gameCode);
  }
}
