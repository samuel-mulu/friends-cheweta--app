import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import 'package:friends_game_app/core/socket/game_socket_service.dart';
import 'package:friends_game_app/core/widgets/ui.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_claim.dart';
import 'package:friends_game_app/features/game_hub/domain/game_routes.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/variant_picker.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_color_picker.dart';
import 'package:friends_game_app/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Free practice against the computer (server-run bot, no stake).
enum PracticeLevel {
  easy('EASY', Icons.sentiment_satisfied_alt_rounded),
  normal('NORMAL', Icons.sports_esports_rounded),
  hard('HARD', Icons.local_fire_department_rounded);

  const PracticeLevel(this.code, this.icon);
  final String code;
  final IconData icon;

  String get label => switch (this) {
        PracticeLevel.easy => appL10n.levelEasy,
        PracticeLevel.normal => appL10n.levelNormal,
        PracticeLevel.hard => appL10n.levelHard,
      };

  String get description => switch (this) {
        PracticeLevel.easy => appL10n.levelEasyText,
        PracticeLevel.normal => appL10n.levelNormalText,
        PracticeLevel.hard => appL10n.levelHardText,
      };

  /// How this bot plays in [gameCode].
  String describe(String gameCode) => switch (gameCode) {
        GameCodes.dama => switch (this) {
            PracticeLevel.easy => appL10n.levelEasyText,
            PracticeLevel.normal => appL10n.levelDamaNormalText,
            PracticeLevel.hard => appL10n.levelDamaHardText,
          },
        // Karta is pure luck: every bot calls and deals at a steady pace.
        GameCodes.karta => appL10n.levelKartaText,
        _ => description,
      };
}

/// Where practice opens: a match, or (Karta 3–4 players) a practice room.
typedef PracticeStart = ({String matchId, String gameCode, String? tableId});

/// Games whose practice can seat more than one bot (Karta: a practice room).
const practiceMultiGameCodes = {GameCodes.ludo, GameCodes.karta};

/// Last level chosen this session (for "Play again" on the result screen).
final lastPracticeLevelProvider = StateProvider<PracticeLevel?>((ref) => null);

/// Ludo: players at the last practice table this session (2 = 1v1; 3–4 with
/// one bot of each level).
final practicePlayersProvider = StateProvider<int>((ref) => 2);

/// Practice games started (or resumed) on this device, so the match screens
/// can say that leaving one costs nothing.
final practiceMatchIdsProvider = StateProvider<Set<String>>((ref) => const {});

class PracticeLauncher {
  PracticeLauncher(this._ref);
  final Ref _ref;
  static const _uuid = Uuid();

  /// Starts (or resumes) a practice game. A resumed game may be another game
  /// than [gameCode]; the result says which screen to open.
  /// [variant] picks the game type (e.g. Dama እግረኛ, Ludo መመለስ የሌለበት).
  Future<PracticeStart> start(
    PracticeLevel level, {
    int tokensToWin = 4,
    String gameCode = GameCodes.ludo,
    GameVariant? variant,
    int players = 2,
  }) async {
    final ack = await _ref.read(gameSocketServiceProvider).emitWithAck('practice:start', {
      'commandId': _uuid.v4(),
      'level': level.code,
      if (gameCode == GameCodes.ludo) 'tokensToWin': tokensToWin,
      if (gameCode != GameCodes.ludo) 'game': gameCode,
      if (variant != null && variant.gameCode == gameCode) 'rulesVersion': variant.rulesVersion,
      if (practiceMultiGameCodes.contains(gameCode) && players > 2) 'players': players,
      // My Ludo colour (absent = random); the bots take the rest. Three
      // players: always drawn by the server.
      if (gameCode == GameCodes.ludo && ludoPlayersChooseColors(players) && _ref.read(playerPreferencesProvider).ludoColor != null)
        'color': _ref.read(playerPreferencesProvider).ludoColor!.wire,
    });
    final data = ack['data'];
    final matchId = ack['ok'] == true && data is Map ? data['matchId']?.toString() : null;
    final tableId = ack['ok'] == true && data is Map ? data['tableId']?.toString() : null;
    if ((matchId == null || matchId.isEmpty) && (tableId == null || tableId.isEmpty)) {
      throw PracticeStartException(switch (ack['code']?.toString()) {
        'LOBBY_ACTIVE_MATCH' => appL10n.errActiveMatch,
        'TABLE_ALREADY_SEATED' => appL10n.practiceLeaveTable,
        'PRACTICE_UNAVAILABLE' => appL10n.practiceUnavailable,
        // An older server: no tables yet.
        _ when '${ack['message']}'.contains('players should not exist') => appL10n.practiceGroupUnavailable,
        _ => serverText(ack['message']?.toString()) ?? appL10n.practiceStartFailed,
      });
    }
    _ref.read(lastPracticeLevelProvider.notifier).state = level;
    if (matchId != null && matchId.isNotEmpty) _ref.read(practiceMatchIdsProvider.notifier).update((ids) => {...ids, matchId});
    return (
      matchId: matchId ?? '',
      gameCode: (data as Map)['gameCode']?.toString() ?? gameCode,
      tableId: tableId == null || tableId.isEmpty ? null : tableId,
    );
  }
}

class PracticeStartException implements Exception {
  const PracticeStartException(this.message);
  final String message;
  @override
  String toString() => message;
}

final practiceLauncherProvider = Provider<PracticeLauncher>(PracticeLauncher.new);

/// Type (and Ludo goal), then the level → start → open the match. The same
/// pickers as the lobby's ready panel, so practice plays exactly what money
/// games do. Shared by the game lobbies and result screens.
Future<void> showPracticeSheet(BuildContext context, WidgetRef ref, {String gameCode = GameCodes.ludo}) async {
  final prefs = ref.read(playerPreferencesProvider);
  final variants = GameVariants.of(gameCode);
  var variant = prefs.variantFor(gameCode);
  var goal = prefs.tokensToWin;
  var color = prefs.ludoColor;
  var players = ref.read(practicePlayersProvider);
  final level = await showModalBottomSheet<PracticeLevel>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: SheetHeader(title: context.l10n.practiceSheetTitle, subtitle: context.l10n.practiceSheetSubtitle),
              ),
              if (variants.length > 1 && !(gameCode == GameCodes.karta))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: VariantPicker(
                    variants: variants,
                    selected: variant?.type,
                    onChanged: (next) => setSheet(() => variant = next.withCapture(variant?.captureRule ?? CaptureRule.must)),
                  ),
                ),
              if (variant?.hasCaptureChoice ?? false)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: CaptureChoice(
                    rule: variant!.captureRule,
                    options: CaptureRule.values,
                    onChanged: (rule) {
                      if (rule == CaptureRule.claim) unawaited(explainClaimOnce(context, ref));
                      setSheet(() => variant = variant!.withCapture(rule));
                    },
                  ),
                ),
              if (gameCode == GameCodes.ludo)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: GoalChips(selected: goal, onChanged: (next) => setSheet(() => goal = next)),
                ),
              if (practiceMultiGameCodes.contains(gameCode))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: PlayerCountChips(
                    counts: const [2, 3, 4],
                    selected: players,
                    seats: gameCode == GameCodes.karta,
                    onChanged: (next) => setSheet(() => players = next),
                  ),
                ),
              if (gameCode == GameCodes.karta && players > 2)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Text(
                    context.l10n.practiceKartaRoom,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (gameCode == GameCodes.ludo)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    LudoColorPicker(
                      selected: ludoPlayersChooseColors(players) ? color : null,
                      enabled: ludoPlayersChooseColors(players),
                      onChanged: (next) => setSheet(() => color = next),
                    ),
                    const SizedBox(height: 6),
                    LudoColorDeal(selected: color, room: players > 2, drawn: !ludoPlayersChooseColors(players)),
                  ]),
                ),
              for (final level in PracticeLevel.values)
                ListTile(
                  leading: Icon(level.icon),
                  title: Text(level.label),
                  subtitle: Text(level.describe(gameCode)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.pop(context, level),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    ),
  );
  if (level == null || !context.mounted) return;
  final preferences = ref.read(playerPreferencesProvider.notifier);
  if (variant != null) await preferences.setVariant(variant!);
  if (gameCode == GameCodes.ludo) await preferences.setTokensToWin(goal);
  if (gameCode == GameCodes.ludo) await preferences.setLudoColor(color);
  ref.read(practicePlayersProvider.notifier).state = players;
  if (!context.mounted) return;
  await startPractice(context, ref, level, gameCode: gameCode);
}

Future<void> startPractice(BuildContext context, WidgetRef ref, PracticeLevel level, {String gameCode = GameCodes.ludo}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    // "Play again" reuses the last goal (Ludo) and type chosen.
    final prefs = ref.read(playerPreferencesProvider);
    final started = await ref
        .read(practiceLauncherProvider)
        .start(
          level,
          tokensToWin: prefs.tokensToWin,
          gameCode: gameCode,
          variant: prefs.variantFor(gameCode),
          players: ref.read(practicePlayersProvider),
        );
    if (!context.mounted) return;
    context.go(started.tableId != null ? GameRoutes.kartaTable : GameRoutes.match(started.gameCode, started.matchId));
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(error is PracticeStartException ? error.message : appL10n.practiceStartFailed)));
  }
}
