import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';

/// Rooms players make themselves (3–4 player Ludo): the sizes each game
/// offers. The admin only makes 1v1 stakes; a room's stake is made from them.
const roomSizesByGame = <String, List<int>>{'LUDO': [3, 4]};

class GameMode {
  const GameMode({
    required this.id,
    required this.gameId,
    required this.code,
    required this.name,
    required this.playerCount,
    required this.stakeAmountMinor,
    required this.platformFeeBps,
    required this.turnDurationSeconds,
    required this.rulesVersion,
    required this.enabled,
    this.gameCode = 'LUDO',
    this.custom = false,
    this.goalFeeBps = const [],
  });

  final String id;
  final String gameId;
  final String code;
  final String name;
  final int playerCount;
  final int stakeAmountMinor;
  final int platformFeeBps;
  final int turnDurationSeconds;
  final String rulesVersion;
  final bool enabled;

  /// Backend game code (LUDO, DAMA). Set by the repository from the request.
  final String gameCode;

  /// An amount a player chose in the lobby (not a catalog stake).
  final bool custom;

  /// Ludo: the fee per goal 1–4 home (basis points); empty = [platformFeeBps]
  /// whatever the goal. Each match keeps the fee it starts with.
  final List<int> goalFeeBps;

  /// The fee of a match at [goal] (Ludo; absent = 4, like the server).
  int feeBpsFor([int? goal]) {
    final g = goal ?? 4;
    return goalFeeBps.length == 4 && g >= 1 && g <= 4 ? goalFeeBps[g - 1] : platformFeeBps;
  }

  /// What the winner gets at [goal]: the pot less that fee (rounded down, like the server).
  int winnerGetsMinor([int? goal]) => totalPotMinor - (totalPotMinor * feeBpsFor(goal)) ~/ 10000;

  GameMode withGameCode(String code) => GameMode(
        id: id,
        gameId: gameId,
        code: this.code,
        name: name,
        playerCount: playerCount,
        stakeAmountMinor: stakeAmountMinor,
        platformFeeBps: platformFeeBps,
        turnDurationSeconds: turnDurationSeconds,
        rulesVersion: rulesVersion,
        enabled: enabled,
        gameCode: code,
        custom: custom,
        goalFeeBps: goalFeeBps,
      );

  /// This stake as a room of [players] at [amountMinor] (preview: what a room
  /// made from this 1v1 stake costs and pays).
  GameMode asRoom({required int players, required int amountMinor}) => GameMode(
        id: 'room-$players-$amountMinor',
        gameId: gameId,
        code: code,
        name: name,
        playerCount: players,
        stakeAmountMinor: amountMinor,
        platformFeeBps: platformFeeBps,
        turnDurationSeconds: turnDurationSeconds,
        rulesVersion: rulesVersion,
        enabled: enabled,
        gameCode: gameCode,
        custom: true,
        goalFeeBps: goalFeeBps,
      );

  /// Players in one match.
  int get matchPlayers => playerCount;

  /// A 3–4 player match that fills by itself from ready players (Ludo).
  bool get isAutoTable => playerCount > 2;

  /// Where several play (a 3–4 player Ludo room): no 1v1 requests.
  bool get isMultiplayer => isAutoTable;

  int get totalPotMinor => stakeAmountMinor * matchPlayers;

  int get estimatedFeeMinor => (totalPotMinor * feeBpsFor()) ~/ 10000;

  /// The winner's share at the default goal (4); see [winnerGetsMinor] for another goal.
  int get estimatedWinnerPayoutMinor => totalPotMinor - estimatedFeeMinor;

  Map<String, dynamic> toJson() => {
        'id': id,
        'gameId': gameId,
        'code': code,
        'name': name,
        'playerCount': playerCount,
        'stakeAmountMinor': stakeAmountMinor,
        'platformFeeBps': platformFeeBps,
        'turnDurationSeconds': turnDurationSeconds,
        'rulesVersion': rulesVersion,
        'enabled': enabled,
        'gameCode': gameCode,
        'custom': custom,
        'goalFeeBps': goalFeeBps,
      };

  factory GameMode.fromJson(Map<String, dynamic> json) {
    return GameMode(
      id: json['id']?.toString() ?? '',
      gameId: json['gameId']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      playerCount: _asInt(json['playerCount']),
      stakeAmountMinor: _asInt(json['stakeAmountMinor']),
      platformFeeBps: _asInt(json['platformFeeBps']),
      turnDurationSeconds: _asInt(json['turnDurationSeconds']),
      rulesVersion: json['rulesVersion']?.toString() ?? '',
      enabled: json['enabled'] != false,
      gameCode: gameCodeOfMatch(json) ?? json['gameCode']?.toString() ?? 'LUDO',
      custom: json['custom'] == true,
      goalFeeBps: [for (final v in json['goalFeeBps'] as List? ?? const []) _asInt(v)],
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
