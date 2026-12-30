import 'package:friends_game_app/core/socket/realtime_event.dart';
import 'package:friends_game_app/features/karta/domain/karta_models.dart';

/// Pure: the game after one server event at [version]. The server decides;
/// this only shows it (live matches and replays alike).
KartaGame reduceKartaEvent(KartaGame game, RealtimeEvent event, int version) {
  final data = event.data;
  final next = game.copyWith(version: version);
  switch (event.name) {
    case 'karta:deck_shuffled':
      return next.copyWith(
        deckCommitment: data['deckCommitment']?.toString(),
        shuffles: int.tryParse(data['shuffles']?.toString() ?? '') ?? (game.shuffles ?? 0) + 1,
      );
    case 'karta:rank_called':
      // Now the starter deals; the first card goes to the chooser.
      return next.copyWith(calledRank: data['rank']?.toString(), calling: false, currentPlayerId: game.starterId, receiverId: game.callerId);
    case 'karta:card_flipped':
      final receiver = data['playerId']?.toString() ?? '';
      return next.copyWith(
        dealt: [...game.dealt, KartaDealt(KartaCard.parse(data['card']?.toString() ?? 'AS'), receiver)],
        receiverId: game.otherThan(receiver),
      );
    case 'karta:round_won':
      return next.copyWith(
        scores: _scores(data['scores']) ?? game.scores,
        lastRound: KartaRoundResult.fromJson(data['result']),
        clearCurrentPlayer: true,
        clearReceiver: true,
      );
    case 'karta:round_started':
      return next.copyWith(
        round: int.tryParse(data['round']?.toString() ?? '') ?? game.round + 1,
        starterId: data['starterId']?.toString(),
        callerId: data['callerId']?.toString(),
        calling: true,
        clearCalledRank: true,
        clearReceiver: true,
        currentPlayerId: data['callerId']?.toString(),
        dealt: const [],
        deckCommitment: data['deckCommitment']?.toString(),
        shuffles: game.shuffles == null ? null : 0,
        scores: _scores(data['scores']),
      );
    case 'match:finished':
      return next.copyWith(
        finished: true,
        clearCurrentPlayer: true,
        winnerOrder: (data['winnerOrder'] as List? ?? const []).map((e) => e.toString()).toList(),
        finishReason: data['reason']?.toString(),
        scores: _scores(data['scores']),
      );
    default:
      return next;
  }
}

Map<String, int>? _scores(Object? raw) =>
    raw is Map ? raw.map((key, value) => MapEntry(key.toString(), int.tryParse(value.toString()) ?? 0)) : null;
