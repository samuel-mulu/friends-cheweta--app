import 'package:friends_game_app/features/ludo/domain/ludo_match_models.dart';

/// Ludo board timings in seconds (speeds as ×), tuned by the admin ("Ludo
/// config"). The defaults are the recommended values, the same as the
/// server's; a missing or unusable value keeps its default.
class LudoMotionConfig {
  const LudoMotionConfig({
    this.step = 0.19,
    this.settle = 0.16,
    this.dice = 0.65,
    this.home = 0.7,
    this.captureHit = 0.25,
    this.captureFlight = 0.8,
    this.turn = 0.35,
    this.extraRoll = 0.4,
    this.notice = 1.4,
    this.out = 1.8,
    this.catchUpAfter = 4,
    this.catchUpSpeed = 1.6,
    this.fastModeSpeed = 0.75,
  });

  /// One square (hop) and the landing after the last one.
  final double step;
  final double settle;
  final double dice;

  /// A token arriving home.
  final double home;

  /// Send-back: the captured token shakes ([captureHit]), then arcs home.
  final double captureHit;
  final double captureFlight;

  /// The beat before the next player, and the "+1 roll".
  final double turn;
  final double extraRoll;

  /// Messages: no move / three sixes, and a player out (skipped a capture,
  /// resigned or forfeited). Never sped up.
  final double notice;
  final double out;

  /// A backlog longer than [catchUpAfter] seconds plays [catchUpSpeed]× faster.
  final double catchUpAfter;
  final double catchUpSpeed;

  /// Share of normal time for players who turn on "Fast animations".
  final double fastModeSpeed;

  factory LudoMotionConfig.fromJson(Map<String, dynamic> json) {
    const d = LudoMotionConfig();
    double read(String key, double fallback, double min, double max) {
      final value = json[key];
      return value is num && value.isFinite && value >= min && value <= max ? value.toDouble() : fallback;
    }

    return LudoMotionConfig(
      step: read('stepSeconds', d.step, 0.08, 0.6),
      settle: read('settleSeconds', d.settle, 0, 0.6),
      dice: read('diceSeconds', d.dice, 0.3, 2),
      home: read('homeSeconds', d.home, 0.2, 2),
      captureHit: read('captureHitSeconds', d.captureHit, 0, 1),
      captureFlight: read('captureFlightSeconds', d.captureFlight, 0.2, 2),
      turn: read('turnSeconds', d.turn, 0, 1.5),
      extraRoll: read('extraRollSeconds', d.extraRoll, 0, 1.5),
      notice: read('noticeSeconds', d.notice, 0.5, 4),
      out: read('outSeconds', d.out, 0.5, 4),
      catchUpAfter: read('catchUpAfterSeconds', d.catchUpAfter, 1, 15),
      catchUpSpeed: read('catchUpSpeed', d.catchUpSpeed, 1, 3),
      fastModeSpeed: read('fastModeSpeed', d.fastModeSpeed, 0.4, 1),
    );
  }

  Map<String, dynamic> toJson() => {
        'stepSeconds': step,
        'settleSeconds': settle,
        'diceSeconds': dice,
        'homeSeconds': home,
        'captureHitSeconds': captureHit,
        'captureFlightSeconds': captureFlight,
        'turnSeconds': turn,
        'extraRollSeconds': extraRoll,
        'noticeSeconds': notice,
        'outSeconds': out,
        'catchUpAfterSeconds': catchUpAfter,
        'catchUpSpeed': catchUpSpeed,
        'fastModeSpeed': fastModeSpeed,
      };
}

/// Shared timing for board presentation, so the timeline, the token walker and
/// sounds agree on how long a move takes.
abstract final class LudoMotion {
  /// The admin's timings (recommended until the server says otherwise).
  static LudoMotionConfig config = const LudoMotionConfig();

  /// The player turned on "Fast animations" (moves play at [LudoMotionConfig.fastModeSpeed]).
  static bool fast = false;

  /// 1.0 = normal; less is faster.
  static double get speed => fast ? config.fastModeSpeed : 1.0;

  static Duration _scaled(double seconds) => Duration(milliseconds: (seconds * 1000 * speed).round());
  static Duration _exact(double seconds) => Duration(milliseconds: (seconds * 1000).round());

  static Duration get stepDuration => _scaled(config.step);
  static Duration get settle => _scaled(config.settle);
  static Duration get diceRoll => _scaled(config.dice);
  static Duration get home => _scaled(config.home);
  static Duration get captureHit => _scaled(config.captureHit);
  static Duration get captureFlight => _scaled(config.captureFlight);
  static Duration get turn => _scaled(config.turn);
  static Duration get extraRoll => _scaled(config.extraRoll);

  /// Messages stay readable: fast mode and catch-up never shorten them.
  static Duration get notice => _exact(config.notice);
  static Duration get out => _exact(config.out);

  static Duration get catchUpAfter => _exact(config.catchUpAfter);
  static double get catchUpSpeed => config.catchUpSpeed;

  /// Divide a duration by a catch-up factor (never below one frame).
  static Duration scaled(Duration duration, double factor) {
    if (factor <= 1) return duration;
    final micros = (duration.inMicroseconds / factor).round();
    return Duration(microseconds: micros < 16000 ? 16000 : micros);
  }

  /// Progress values a token visits, including where it starts. Prefers the
  /// server's path (it knows the board); otherwise leaving the yard (-1) is one
  /// hop onto the start square and a normal move visits every cell.
  static List<int> path(LudoMoveResolution move) {
    if (move.path.length >= 2) return move.path;
    final from = move.tokenBefore.progress;
    final to = move.tokenAfter.progress;
    if (from < 0) return [from, to < 0 ? from : 0];
    if (to <= from) return [from, to];
    return [for (var p = from; p <= to; p++) p];
  }

  static int steps(LudoMoveResolution move) => path(move).length - 1;

  static Duration moveDuration(LudoMoveResolution? move) {
    final count = move == null ? 1 : steps(move).clamp(1, 7);
    return stepDuration * count + settle;
  }
}
