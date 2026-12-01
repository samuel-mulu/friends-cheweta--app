import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:friends_game_app/core/widgets/app_logo.dart';
import 'package:friends_game_app/features/karta/domain/karta_models.dart';

/// Karta's look: a green felt table with gold accents, classic white card
/// faces, and a Friends card back (navy, gold lattice, the F monogram).
abstract final class KartaPalette {
  static const feltTop = Color(0xFF14704A);
  static const feltBottom = Color(0xFF07331F);
  static const gold = Color(0xFFFFC83D);
  static const goldDeep = Color(0xFFC98A00);
  static const ink = Color(0xFF1B1B1F);
  static const red = Color(0xFFD32F2F);
}

/// Card size from a width (classic 5:7 proportions).
Size kartaCardSize(double width) => Size(width, width * 1.4);

/// A rank as a card: the big rank with all four suits (any suit counts).
/// Used for choosing and for showing the called rank.
class KartaRankCard extends StatelessWidget {
  const KartaRankCard({super.key, required this.rank, this.width = 48, this.selected = false, this.glow = false});
  final String rank;
  final double width;

  /// Picked in the rank picker: gold edge.
  final bool selected;

  /// The called rank on the table: soft gold glow.
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final size = kartaCardSize(width);
    final suit = TextStyle(fontSize: width * 0.17, height: 1);
    final gold = selected || glow;
    return Semantics(
      label: 'Rank $rank',
      selected: selected,
      child: Container(
        width: size.width,
        height: size.height,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF6DA) : Colors.white,
          borderRadius: BorderRadius.circular(width * 0.12),
          border: Border.all(color: gold ? KartaPalette.gold : const Color(0xFFDADDE2), width: gold ? width * 0.05 : 1),
          boxShadow: [
            if (glow) BoxShadow(color: KartaPalette.gold.withValues(alpha: 0.55), blurRadius: width * 0.4, spreadRadius: 2),
            BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 5, offset: const Offset(0, 3)),
          ],
        ),
        child: Stack(alignment: Alignment.center, children: [
          Positioned(left: width * 0.09, top: width * 0.08, child: Text('♠', style: suit.copyWith(color: KartaPalette.ink))),
          Positioned(right: width * 0.09, top: width * 0.08, child: Text('♥', style: suit.copyWith(color: KartaPalette.red))),
          Positioned(left: width * 0.09, bottom: width * 0.08, child: Text('♦', style: suit.copyWith(color: KartaPalette.red))),
          Positioned(right: width * 0.09, bottom: width * 0.08, child: Text('♣', style: suit.copyWith(color: KartaPalette.ink))),
          Text(
            rank,
            style: TextStyle(
              color: KartaPalette.ink,
              fontSize: width * (rank == '10' ? 0.42 : 0.5),
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ]),
      ),
    );
  }
}

class KartaCardFace extends StatelessWidget {
  const KartaCardFace({super.key, required this.card, this.width = 64, this.highlight = false});
  final KartaCard card;
  final double width;

  /// Gold glow for the card that won the round.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final size = kartaCardSize(width);
    final color = card.suit.red ? KartaPalette.red : KartaPalette.ink;
    final corner = TextStyle(color: color, fontSize: width * 0.2, fontWeight: FontWeight.w800, height: 1);
    final face = ['J', 'Q', 'K'].contains(card.rank);
    return Semantics(
      label: '${card.rank} of ${card.suit.name}',
      child: Container(
        width: size.width,
        height: size.height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(width * 0.1),
          border: Border.all(color: highlight ? KartaPalette.gold : const Color(0xFFDADDE2), width: highlight ? 2.5 : 1),
          boxShadow: [
            if (highlight) BoxShadow(color: KartaPalette.gold.withValues(alpha: 0.7), blurRadius: 18, spreadRadius: 2),
            BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 6, offset: const Offset(0, 3)),
          ],
        ),
        child: Stack(children: [
          Positioned(
            left: width * 0.08,
            top: width * 0.07,
            child: Column(children: [Text(card.rank, style: corner), Text(card.suit.symbol, style: corner)]),
          ),
          Positioned(
            right: width * 0.08,
            bottom: width * 0.07,
            child: Transform.rotate(
              angle: math.pi,
              child: Column(children: [Text(card.rank, style: corner), Text(card.suit.symbol, style: corner)]),
            ),
          ),
          Center(
            child: face
                ? Container(
                    width: width * 0.5,
                    height: width * 0.66,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: color.withValues(alpha: 0.4)),
                      borderRadius: BorderRadius.circular(width * 0.06),
                      color: color.withValues(alpha: 0.06),
                    ),
                    child: Text(card.rank, style: TextStyle(color: color, fontSize: width * 0.34, fontWeight: FontWeight.w900)),
                  )
                : Text(card.suit.symbol, style: TextStyle(color: color, fontSize: width * 0.46, height: 1)),
          ),
        ]),
      ),
    );
  }
}

class KartaCardBack extends StatelessWidget {
  const KartaCardBack({super.key, this.width = 64});
  final double width;

  @override
  Widget build(BuildContext context) {
    final size = kartaCardSize(width);
    return Container(
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width * 0.1),
        border: Border.all(color: Colors.white, width: width * 0.05),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 6, offset: const Offset(0, 3))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(width * 0.06),
        child: CustomPaint(painter: _BackPainter()),
      ),
    );
  }
}

class _BackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [BrandColors.indigo, BrandColors.navy],
        ).createShader(rect),
    );
    // Gold lattice.
    final line = Paint()
      ..color = KartaPalette.gold.withValues(alpha: 0.22)
      ..strokeWidth = size.width * 0.02;
    final step = size.width / 5;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), line);
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), line);
    }
    // The F monogram in the middle.
    final mark = size.width * 0.62;
    canvas.save();
    canvas.translate((size.width - mark) / 2, (size.height - mark) / 2);
    const AppLogoPainter(tile: false).paint(canvas, Size.square(mark));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BackPainter oldDelegate) => false;
}

/// A card that arrives face down and flips face up (plays once on insert).
class KartaFlipIn extends StatelessWidget {
  const KartaFlipIn(
      {super.key, required this.card, this.width = 64, this.highlight = false, this.duration = const Duration(milliseconds: 420)});
  final KartaCard card;
  final double width;
  final bool highlight;
  final Duration duration;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          final angle = (1 - t) * math.pi;
          final showFace = angle < math.pi / 2;
          return Transform.translate(
            offset: Offset(0, -24 * (1 - t)),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(showFace ? angle : angle - math.pi),
              child: showFace ? KartaCardFace(card: card, width: width, highlight: highlight) : KartaCardBack(width: width),
            ),
          );
        },
      );
}

/// A card thrown by hand from the deck onto the felt.
///
/// It leaves the top of the deck face down with a quick push, flies on a low
/// arc toward its place, turning over and spinning a little in the air, then
/// lands with a short skid and settles at a slight, random tilt, the way a
/// card thrown with the thumb slides onto the cloth. [deckCenter] gives the
/// deck's position on screen; without it (or when the phone asks for less
/// motion) the card simply appears face up.
class KartaThrowIn extends StatefulWidget {
  const KartaThrowIn({
    super.key,
    required this.card,
    required this.deckCenter,
    this.width = 52,
    this.highlight = false,
    this.seed = 0,
    this.duration = const Duration(milliseconds: 600),
  });

  final KartaCard card;
  final Offset? Function() deckCenter;
  final double width;
  final bool highlight;

  /// Varies the final tilt from card to card.
  final int seed;
  final Duration duration;

  @override
  State<KartaThrowIn> createState() => _KartaThrowInState();
}

class _KartaThrowInState extends State<KartaThrowIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.duration);

  /// Deck centre minus my centre (where the flight starts, relative to me).
  Offset? _from;
  bool _measured = false;

  /// A small resting tilt, different for each card (about ±4°).
  late final double _tilt = (((widget.seed * 37) % 13) - 6) * 0.012;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _launch());
  }

  void _launch() {
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    final deck = widget.deckCenter();
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (box == null || !box.hasSize || deck == null || reduceMotion) {
      setState(() => _measured = true);
      _controller.value = 1;
      return;
    }
    final mine = box.localToGlobal(box.size.center(Offset.zero));
    setState(() {
      _from = deck - mine;
      _measured = true;
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final face = KartaCardFace(card: widget.card, width: widget.width, highlight: widget.highlight);
    // First frame: keep the place, invisible, until the deck is measured.
    if (!_measured) return Opacity(opacity: 0, child: face);
    final from = _from;
    if (from == null) return face;
    final back = KartaCardBack(width: widget.width);
    // Direction of travel, for the skid after landing.
    final length = from.distance;
    final travel = length == 0 ? Offset.zero : -from / length;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        // Flight (first 80 %): fast off the thumb, slowing as it reaches the cloth.
        final f = Curves.easeOutCubic.transform((t / 0.8).clamp(0.0, 1.0));
        // Landing (last 20 %): a short skid forward that dies out.
        final l = ((t - 0.8) / 0.2).clamp(0.0, 1.0);
        final skid = t < 0.8 ? 0.0 : math.sin(l * math.pi) * (1 - l) * widget.width * 0.16;
        // A low arc toward the viewer, highest mid-flight.
        final lift = math.sin(f * math.pi);
        final position = from * (1 - f) + travel * skid - Offset(0, widget.width * 0.45 * lift);
        // Spin: it leaves at the deck's tilt, turns in the air, and settles at
        // its own small tilt.
        final spin = -0.1 + (0.1 + _tilt) * f + 0.35 * lift;
        // Turn over in the air: back up until mid-flight, face up after.
        final turn = Curves.easeInOut.transform(((t - 0.08) / 0.55).clamp(0.0, 1.0));
        final angle = (1 - turn) * math.pi;
        final showFace = angle < math.pi / 2;
        return Transform.translate(
          offset: position,
          child: Transform.rotate(
            angle: spin,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..scaleByDouble(1 + 0.16 * lift, 1 + 0.16 * lift, 1, 1)
                ..rotateY(showFace ? angle : angle - math.pi),
              child: showFace ? face : back,
            ),
          ),
        );
      },
    );
  }
}

/// Hub/lobby art: three fanned cards on felt.
class KartaArt extends StatelessWidget {
  const KartaArt({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
        final w = constraints.biggest.shortestSide * 0.42;
        Widget card(Widget child, double angle, double dx) => Transform.translate(
              offset: Offset(dx * w, w * 0.08),
              child: Transform.rotate(angle: angle, alignment: Alignment.bottomCenter, child: child),
            );
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(colors: [KartaPalette.feltTop, KartaPalette.feltBottom], radius: 0.9),
          ),
          child: Center(
            child: Stack(alignment: Alignment.center, children: [
              card(KartaCardBack(width: w), -0.32, -0.42),
              card(KartaCardFace(card: const KartaCard('K', KartaSuit.hearts), width: w), 0.3, 0.42),
              card(KartaCardFace(card: const KartaCard('5', KartaSuit.spades), width: w, highlight: true), 0, 0),
            ]),
          ),
        );
      });
}
