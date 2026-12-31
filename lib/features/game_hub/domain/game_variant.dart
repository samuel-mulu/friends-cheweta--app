import 'package:friends_game_app/l10n/l10n.dart';

/// Dama's capture rule, chosen beside the type.
enum CaptureRule {
  /// Compulsory, and the most.
  must,

  /// Optional, and it may stop after any jump.
  free,

  /// Free, but a missed capture can cost the piece that forgot (የረሳ ይበላል).
  claim,
}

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
    this.baseRules,
    this.claims = false,
  });

  /// LUDO, DAMA, …
  final String gameCode;

  /// The server rules version of stakes of this type.
  final String rulesVersion;

  /// Dama with free capture (መብላት በምርጫ): the rules version of the same type
  /// with compulsory capture. Null for every other type.
  final String? baseRules;

  /// Free capture where the opponent may claim a piece that missed one.
  final bool claims;

  CaptureRule get captureRule => claims ? CaptureRule.claim : (freeCapture ? CaptureRule.free : CaptureRule.must);

  /// Capturing is optional ([claims] or not) and may stop after any jump.
  bool get freeCapture => baseRules != null;

  /// Dama only: players also choose a [CaptureRule].
  bool get hasCaptureChoice => gameCode == 'DAMA';

  /// The type itself, with compulsory capture (this one when it already is).
  GameVariant get type => freeCapture ? GameVariants.find(baseRules)! : this;

  /// The same type with capture rule [rule] (games without the choice: this one).
  GameVariant withCapture(CaptureRule rule) => rule == CaptureRule.must ? type : GameVariants.captureOf(type, rule) ?? this;

  /// The type's own name (in Amharic: the one players know it by).
  String get typeName => _texts(appL10n).name;

  /// [typeName], and the capture rule when it isn't the compulsory one.
  String get name => freeCapture ? '$typeName · ${claims ? appL10n.captureClaim : appL10n.captureFree}' : typeName;

  /// Short description under the name.
  String get hint => _texts(appL10n).hint;

  /// What the type changes, in a sentence.
  String get typeRule => _texts(appL10n).rule;

  /// [typeRule] and, in Dama, whether capturing is compulsory (requests).
  String get rule => switch ((hasCaptureChoice, freeCapture)) {
        (false, _) => typeRule,
        (_, true) => '$typeRule ${claims ? appL10n.captureClaimRule : appL10n.captureFreeRule}',
        _ => '$typeRule ${appL10n.damaCaptureCompulsory}',
      };

  ({String name, String hint, String rule}) _texts(AppLocalizations l) => switch (baseRules ?? rulesVersion) {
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

  // The same two with free capture: a second choice, not listed as types.
  static const damaForwardFree = GameVariant(
    gameCode: 'DAMA',
    rulesVersion: 'DAMA_ET_FORWARD_FREE_V1',
    baseRules: 'DAMA_ET_FORWARD_V1',
  );
  static const damaClassicFree = GameVariant(
    gameCode: 'DAMA',
    rulesVersion: 'DAMA_ET_FREE_V1',
    baseRules: 'DAMA_ET_V1',
  );
  static const damaForwardClaim = GameVariant(
    gameCode: 'DAMA',
    rulesVersion: 'DAMA_ET_FORWARD_CLAIM_V1',
    baseRules: 'DAMA_ET_FORWARD_V1',
    claims: true,
  );
  static const damaClassicClaim = GameVariant(
    gameCode: 'DAMA',
    rulesVersion: 'DAMA_ET_CLAIM_V1',
    baseRules: 'DAMA_ET_V1',
    claims: true,
  );
  static const _freeCapture = [damaForwardFree, damaClassicFree, damaForwardClaim, damaClassicClaim];

  /// [type] with free capture or claims; null for a type without that choice.
  static GameVariant? captureOf(GameVariant type, CaptureRule rule) {
    for (final variant in _freeCapture) {
      if (variant.baseRules == type.rulesVersion && variant.captureRule == rule) return variant;
    }
    return null;
  }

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
    for (final variants in [..._byGame.values, _freeCapture]) {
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
