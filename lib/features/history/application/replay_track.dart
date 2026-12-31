import 'package:friends_game_app/core/socket/realtime_event.dart';
import 'package:friends_game_app/features/dama/application/dama_event_reducer.dart';
import 'package:friends_game_app/features/dama/domain/dama_models.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/history/domain/match_history.dart';
import 'package:friends_game_app/features/karta/application/karta_event_reducer.dart';
import 'package:friends_game_app/features/karta/domain/karta_models.dart';
import 'package:friends_game_app/features/ludo/application/ludo_scene.dart';
import 'package:friends_game_app/features/ludo/application/ludo_timeline_controller.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_match_models.dart';

/// A finished match ready to play back on this phone: what each step does, and
/// how the table looks before the first step and after every one. Everything is
/// worked out once from a single download, so playing, stepping back and
/// jumping never ask the server for anything.
sealed class ReplayTrack {
  const ReplayTrack(this.steps, this.names);

  /// What the server sent during each step, in order.
  final List<List<RealtimeEvent>> steps;

  /// First names by player id.
  final Map<String, String> names;

  int get length => steps.length;
  bool stepHas(int index, String event) => index > 0 && steps[index - 1].any((e) => e.name == event);

  /// Null when the moves are gone (kept for a while only) or cannot be read.
  static ReplayTrack? from(MatchReplay replay) {
    final game = replay.finalGame;
    if (game == null || replay.events.isEmpty) return null;
    final names = {for (final p in replay.match.participants) p.userId: p.fullName.trim().split(RegExp(r'\s+')).first};
    try {
      return switch (replay.match.gameCode) {
        GameCodes.ludo => LudoReplayTrack._build(replay, game, names),
        GameCodes.dama => DamaReplayTrack._build(replay, game, names),
        GameCodes.karta => KartaReplayTrack._build(replay, game, names),
        _ => null,
      };
    } on Object {
      return null; // a match this app version cannot read
    }
  }

  /// Stored events under their live names, cut into steps: one starts at each of [starts].
  static List<List<RealtimeEvent>> _cut(List<MatchReplayEvent> events, String game, Set<String> starts) {
    final steps = <List<RealtimeEvent>>[];
    for (final event in events) {
      if (steps.isEmpty || starts.contains(event.type)) steps.add([]);
      final name = switch (event.type) {
        'MATCH_STARTED' => 'match:started',
        'MATCH_FINISHED' => 'match:finished',
        final type => '$game:${type.toLowerCase()}',
      };
      steps.last.add(RealtimeEvent(name: name, payload: {'version': event.version, 'data': event.payload}));
    }
    return steps;
  }
}

/// Ludo: one step is a roll and everything it led to.
class LudoReplayTrack extends ReplayTrack {
  const LudoReplayTrack._(super.steps, super.names, this.snapshots, this.dice, this.participants);

  /// The board after `index` steps (0 = before the first roll).
  final List<LudoRuntimeSnapshot> snapshots;

  /// Each player's last die face after `index` steps.
  final List<Map<String, int>> dice;
  final List<LudoMatchParticipant> participants;

  factory LudoReplayTrack._build(MatchReplay replay, Map<String, dynamic> game, Map<String, String> names) {
    final steps = ReplayTrack._cut(replay.events, 'ludo', const {'STARTING_ROLL', 'DICE_ROLLED', 'PLAYER_RESIGNED'});
    final end = LudoGameState.fromJson(game);
    var snapshot = LudoRuntimeSnapshot(
      game: LudoGameState(
        rulesVersion: end.rulesVersion,
        matchId: end.matchId,
        version: 0,
        phase: LudoMatchPhase.preGame,
        turnPhase: LudoTurnPhase.startRoll,
        // Everyone starts with every token in the yard.
        players: [
          for (final player in end.players)
            player.copyWith(tokens: [for (final t in player.tokens) t.copyWith(state: LudoTokenState.base, progress: -1)]),
        ],
        currentPlayerId: null,
        diceValue: null,
        consecutiveSixes: 0,
        legalTokenIds: const [],
        winnerOrder: const [],
        tokensToWin: end.tokensToWin,
      ),
      startingRoll: LudoStartingRollState(round: 1, candidatePlayerIds: [for (final p in end.players) p.userId], rolls: const {}),
      resignedPlayerIds: const [],
    );
    var faces = const <String, int>{};
    final snapshots = [snapshot];
    final dice = [faces];
    for (final step in steps) {
      for (final scene in step.expand(scenesForEvent)) {
        snapshot = reducePresented(snapshot, scene);
        if (scene is LudoDiceScene && scene.playerId != null) faces = {...faces, scene.playerId!: scene.value};
      }
      snapshots.add(snapshot);
      dice.add(faces);
    }
    return LudoReplayTrack._(steps, names, snapshots, dice, [
      for (final p in replay.match.participants)
        LudoMatchParticipant(userId: p.userId, fullName: p.fullName, seat: p.seat, color: null),
    ]);
  }
}

/// Dama: one step is a move, or a piece claimed for a missed capture.
class DamaReplayTrack extends ReplayTrack {
  const DamaReplayTrack._(super.steps, super.names, this.games);
  final List<DamaGame> games;

  /// The piece taken by a claim in the step that leads to [index].
  ({int square, DamaPiece piece, int seq})? claimedAt(int index) {
    if (index < 1) return null;
    for (final event in steps[index - 1]) {
      if (event.name != 'dama:piece_claimed') continue;
      final square = int.tryParse(event.data['square']?.toString() ?? '');
      final piece = square == null ? null : games[index - 1].pieceAt(square);
      if (piece != null) return (square: square!, piece: piece, seq: index);
    }
    return null;
  }

  /// 12 men each on the dark squares: Light on rows 1-3, Dark on rows 6-8.
  static final String startBoard = [
    for (var square = 0; square < 64; square++)
      if ((damaRow(square) + damaCol(square)).isOdd || (damaRow(square) > 2 && damaRow(square) < 5))
        '.'
      else
        damaRow(square) <= 2 ? 'l' : 'd',
  ].join();

  factory DamaReplayTrack._build(MatchReplay replay, Map<String, dynamic> end, Map<String, String> names) {
    final steps = ReplayTrack._cut(replay.events, 'dama', const {'PIECE_MOVED', 'PIECE_CLAIMED', 'PLAYER_RESIGNED'});
    final light = DamaGame.fromJson(end).playerOf(DamaColor.light);
    var game = DamaGame.fromJson({
      'matchId': end['matchId'],
      'rulesVersion': end['rulesVersion'],
      'players': end['players'],
      'board': startBoard,
      // Light always opens.
      'currentPlayerId': light,
    });
    final games = [game];
    for (final step in steps) {
      for (final event in step) {
        game = reduceDamaEvent(game, event, event.version ?? game.version);
      }
      games.add(game);
    }
    return DamaReplayTrack._(steps, names, games);
  }
}

/// Karta: one step is a card, a call, a shuffle or a new round.
class KartaReplayTrack extends ReplayTrack {
  const KartaReplayTrack._(super.steps, super.names, this.games);
  final List<KartaGame> games;

  factory KartaReplayTrack._build(MatchReplay replay, Map<String, dynamic> end, Map<String, String> names) {
    final steps = ReplayTrack._cut(
        replay.events, 'karta', const {'DECK_SHUFFLED', 'RANK_CALLED', 'CARD_FLIPPED', 'ROUND_STARTED', 'PLAYER_RESIGNED'});
    final last = KartaGame.fromJson(end);
    // Who dealt round 1: the first call names the chooser, a shuffle the
    // dealer. Neither happened: the match ended in round 1 as it began.
    final opening = replay.events.where((e) => e.type == 'RANK_CALLED' || e.type == 'DECK_SHUFFLED').firstOrNull;
    final who = opening?.payload['playerId']?.toString();
    final starter = switch (opening?.type) {
      'RANK_CALLED' => last.otherThan(who),
      'DECK_SHUFFLED' => who,
      _ => null,
    } ??
        last.starterId;
    final chooser = last.otherThan(starter) ?? '';
    var game = KartaGame(
      matchId: last.matchId,
      rulesVersion: last.rulesVersion,
      version: 0,
      finished: false,
      playerIds: last.playerIds,
      targetScore: last.targetScore,
      scores: const {},
      round: 1,
      starterId: starter,
      callerId: chooser,
      calling: true,
      currentPlayerId: chooser,
      deckCommitment: '',
      shuffles: 0,
    );
    final games = [game];
    for (final step in steps) {
      for (final event in step) {
        game = reduceKartaEvent(game, event, event.version ?? game.version);
      }
      games.add(game);
    }
    return KartaReplayTrack._(steps, names, games);
  }
}
