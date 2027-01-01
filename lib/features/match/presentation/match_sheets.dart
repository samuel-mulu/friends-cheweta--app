import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/widgets/animated_emoji.dart';
import 'package:friends_game_app/features/chat/application/match_chat_controller.dart';
import 'package:friends_game_app/features/match/application/practice_launcher.dart';
import 'package:friends_game_app/features/match/application/match_reactions_controller.dart';
import 'package:friends_game_app/features/match/presentation/widgets/match_chat_sheet.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Quick reactions picker: phrases as chips on top, the emojis as big tiles
/// below. Sends the chosen one to the match.
Future<void> showMatchReactionPicker(BuildContext context, WidgetRef ref) async {
  final reaction = await showModalBottomSheet<MatchReaction>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final r in MatchReaction.values.where((r) => !r.isEmoji))
                ActionChip(
                  label: Text(r.display, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  onPressed: () => Navigator.pop(context, r),
                ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedEmojiGrid(onPick: (emoji) => Navigator.pop(context, MatchReaction.byEmoji(emoji))),
        ]),
      ),
    ),
  );
  if (reaction != null) await ref.read(matchReactionsProvider.notifier).send(reaction);
}

/// Match chat; unread counting pauses while it is open.
Future<void> openMatchChat(BuildContext context, WidgetRef ref) async {
  final controller = ref.read(matchChatControllerProvider.notifier);
  controller.setPanelOpen(true);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const MatchChatSheet(),
  );
  controller.setPanelOpen(false);
}

/// "Leave the match?" — leaving a running match forfeits it. A practice game
/// is free, so it says nothing about a stake.
Future<bool> confirmLeaveMatch(BuildContext context, String matchId) async {
  final practice = ProviderScope.containerOf(context, listen: false).read(practiceMatchIdsProvider).contains(matchId);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(practice ? context.l10n.leavePracticeTitle : context.l10n.leaveMatchTitle),
          content: Text(practice
              ? context.l10n.leavePracticeMatchText
              : context.l10n.leaveMatchText),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.commonWait)),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.commonLeave),
            ),
          ],
        ),
      ) ==
      true;
}
