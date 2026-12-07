import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/l10n/l10n.dart';
/// A pending or resolved challenge as sent by the server.
///
/// `kind` is LOBBY (both players in the lobby), REMATCH (the two players of a
/// finished match) or INVITE (opponent unknown until someone joins the code).
class LobbyChallenge {
  const LobbyChallenge({
    required this.id,
    required this.gameModeId,
    required this.challengerId,
    required this.opponentId,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    this.kind = 'LOBBY',
    this.sourceMatchId,
    this.inviteCode,
    this.challengerName,
    this.opponentName,
    this.matchId,
    this.matchGameCode,
    this.tokensToWin = 4,
    this.playerIds = const [],
    this.acceptedIds = const [],
    this.colorWishes = const [],
    this.playerNames = const {},
    this.endedBy,
  });

  final String id;
  final String gameModeId;
  final String challengerId;
  final String opponentId;
  final String status;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String kind;
  final String? sourceMatchId;
  final String? inviteCode;
  final String? challengerName;
  final String? opponentName;

  /// Set once accepted: the durable match both players enter.
  final String? matchId;

  /// Game of the created match (from `match.game.code`), when known.
  final String? matchGameCode;

  /// "First to N home" (1-4) the match will be played to.
  final int tokensToWin;

  /// A 3–4 player rematch: everyone, in seat order (empty for 1v1).
  final List<String> playerIds;

  /// A 3–4 player rematch: who has said yes so far.
  final List<String> acceptedIds;

  /// Ludo colours by seat (rematch: everyone one corner clockwise); '' = random.
  final List<String> colorWishes;

  /// Everyone's name (3–4 player rematches).
  final Map<String, String> playerNames;

  /// Who declined or cancelled it.
  final String? endedBy;

  /// Every player, in seat order.
  List<String> get seats => playerIds.isNotEmpty ? playerIds : [challengerId, opponentId];

  /// A rematch of 3–4 players: everyone answers, the last yes starts it.
  bool get isGroup => playerIds.length > 2;

  /// Whether [userId] has said yes (the one who asked always has).
  bool hasAccepted(String? userId) => userId == challengerId || acceptedIds.contains(userId);

  /// Players still to answer (3–4 player rematch).
  int get waitingFor => isGroup ? seats.where((id) => !hasAccepted(id)).length : (status == 'PENDING' ? 1 : 0);

  /// The colour [userId] plays in the match this creates (Ludo); null = random.
  LudoColor? colorOf(String? userId) {
    final seat = seats.indexOf(userId ?? '');
    return seat < 0 || seat >= colorWishes.length ? null : ludoColorFromWire(colorWishes[seat]);
  }

  String nameOf(String? userId) =>
      playerNames[userId] ??
      (userId == challengerId ? challengerName : userId == opponentId ? opponentName : null) ??
      appL10n.commonPlayer;

  bool get isRematch => kind == 'REMATCH';
  bool get isInvite => kind == 'INVITE';

  /// Invite code formatted for reading aloud / typing: `ABCDE-FGHJK`.
  String? get displayInviteCode {
    final code = inviteCode;
    if (code == null || code.length < 6) return code;
    final half = code.length ~/ 2;
    return '${code.substring(0, half)}-${code.substring(half)}';
  }

  factory LobbyChallenge.fromJson(Map<String, dynamic> json) {
    String? optional(String key) {
      final value = json[key]?.toString();
      return value == null || value.isEmpty ? null : value;
    }

    return LobbyChallenge(
      id: json['id']?.toString() ?? '',
      gameModeId: json['gameModeId']?.toString() ?? '',
      challengerId: json['challengerId']?.toString() ?? '',
      opponentId: json['opponentId']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now().toUtc(),
      expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? '') ?? DateTime.now().toUtc(),
      kind: optional('kind') ?? 'LOBBY',
      sourceMatchId: optional('sourceMatchId'),
      inviteCode: optional('inviteCode'),
      challengerName: optional('challengerName'),
      opponentName: optional('opponentName'),
      matchId: _matchId(json),
      matchGameCode: gameCodeOfMatch(json['match']),
      tokensToWin: (int.tryParse(json['tokensToWin']?.toString() ?? '') ?? 4).clamp(1, 4).toInt(),
      playerIds: _strings(json['playerIds']),
      acceptedIds: _strings(json['acceptedIds']),
      colorWishes: _strings(json['colorWishes']),
      playerNames: json['playerNames'] is Map
          ? {for (final e in (json['playerNames'] as Map).entries) e.key.toString(): e.value.toString()}
          : const {},
      endedBy: optional('endedBy'),
    );
  }

  static List<String> _strings(Object? value) => value is List ? [for (final item in value) item?.toString() ?? ''] : const [];

  static String? _matchId(Map<String, dynamic> json) {
    final match = json['match'];
    final id = match is Map ? match['id']?.toString() : json['matchId']?.toString();
    return id == null || id.isEmpty ? null : id;
  }
}
