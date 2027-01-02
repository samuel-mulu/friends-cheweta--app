/// Ethiopian Dama as sent by the server. Its two types (እግረኛ, ታንከኛ) are
/// [GameVariants.damaForward] and [GameVariants.damaClassic], each with
/// compulsory or free capture ([GameVariant.freeCapture]).
///
/// The server decides every rule; these types only describe its state. Squares
/// are 0..63 = `row * 8 + col`, row 0 being Light's back rank. The board is a
/// 64-char string: `.` empty, `l`/`L` light man/king, `d`/`D` dark man/king.
library;

import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/match/domain/turn_timing.dart';
import 'package:friends_game_app/l10n/l10n.dart';

export 'package:friends_game_app/features/match/domain/turn_timing.dart';

enum DamaColor {
  light,
  dark;

  static DamaColor parse(Object? raw) => raw?.toString().toUpperCase() == 'DARK' ? DamaColor.dark : DamaColor.light;
  DamaColor get opponent => this == DamaColor.light ? DamaColor.dark : DamaColor.light;
  String get label => this == DamaColor.light ? appL10n.damaLight : appL10n.damaDark;
}

int damaRow(int square) => square ~/ 8;
int damaCol(int square) => square % 8;

class DamaPiece {
  const DamaPiece(this.color, {this.king = false});
  final DamaColor color;
  final bool king;

  static DamaPiece? fromCell(String cell) => switch (cell) {
        'l' => const DamaPiece(DamaColor.light),
        'L' => const DamaPiece(DamaColor.light, king: true),
        'd' => const DamaPiece(DamaColor.dark),
        'D' => const DamaPiece(DamaColor.dark, king: true),
        _ => null,
      };

  String get cell => switch ((color, king)) {
        (DamaColor.light, false) => 'l',
        (DamaColor.light, true) => 'L',
        (DamaColor.dark, false) => 'd',
        (DamaColor.dark, true) => 'D',
      };

  @override
  bool operator ==(Object other) => other is DamaPiece && other.color == color && other.king == king;
  @override
  int get hashCode => Object.hash(color, king);
}

/// `path[0]` is the start square, then every landing square.
class DamaMove {
  const DamaMove({required this.path, this.captured = const []});
  final List<int> path;
  final List<int> captured;

  int get from => path.first;
  int get to => path.last;
  bool get isCapture => captured.isNotEmpty;

  /// Whether this move begins with [other] (a multi-capture going on, or the same move).
  bool startsWith(List<int> other) {
    if (other.length > path.length) return false;
    for (var i = 0; i < other.length; i++) {
      if (path[i] != other[i]) return false;
    }
    return true;
  }

  factory DamaMove.fromJson(Map<String, dynamic> json) => DamaMove(
        path: _ints(json['path']),
        captured: _ints(json['captured']),
      );

  static List<DamaMove> listFrom(Object? raw) => raw is List
      ? raw.whereType<Map>().map((m) => DamaMove.fromJson(Map<String, dynamic>.from(m))).where((m) => m.path.length >= 2).toList()
      : const [];

  @override
  bool operator ==(Object other) => other is DamaMove && _same(other.path, path) && _same(other.captured, captured);
  @override
  int get hashCode => Object.hashAll([...path, -1, ...captured]);
}

class DamaPlayer {
  const DamaPlayer({required this.userId, required this.color});
  final String userId;
  final DamaColor color;
}

/// A draw one player offered, open until [expiresAt] (this phone's clock).
class DamaDrawOffer {
  const DamaDrawOffer({required this.by, required this.version, required this.expiresAt});
  final String by;
  final int version;
  final DateTime expiresAt;

  /// How long the server keeps an offer open.
  static const open = Duration(seconds: 10);

  static DamaDrawOffer? fromJson(Object? raw) {
    if (raw is! Map || raw['by'] == null) return null;
    final now = DateTime.now();
    final end = DateTime.fromMillisecondsSinceEpoch(_int(raw['expiresAtMs']));
    // The phone's clock may be wrong: never longer than an offer lasts.
    final latest = now.add(open);
    return DamaDrawOffer(by: raw['by'].toString(), version: _int(raw['version']), expiresAt: end.isAfter(latest) ? latest : end);
  }
}

class DamaGame {
  const DamaGame({
    required this.matchId,
    required this.version,
    required this.finished,
    required this.players,
    required this.board,
    this.currentPlayerId,
    this.plyCount = 0,
    this.pliesSinceProgress = 0,
    this.drawLimit = oldDrawLimit,
    this.lastMove,
    this.winnerOrder = const [],
    this.result,
    this.finishReason,
    this.variant = GameVariants.damaClassic,
    this.claimOpen = false,
    this.drawByAgreement = false,
    this.drawOffer,
    this.drawOffers = const {},
    int? boardVersion,
  }) : boardVersion = boardVersion ?? version;

  /// Players may agree on a draw (matches from before can't).
  final bool drawByAgreement;
  final DamaDrawOffer? drawOffer;

  /// Offers each player made, and the ply of their last one.
  final Map<String, ({int count, int ply})> drawOffers;

  /// The version that last changed the turn or the board: a draw offer or its
  /// answer doesn't, so it never disturbs a move being picked.
  final int boardVersion;

  /// እግረኛ or ታንከኛ (from the match's rules version; older matches are ታንከኛ).
  final GameVariant variant;

  /// የረሳ ይበላል: the player to move still has their one claim against the last
  /// move. It never says whether something was missed.
  final bool claimOpen;

  final String matchId;
  final int version;
  final bool finished;
  final List<DamaPlayer> players;
  final String board;
  final String? currentPlayerId;
  final int plyCount;
  final int pliesSinceProgress;

  /// Moves (both players) without progress that end the game in a draw. The
  /// server lowers it as pieces go; matches from before that have none (40).
  final int drawLimit;
  static const oldDrawLimit = 40;

  final DamaMove? lastMove;
  final List<String> winnerOrder;

  /// WIN | DRAW once finished.
  final String? result;

  /// NO_PIECES | NO_MOVES | RESIGN | DRAW_RULE | DRAW_AGREED once finished.
  final String? finishReason;

  bool get isDraw => result == 'DRAW';
  String? get winnerId => winnerOrder.isEmpty ? null : winnerOrder.first;

  DamaPiece? pieceAt(int square) => square >= 0 && square < board.length ? DamaPiece.fromCell(board[square]) : null;

  DamaColor? colorOf(String? userId) {
    for (final player in players) {
      if (player.userId == userId) return player.color;
    }
    return null;
  }

  String? playerOf(DamaColor color) {
    for (final player in players) {
      if (player.color == color) return player.userId;
    }
    return null;
  }

  int countPieces(DamaColor color) {
    var count = 0;
    for (var i = 0; i < board.length; i++) {
      if (DamaPiece.fromCell(board[i])?.color == color) count++;
    }
    return count;
  }

  /// Pieces this color has taken from the opponent (12 at the start each).
  int capturedBy(DamaColor color) => 12 - countPieces(color.opponent);

  factory DamaGame.fromJson(Map<String, dynamic> json) {
    final rawLast = json['lastMove'];
    return DamaGame(
      matchId: json['matchId']?.toString() ?? '',
      version: _int(json['version']),
      finished: json['phase']?.toString() == 'FINISHED',
      players: (json['players'] as List? ?? const [])
          .whereType<Map>()
          .map((p) => DamaPlayer(userId: p['userId']?.toString() ?? '', color: DamaColor.parse(p['color'])))
          .toList(),
      board: (json['board']?.toString() ?? '').padRight(64, '.').substring(0, 64),
      currentPlayerId: _optional(json['currentPlayerId']),
      plyCount: _int(json['plyCount']),
      pliesSinceProgress: _int(json['pliesSinceProgress']),
      drawLimit: json['drawLimit'] == null ? oldDrawLimit : _int(json['drawLimit']),
      lastMove: rawLast is Map ? DamaMove.fromJson(Map<String, dynamic>.from(rawLast)) : null,
      winnerOrder: (json['winnerOrder'] as List? ?? const []).map((e) => e.toString()).toList(),
      result: _optional(json['result']),
      finishReason: _optional(json['finishReason']),
      variant: GameVariants.resolve('DAMA', _optional(json['rulesVersion']))!,
      claimOpen: json['claimOpen'] == true,
      drawByAgreement: _int(json['drawRules']) >= 2,
      drawOffer: DamaDrawOffer.fromJson(json['drawOffer']),
      drawOffers: {
        if (json['drawOffers'] case final Map offers)
          for (final MapEntry(:key, :value) in offers.entries)
            if (value is Map) key.toString(): (count: _int(value['count']), ply: _int(value['ply'])),
      },
      boardVersion: json['boardVersion'] == null ? null : _int(json['boardVersion']),
    );
  }

  DamaGame copyWith({
    int? version,
    bool? finished,
    String? board,
    String? currentPlayerId,
    bool clearCurrentPlayer = false,
    int? plyCount,
    int? pliesSinceProgress,
    int? drawLimit,
    DamaMove? lastMove,
    List<String>? winnerOrder,
    String? result,
    String? finishReason,
    bool? claimOpen,
    DamaDrawOffer? drawOffer,
    bool clearDrawOffer = false,
    Map<String, ({int count, int ply})>? drawOffers,
    bool sameBoard = false,
  }) =>
      DamaGame(
        matchId: matchId,
        version: version ?? this.version,
        finished: finished ?? this.finished,
        players: players,
        board: board ?? this.board,
        currentPlayerId: clearCurrentPlayer ? null : currentPlayerId ?? this.currentPlayerId,
        plyCount: plyCount ?? this.plyCount,
        pliesSinceProgress: pliesSinceProgress ?? this.pliesSinceProgress,
        drawLimit: drawLimit ?? this.drawLimit,
        lastMove: lastMove ?? this.lastMove,
        winnerOrder: winnerOrder ?? this.winnerOrder,
        result: result ?? this.result,
        finishReason: finishReason ?? this.finishReason,
        variant: variant,
        claimOpen: claimOpen ?? this.claimOpen,
        drawByAgreement: drawByAgreement,
        drawOffer: clearDrawOffer ? null : drawOffer ?? this.drawOffer,
        drawOffers: drawOffers ?? this.drawOffers,
        // Every other event is about the board or the turn.
        boardVersion: sameBoard || version == null ? boardVersion : version,
      );
}

/// Dama's move clock is the shared turn clock.
typedef DamaTiming = TurnTiming;

class DamaParticipant {
  const DamaParticipant({required this.userId, required this.fullName, this.color});
  final String userId;
  final String fullName;
  final DamaColor? color;

  factory DamaParticipant.fromJson(Map<String, dynamic> json) => DamaParticipant(
        userId: json['userId']?.toString() ?? '',
        fullName: json['fullName']?.toString() ?? appL10n.commonPlayer,
        color: json['color'] == null ? null : DamaColor.parse(json['color']),
      );

  /// First name, for compact seats and banners.
  String get shortName {
    final first = fullName.trim().split(RegExp(r'\s+')).first;
    return first.isEmpty ? appL10n.commonPlayer : first;
  }
}

int _int(Object? value) => value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
String? _optional(Object? value) {
  final text = value?.toString();
  return text == null || text.isEmpty ? null : text;
}

List<int> _ints(Object? raw) => raw is List ? raw.map(_int).toList() : const [];
bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
