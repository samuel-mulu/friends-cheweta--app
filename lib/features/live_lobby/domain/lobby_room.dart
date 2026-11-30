import 'package:friends_game_app/features/game_hub/domain/game_mode.dart';
import 'package:friends_game_app/features/live_lobby/domain/lobby_player.dart';

/// A 3–4 player Ludo room: the players ready at one stake and goal. The server
/// starts the match as soon as the room is full, so a room is never full here.
class LobbyRoom {
  const LobbyRoom({required this.stake, required this.tokensToWin, required this.players});

  final GameMode stake;

  /// The goal everyone in the room plays (first to N home).
  final int tokensToWin;

  /// Who is in, first to arrive first.
  final List<LobbyPlayer> players;

  int get seats => stake.playerCount;

  /// Players still needed to start.
  int get missing => (seats - players.length).clamp(0, seats);

  bool has(String? userId) => userId != null && players.any((p) => p.userId == userId);
}
