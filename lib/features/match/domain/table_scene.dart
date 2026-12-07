import 'package:friends_game_app/l10n/gen/app_localizations.dart';

/// What the game table shows around the board: the game's own pieces woven
/// into Ethiopian everyday culture (drawn in the app), a bundled picture, or
/// the classic dice pattern.
enum TableScene {
  buna('Buna', 'ቡና', 'The coffee ceremony: jebena and sini cups'),
  mesob('Mesob', 'መሶብ', 'The woven mesob basket and plates'),
  tilet('Tilet', 'ጥለት', 'The woven border of Ethiopian cloth'),
  gondar('Gondar', 'ጎንደር', 'Fasil Ghebbi under a full moon', 'assets/tables/gondar.png'),
  lalibela('Lalibela', 'ላሊበላ', 'Bete Giyorgis by lantern light', 'assets/tables/lalibela.jpg'),
  axum('Axum', 'አክሱም', 'The stelae under a clear night', 'assets/tables/axum.jpg'),
  orbit('Orbit', '', 'A ringed planet over a still lake', 'assets/tables/orbit.jpg'),
  aurora('Aurora', '', 'Green light over a frozen lake', 'assets/tables/aurora.jpg'),
  reef('Reef', '', 'A glowing sea under a quiet sky', 'assets/tables/reef.jpg'),
  neon('Neon', '', 'A wet street under a razor of light', 'assets/tables/neon.jpg'),
  relic('Relic', '', 'A prize burning on a dark altar', 'assets/tables/relic.jpg'),
  classic('Classic', '', 'A faint dice pattern');

  const TableScene(this.title, this.amharic, this.caption, [this.asset]);
  final String title;
  final String amharic;
  final String caption;

  /// A picture kept in the app. Null for the scenes drawn in code.
  final String? asset;

  static const fallback = TableScene.buna;

  /// The scene's name in the app's language.
  String nameIn(AppLocalizations l10n) => switch (this) {
        TableScene.buna => l10n.sceneBuna,
        TableScene.mesob => l10n.sceneMesob,
        TableScene.tilet => l10n.sceneTilet,
        TableScene.gondar => l10n.sceneGondar,
        TableScene.lalibela => l10n.sceneLalibela,
        TableScene.axum => l10n.sceneAxum,
        TableScene.orbit => l10n.sceneOrbit,
        TableScene.aurora => l10n.sceneAurora,
        TableScene.reef => l10n.sceneReef,
        TableScene.neon => l10n.sceneNeon,
        TableScene.relic => l10n.sceneRelic,
        TableScene.classic => l10n.sceneClassic,
      };

  /// A stored name back to a scene (anything unknown, including the old
  /// monument scenes: the default).
  static TableScene fromName(String? name) => values.where((scene) => scene.name == name).firstOrNull ?? fallback;
}

/// Whose pieces the scene shows (each game keeps its own look).
enum TableGame { ludo, dama, karta }
