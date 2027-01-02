import 'package:friends_game_app/core/socket/realtime_event.dart';
import 'package:friends_game_app/features/dama/domain/dama_models.dart';

/// The board after a move the server already accepted: the piece leaves its
/// square, captured pieces are removed, and it is crowned if [promoted].
/// (Presentation only: legality is never decided here.)
String applyDamaMove(String board, DamaMove move, {required bool promoted}) {
  final cells = board.split('');
  final piece = DamaPiece.fromCell(cells[move.from]);
  if (piece == null) return board;
  cells[move.from] = '.';
  for (final square in move.captured) {
    cells[square] = '.';
  }
  cells[move.to] = (promoted ? DamaPiece(piece.color, king: true) : piece).cell;
  return cells.join();
}

/// Pure: the game after one server event at [version].
DamaGame reduceDamaEvent(DamaGame game, RealtimeEvent event, int version) {
  final data = event.data;
  switch (event.name) {
    case 'dama:piece_moved':
      final raw = data['move'];
      if (raw is! Map) return game.copyWith(version: version);
      final move = DamaMove.fromJson(Map<String, dynamic>.from(raw));
      final movedMan = game.pieceAt(move.from)?.king == false;
      final mover = game.colorOf(data['playerId']?.toString());
      final progress = move.isCapture || movedMan;
      return game.copyWith(
        version: version,
        board: applyDamaMove(game.board, move, promoted: data['promoted'] == true),
        lastMove: move,
        plyCount: game.plyCount + 1,
        pliesSinceProgress: progress ? 0 : game.pliesSinceProgress + 1,
        drawLimit: int.tryParse(data['drawLimit']?.toString() ?? ''),
        claimOpen: game.variant.claims,
        // Like the server: only the offerer's own quiet move leaves an offer open.
        clearDrawOffer: progress || game.drawOffer?.by != data['playerId']?.toString(),
        // The turn passes; TURN_STARTED or MATCH_FINISHED (same version) follows.
        currentPlayerId: mover == null ? game.currentPlayerId : game.playerOf(mover.opponent),
      );
    case 'dama:piece_claimed':
      // The piece that forgot to capture is gone; the claimer still moves.
      final square = int.tryParse(data['square']?.toString() ?? '');
      if (square == null || game.pieceAt(square) == null) return game.copyWith(version: version, claimOpen: false);
      return game.copyWith(
        version: version,
        board: game.board.replaceRange(square, square + 1, '.'),
        pliesSinceProgress: 0,
        drawLimit: int.tryParse(data['drawLimit']?.toString() ?? ''),
        claimOpen: false,
        clearDrawOffer: true,
      );
    case 'dama:claim_failed':
      return game.copyWith(version: version, claimOpen: false);
    case 'dama:draw_offered':
      final by = data['playerId']?.toString();
      if (by == null) return game.copyWith(version: version, sameBoard: true);
      return game.copyWith(
        version: version,
        sameBoard: true,
        drawOffer: DamaDrawOffer(by: by, version: version, expiresAt: DateTime.now().add(DamaDrawOffer.open)),
        drawOffers: {...game.drawOffers, by: (count: (game.drawOffers[by]?.count ?? 0) + 1, ply: game.plyCount)},
      );
    case 'dama:draw_declined' || 'dama:draw_accepted':
      return game.copyWith(version: version, sameBoard: true, clearDrawOffer: true);
    case 'dama:turn_started':
      return game.copyWith(version: version, currentPlayerId: data['playerId']?.toString());
    case 'match:finished':
      return game.copyWith(
        version: version,
        finished: true,
        clearDrawOffer: true,
        clearCurrentPlayer: true,
        winnerOrder: (data['winnerOrder'] as List? ?? const []).map((e) => e.toString()).toList(),
        result: data['result']?.toString(),
        finishReason: data['reason']?.toString(),
      );
    default:
      return game.copyWith(version: version);
  }
}
