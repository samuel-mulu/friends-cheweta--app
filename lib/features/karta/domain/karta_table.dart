import 'package:friends_game_app/l10n/l10n.dart';

/// A Karta room (rules KARTA_TABLE_V1), as the server sends it.
///
/// Up to [maxSeats] players: the starter deals, the receiver calls the rank,
/// the rest wait in [queue] (next receiver first). Each round is a 1v1 match
/// that pays at once; the winner keeps dealing and the loser waits last.
/// A room is made by a player ([hostId]) and waits (OPEN) until they start it.
class KartaTable {
  const KartaTable({
    required this.id,
    required this.gameModeId,
    required this.stakeMinor,
    required this.maxSeats,
    required this.freeSeats,
    required this.status,
    required this.starterId,
    required this.receiverId,
    required this.queue,
    required this.round,
    required this.matchId,
    required this.players,
    this.last,
    this.hostId,
    this.practice = false,
    this.nextAt,
    this.holdUntil,
    this.call,
    this.lastCall,
    this.bench = const [],
    this.platformFeeBps = 0,
    this.topUpUntil = const {},
    this.results,
  });

  final String id;
  final String gameModeId;
  final int stakeMinor;
  final int maxSeats;
  final int freeSeats;

  /// PLAYING (a round in play), BETWEEN (the pause after a round) or CLOSED.
  final String status;
  final String starterId;
  final String? receiverId;
  final List<String> queue;
  final int round;
  final String? matchId;

  /// Everyone seated, in turn order (starter, receiver, queue).
  final List<KartaTablePlayer> players;
  final KartaTableRound? last;

  /// Who made the room (they start it).
  final String? hostId;

  /// Free practice with bots: no stakes, no side stakes.
  final bool practice;

  /// Between rounds: when the next round starts, unless answers are awaited…
  final DateTime? nextAt;

  /// …and the latest it may wait for them.
  final DateTime? holdUntil;

  /// The open stake call ("who's in at 100?"), decided between rounds.
  final KartaStakeCall? call;

  /// How the last call went (until the next round starts).
  final KartaCallResult? lastCall;

  /// Seated but sitting out: they watch, play nothing, pay nothing.
  final List<String> bench;

  /// The platform fee on each round's pot (basis points).
  final int platformFeeBps;

  /// Sitting out because the balance was below the stake: the seat is kept
  /// until then to top up (back in line by itself once it covers the stake).
  final Map<String, DateTime> topUpUntil;

  /// How each player has done in this room since they sat down (missing: no
  /// round yet). Null in practice, and from a server without it.
  final Map<String, KartaRoomResult>? results;

  /// [userId]'s room result; null when the server gives none.
  KartaRoomResult? resultOf(String? userId) =>
      results == null || userId == null || !players.any((p) => p.userId == userId) ? null : results![userId] ?? const KartaRoomResult();

  /// What a round's winner gets: both stakes less the fee (rounded down, like the server).
  int get winnerGetsMinor => winnerGetsAt(stakeMinor);

  /// The same at another stake (a stake call).
  int winnerGetsAt(int stake) => stake * 2 - (stake * 2 * platformFeeBps) ~/ 10000;

  /// [userId]'s top-up deadline, if they sit out for a low balance.
  DateTime? topUpDeadline(String? userId) => userId == null ? null : topUpUntil[userId];

  bool get isOpen => status == 'OPEN';
  bool get isBetween => status == 'BETWEEN';
  bool get isPlaying => status == 'PLAYING';
  bool get isClosed => status == 'CLOSED';
  int get seated => players.length;

  /// What [userId] does at this table right now.
  KartaSeatRole roleOf(String? userId) {
    if (userId == null) return KartaSeatRole.none;
    if (userId == starterId) return KartaSeatRole.starter;
    if (userId == receiverId) return KartaSeatRole.receiver;
    if (queue.contains(userId)) return KartaSeatRole.waiting;
    return bench.contains(userId) ? KartaSeatRole.sittingOut : KartaSeatRole.none;
  }

  bool sittingOut(String? userId) => userId != null && bench.contains(userId);

  /// In the line: dealing, choosing or waiting.
  bool inLine(String? userId) => userId != null && (userId == starterId || userId == receiverId || queue.contains(userId));

  /// May [userId] call a new stake now? (in the line, the room started, no call open)
  bool canCall(String? userId) => !practice && (isPlaying || isBetween) && call == null && inLine(userId);

  /// Must [userId] answer the open call? (everyone seated but the caller)
  bool mustAnswer(String? userId) => call != null && userId != null && userId != call!.byUserId && players.any((p) => p.userId == userId);

  /// May [userId] sit out now? (not mid-round; two stay in the line)
  bool canSitOut(String? userId) {
    if (practice || !(isPlaying || isBetween) || !inLine(userId) || inRound(userId)) return false;
    final line = 1 + (receiverId != null ? 1 : 0) + queue.length;
    return line > 2;
  }

  /// 1 for the next to play, 2 after them… (0 when not waiting).
  int queuePlace(String? userId) => userId == null ? 0 : queue.indexOf(userId) + 1;

  /// One of the two players of the round in play.
  bool inRound(String? userId) => isPlaying && (userId == starterId || userId == receiverId);

  /// The next round's chooser while waiting (the first in line).
  String? get nextReceiverId => isPlaying ? receiverId : (queue.isEmpty ? null : queue.first);

  /// The two who play next (between rounds) or now.
  bool inNextRound(String? userId) =>
      userId != null && (userId == starterId || userId == nextReceiverId);

  /// Side stakes are offered between rounds, on a known pair.
  bool get stakesOpen => !practice && isBetween && nextReceiverId != null;

  bool isHost(String? userId) => userId != null && userId == (hostId ?? starterId);

  /// The host can start once someone has joined.
  bool canStart(String? userId) => isOpen && isHost(userId) && queue.isNotEmpty;

  /// Between rounds: waiting for answers (an open side-stake offer).
  bool get holding => isBetween && (holdUntil?.isAfter(DateTime.now()) ?? false);

  String nameOf(String userId) {
    for (final player in players) {
      if (player.userId == userId) return player.fullName;
    }
    return appL10n.commonPlayer;
  }

  factory KartaTable.fromJson(Map<String, dynamic> json) {
    final last = json['last'];
    return KartaTable(
      id: json['id']?.toString() ?? '',
      gameModeId: json['gameModeId']?.toString() ?? '',
      stakeMinor: _int(json['stakeMinor']),
      maxSeats: _int(json['maxSeats'], 4),
      freeSeats: _int(json['freeSeats']),
      status: json['status']?.toString() ?? 'PLAYING',
      starterId: json['starterId']?.toString() ?? '',
      receiverId: json['receiverId']?.toString(),
      queue: [for (final id in json['queue'] as List? ?? const []) id.toString()],
      round: _int(json['round'], 1),
      matchId: json['matchId']?.toString(),
      players: [
        for (final item in (json['players'] as List? ?? const []).whereType<Map>())
          KartaTablePlayer(userId: item['userId']?.toString() ?? '', fullName: item['fullName']?.toString() ?? appL10n.commonPlayer),
      ],
      last: last is Map
          ? KartaTableRound(
              round: _int(last['round']),
              winnerId: last['winnerId']?.toString() ?? '',
              loserId: last['loserId']?.toString() ?? '',
              payoutMinor: _int(last['payoutMinor']),
              wonMinor: last['wonMinor'] == null ? null : _int(last['wonMinor']),
            )
          : null,
      hostId: json['hostId']?.toString(),
      practice: json['practice'] == true,
      nextAt: _time(json['nextAt']),
      holdUntil: _time(json['holdUntil']),
      call: json['call'] is Map ? KartaStakeCall.fromJson(Map<String, dynamic>.from(json['call'] as Map)) : null,
      lastCall: json['lastCall'] is Map ? KartaCallResult.fromJson(Map<String, dynamic>.from(json['lastCall'] as Map)) : null,
      bench: [for (final id in json['bench'] as List? ?? const []) id.toString()],
      platformFeeBps: _int(json['platformFeeBps']),
      topUpUntil: {
        if (json['topUpUntil'] case final Map raw)
          for (final entry in raw.entries)
            if (_time(entry.value) case final at?) entry.key.toString(): at,
      },
      results: switch (json['results']) {
        final Map raw => {
            for (final entry in raw.entries)
              if (entry.value case final Map value) entry.key.toString(): KartaRoomResult.fromJson(Map<String, dynamic>.from(value)),
          },
        _ => null,
      },
    );
  }

  static DateTime? timeOf(Object? ms) => _time(ms);

  static DateTime? _time(Object? ms) {
    final value = ms is num ? ms.toInt() : int.tryParse(ms?.toString() ?? '');
    return value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
  }

  /// Whole number from the server's JSON (numbers may arrive as text).
  static int intOf(Object? value) => _int(value);

  static int _int(Object? value, [int fallback = 0]) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? fallback;
}

enum KartaSeatRole { starter, receiver, waiting, sittingOut, none }

/// "Who's in at [amountMinor]?": [byUserId] called it; the others answer In
/// or Out. Decided between rounds; no answer counts as Out.
class KartaStakeCall {
  const KartaStakeCall({required this.amountMinor, required this.byUserId, required this.answers, required this.endsAt});

  final int amountMinor;
  final String byUserId;

  /// userId → true (In) / false (Out). Missing: not answered yet.
  final Map<String, bool> answers;
  final DateTime? endsAt;

  /// [userId]'s answer: true In, false Out, null not yet. The caller is In.
  bool? answerOf(String userId) => userId == byUserId ? true : answers[userId];

  factory KartaStakeCall.fromJson(Map<String, dynamic> json) {
    final raw = json['answers'];
    return KartaStakeCall(
      amountMinor: KartaTable.intOf(json['amountMinor']),
      byUserId: json['byUserId']?.toString() ?? '',
      answers: {
        if (raw is Map)
          for (final entry in raw.entries) entry.key.toString(): entry.value?.toString() == 'IN',
      },
      endsAt: KartaTable.timeOf(json['endsAt']),
    );
  }
}

/// How a stake call went: passed (the new stake applies) or not.
class KartaCallResult {
  const KartaCallResult({required this.amountMinor, required this.byUserId, required this.passed, required this.inIds, required this.outIds});

  final int amountMinor;
  final String byUserId;
  final bool passed;
  final List<String> inIds;
  final List<String> outIds;

  factory KartaCallResult.fromJson(Map<String, dynamic> json) => KartaCallResult(
        amountMinor: KartaTable.intOf(json['amountMinor']),
        byUserId: json['byUserId']?.toString() ?? '',
        passed: json['passed'] == true,
        inIds: [for (final id in json['inIds'] as List? ?? const []) id.toString()],
        outIds: [for (final id in json['outIds'] as List? ?? const []) id.toString()],
      );
}

class KartaTablePlayer {
  const KartaTablePlayer({required this.userId, required this.fullName});
  final String userId;
  final String fullName;
}

/// How a player has done in this room since they sat down: rounds and side
/// stakes, fee already off, so it is what their wallet gained or lost here.
class KartaRoomResult {
  const KartaRoomResult({this.netMinor = 0, this.sideMinor = 0, this.won = 0, this.lost = 0});
  final int netMinor;

  /// The part of [netMinor] from side stakes.
  final int sideMinor;
  final int won;
  final int lost;

  int get roundsMinor => netMinor - sideMinor;

  factory KartaRoomResult.fromJson(Map<String, dynamic> json) => KartaRoomResult(
        netMinor: KartaTable.intOf(json['netMinor']),
        sideMinor: KartaTable.intOf(json['sideMinor']),
        won: KartaTable.intOf(json['won']),
        lost: KartaTable.intOf(json['lost']),
      );
}

/// The last round: who won it and what they were paid.
class KartaTableRound {
  const KartaTableRound({required this.round, required this.winnerId, required this.loserId, required this.payoutMinor, this.wonMinor});
  final int round;
  final String winnerId;
  final String loserId;
  final int payoutMinor;

  /// What the winner gained: the payout less their own stake.
  final int? wonMinor;
}

/// A side stake at a room: [backerId] backs [backedId] in the round between
/// [starterId] and [receiverId]; [takerId] matched it by backing the other.
class KartaSideStake {
  const KartaSideStake({
    required this.id,
    required this.round,
    required this.starterId,
    required this.receiverId,
    required this.backerId,
    required this.backedId,
    required this.takerId,
    required this.amountMinor,
    required this.status,
    required this.winnerId,
    this.payoutMinor,
  });

  final String id;
  final int round;
  final String starterId;
  final String receiverId;
  final String backerId;
  final String backedId;
  final String? takerId;
  final int amountMinor;

  /// OFFERED, MATCHED, SETTLED or RETURNED.
  final String status;
  final String? winnerId;

  /// Settled: what the winning side was paid (both amounts less the fee).
  final int? payoutMinor;

  bool get isOffered => status == 'OFFERED';
  bool get isMatched => status == 'MATCHED';
  bool get isSettled => status == 'SETTLED';

  /// The player the taker backs.
  String get opposedId => backedId == starterId ? receiverId : starterId;

  bool involves(String? userId) => userId != null && (userId == backerId || userId == takerId);

  /// May [userId] match this offer? (seated, not on its side)
  bool canTake(String? userId) => isOffered && userId != null && userId != backerId && userId != backedId;

  /// What [userId] got from a settled stake: +what they gained, −amount lost, 0 otherwise.
  int resultFor(String? userId) {
    if (!isSettled || !involves(userId) || winnerId == null) return 0;
    final backerWon = winnerId == backedId;
    final mine = userId == backerId ? backerWon : !backerWon;
    return mine ? (payoutMinor == null ? amountMinor : payoutMinor! - amountMinor) : -amountMinor;
  }

  factory KartaSideStake.fromJson(Map<String, dynamic> json) => KartaSideStake(
        id: json['id']?.toString() ?? '',
        round: KartaTable._int(json['round']),
        starterId: json['starterId']?.toString() ?? '',
        receiverId: json['receiverId']?.toString() ?? '',
        backerId: json['backerId']?.toString() ?? '',
        backedId: json['backedId']?.toString() ?? '',
        takerId: json['takerId']?.toString(),
        amountMinor: KartaTable._int(json['amountMinor']),
        status: json['status']?.toString() ?? 'OFFERED',
        winnerId: json['winnerId']?.toString(),
        payoutMinor: json['payoutMinor'] == null ? null : KartaTable._int(json['payoutMinor']),
      );

  static List<KartaSideStake> listOf(Object? raw) => [
        for (final item in (raw is List ? raw : const []).whereType<Map>())
          KartaSideStake.fromJson(Map<String, dynamic>.from(item)),
      ];
}
