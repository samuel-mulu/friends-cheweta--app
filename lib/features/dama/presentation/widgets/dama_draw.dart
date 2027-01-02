import 'package:flutter/material.dart';
import 'package:friends_game_app/core/utils/money_formatter.dart';
import 'package:friends_game_app/features/dama/presentation/widgets/dama_paint.dart';
import 'package:friends_game_app/features/match/presentation/match_info.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Beside the draw countdown: offer a draw, or "offered" while the opponent
/// thinks about it ([onTap] null).
class DamaDrawButton extends StatelessWidget {
  const DamaDrawButton({super.key, required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final waiting = onTap == null;
    final ink = waiting ? DamaPalette.goldLight : DamaPalette.tableBottom;
    return Semantics(
      button: !waiting,
      child: Material(
        color: waiting ? Colors.transparent : DamaPalette.gold,
        shape: StadiumBorder(side: BorderSide(color: DamaPalette.gold.withValues(alpha: waiting ? 0.5 : 1))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(waiting ? Icons.hourglass_top_rounded : Icons.handshake_rounded, size: 18, color: ink),
              const SizedBox(width: 6),
              Text(
                waiting ? context.l10n.damaDrawOffered : context.l10n.damaDrawOffer,
                style: TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The opponent's offer, in the banner's place while it can be answered. The
/// line under it runs out with the offer.
class DamaDrawOfferBar extends StatelessWidget {
  const DamaDrawOfferBar({
    super.key,
    required this.name,
    required this.terms,
    required this.expiresAt,
    required this.longest,
    required this.onAccept,
    required this.onDecline,
  });

  final String name;

  /// Null until the match's money is known.
  final MatchTerms? terms;
  final DateTime expiresAt;
  final Duration longest;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final left = expiresAt.difference(DateTime.now());
    final paid = switch (terms) { final t? when !t.practice => t, _ => null };
    final begin = (left.inMilliseconds / longest.inMilliseconds).clamp(0.0, 1.0);
    return Semantics(
      liveRegion: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: DamaPalette.ebony,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: DamaPalette.gold),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
            child: Row(children: [
              const ExcludeSemantics(child: Icon(Icons.handshake_rounded, size: 20, color: DamaPalette.goldLight)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(
                    l.damaDrawFrom(name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.25, fontWeight: FontWeight.w800),
                  ),
                  if (paid != null)
                    Text(
                      l.damaDrawBack(MoneyFormatter.compactEtb(paid.drawBackMinor)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: DamaPalette.goldLight, fontSize: 12.5, height: 1.25, fontWeight: FontWeight.w600),
                    ),
                ]),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  minimumSize: const Size(48, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: onDecline,
                child: Text(l.damaDrawNo),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: DamaPalette.gold,
                  foregroundColor: DamaPalette.tableBottom,
                  minimumSize: const Size(56, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: onAccept,
                child: Text(l.damaDrawYes),
              ),
            ]),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: begin, end: 0),
            duration: left.isNegative ? Duration.zero : left,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 3,
              color: DamaPalette.gold,
              backgroundColor: Colors.transparent,
            ),
          ),
        ]),
      ),
    );
  }
}

/// "Offer a draw?" with what each player gets back.
Future<bool> confirmDrawOffer(BuildContext context, {required String name, required MatchTerms? terms}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.damaDrawAskTitle),
        content: Text([
          context.l10n.damaDrawAskText(name),
          if (terms != null && !terms.practice)
            context.l10n.damaDrawAskMoney(MoneyFormatter.compactEtb(terms.drawBackMinor), MoneyFormatter.compactEtb(terms.stakeMinor)),
        ].join('\n\n')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.l10n.damaDrawSend)),
        ],
      ),
    ) ==
    true;
