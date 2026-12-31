import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:friends_game_app/core/storage/preferences_storage.dart';
import 'package:friends_game_app/features/dama/domain/dama_models.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_board.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_paint.dart';
import 'package:friends_game_app/features/game_hub/domain/game_variant.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/variant_picker.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// "Forgot!": always on screen in a game with claims (የረሳ ይበላል). It must
/// never hint that a capture was missed: [ready] only means it is my turn and
/// I haven't asked yet.
class DamaClaimButton extends StatelessWidget {
  const DamaClaimButton({super.key, required this.ready, required this.picked, required this.onTap});
  final bool ready;

  /// An opponent's piece is chosen: the next tap takes it.
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final armed = ready && picked;
    final color = armed ? Colors.white : (ready ? DamaPalette.goldLight : Colors.white54);
    final label = armed ? context.l10n.damaClaimTake : context.l10n.damaClaimButton;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: armed ? const Color(0xFFC62828) : Colors.black.withValues(alpha: 0.35),
        shape: StadiumBorder(side: BorderSide(color: armed ? DamaPalette.claim : color.withValues(alpha: 0.7), width: 1.5)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(CaptureTag.icon(CaptureRule.claim), size: 20, color: color),
                const SizedBox(width: 6),
                Text(label, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the claim button, or the answer to a claim, says above the board.
class DamaClaimMessage extends StatelessWidget {
  const DamaClaimMessage({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Text(
          text,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: DamaPalette.goldLight, fontSize: 14, fontWeight: FontWeight.w700),
        ),
      );
}

/// How a claim works: a picture and three steps.
class DamaClaimSteps extends StatelessWidget {
  const DamaClaimSteps({super.key});

  /// Dark could take the light piece in front of it (36 over 27 to 18) but
  /// played 41 to 32 instead.
  static final _example = String.fromCharCodes([
    for (var square = 0; square < 64; square++)
      switch (square) {
        27 || 9 || 13 => 0x6C, // l
        36 || 32 || 54 => 0x64, // d
        _ => 0x2E,
      },
  ]);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final steps = [l10n.damaClaimHow1, l10n.damaClaimHow2, l10n.damaClaimHow3];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Center(
        child: SizedBox.square(
          dimension: 190,
          child: ExcludeSemantics(
            child: DamaBoard(board: _example, version: 0, flipped: false, lastMove: const DamaMove(path: [41, 32]), claimTarget: 36),
          ),
        ),
      ),
      const SizedBox(height: 14),
      for (final (index, step) in steps.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 12,
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              child: Text('${index + 1}', textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(step)),
          ]),
        ),
      Text(l10n.damaClaimNoHelp, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      const SizedBox(height: 8),
    ]);
  }
}

const _explainedKey = 'dama_claim_explained';

/// The first time a player picks the claim rule: how it works.
Future<void> explainClaimOnce(BuildContext context, WidgetRef ref) async {
  final storage = ref.read(preferencesStorageProvider);
  if (storage.getBool(_explainedKey) == true) return;
  await storage.setBool(_explainedKey, true);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(sheet.l10n.captureClaim, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          const DamaClaimSteps(),
          const SizedBox(height: 8),
          FilledButton(onPressed: () => Navigator.pop(sheet), child: Text(sheet.l10n.commonGotIt)),
        ]),
      ),
    ),
  );
}
