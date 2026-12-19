import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:friends_game_app/core/theme/app_colors.dart';
import 'package:friends_game_app/core/theme/app_type.dart';
import 'package:friends_game_app/core/widgets/app_logo.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_accent.dart';
import 'package:friends_game_app/features/game_hub/presentation/widgets/game_grid.dart';
import 'package:friends_game_app/l10n/l10n.dart';

/// Home's games: the first live game as one big card, the others as tiles two
/// across. Each in its game's own deep colour with a drawn picture.
class HomeGameCards extends StatelessWidget {
  const HomeGameCards({super.key});

  @override
  Widget build(BuildContext context) {
    final games = liveGames;
    if (games.isEmpty) return const SizedBox.shrink();
    final rest = games.skip(1).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HomeGameCard(entry: games.first, hero: true),
      for (var i = 0; i < rest.length; i += 2) ...[
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: HomeGameCard(entry: rest[i])),
            const SizedBox(width: 12),
            Expanded(child: i + 1 < rest.length ? HomeGameCard(entry: rest[i + 1]) : const SizedBox.shrink()),
          ]),
        ),
      ],
    ]);
  }
}

/// One live game: its deep colour, its picture, its name. The big card (the
/// first game) also has its line and a gold Play.
class HomeGameCard extends StatelessWidget {
  const HomeGameCard({super.key, required this.entry, this.hero = false});
  final GameCatalogEntry entry;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final accent = GameAccent.of(entry.code);
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final height = (hero ? 200.0 : 164.0) * textScale.clamp(1.0, 1.3);
    final ink = Color.lerp(accent.deep, Colors.white, 0.92)!;
    return Semantics(
      button: true,
      label: context.l10n.gamePlay(entry.name),
      excludeSemantics: true,
      child: Material(
        color: accent.deep,
        borderRadius: BorderRadius.circular(hero ? 24 : 22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(entry.route!),
          child: SizedBox(
            height: height,
            child: LayoutBuilder(builder: (context, box) {
              // The big Ludo card: the whole board on the right, the words beside it.
              final board = hero && entry.code == 'LUDO' ? _Art.boardSize(box.maxWidth, height) : null;
              return Stack(children: [
                Positioned.fill(child: ExcludeSemantics(child: _Art(code: entry.code, hero: hero))),
                Positioned(
                  left: hero ? 20 : 16,
                  top: hero ? 20 : null,
                  bottom: hero ? 20 : 16,
                  right: board != null ? board + 28 : (hero ? 120 : 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: hero ? MainAxisAlignment.start : MainAxisAlignment.end,
                    children: [
                      Text(entry.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.display(size: hero ? 38 : 28, color: ink, height: hero ? 40 : 30)),
                      const SizedBox(height: 6),
                      Text(
                        entry.tagline,
                        maxLines: hero ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.ui(size: hero ? 14 : 13, weight: FontWeight.w600, color: ink.withValues(alpha: 0.78)),
                      ),
                      if (hero) ...[
                        const Spacer(),
                        Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(color: AppColors.goldOnLight, borderRadius: BorderRadius.circular(14)),
                          // Large text or long words: the label shrinks, never spills.
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Text(context.l10n.playButton, maxLines: 1, style: AppType.display(size: 19, color: AppColors.onGold)),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right_rounded, size: 22, color: AppColors.onGold),
                            ]),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}

/// The drawn picture in a card's corner: a Ludo board and a die, Dama
/// pieces, or two playing cards. Flat shapes with a soft shadow.
class _Art extends StatelessWidget {
  const _Art({required this.code, required this.hero});
  final String code;
  final bool hero;

  static const _ivory = Color(0xFFFBF9F4);
  static const _shadow = [BoxShadow(color: Color(0x59000000), blurRadius: 14, offset: Offset(0, 6))];

  @override
  Widget build(BuildContext context) => switch (code) {
        'DAMA' => _dama(),
        'KARTA' => _karta(),
        _ => _ludo(hero),
      };

  /// The big card's Ludo board: as large as fits, whole, beside the words.
  static double boardSize(double width, double height) => [height - 36, width * 0.40, 156.0].reduce((a, b) => a < b ? a : b);

  Widget _ludo(bool hero) => LayoutBuilder(builder: (context, box) {
        final size = hero ? boardSize(box.maxWidth, box.maxHeight) : 96.0;
        final top = hero ? (box.maxHeight - size) / 2 : 12.0;
        final right = hero ? 18.0 : 12.0;
        return Stack(clipBehavior: Clip.none, children: [
          Positioned(
            right: right,
            top: top,
            child: Transform.rotate(
              angle: -0.07,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(size * 0.07), boxShadow: _shadow),
                child: CustomPaint(painter: _LudoBoardPainter(radius: size * 0.07)),
              ),
            ),
          ),
          // A die resting on the board's corner.
          if (hero)
            Positioned(
              right: right - 10,
              top: top + size - 30,
              child: Transform.rotate(
                angle: 0.32,
                child: Container(
                  width: 42,
                  height: 42,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: _ivory, borderRadius: BorderRadius.circular(11), boxShadow: _shadow),
                  child: const _Pips(),
                ),
              ),
            ),
        ]);
      });

  Widget _dama() {
    Widget piece(double size, Color fill, Color rim, Color ring) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: fill, shape: BoxShape.circle, boxShadow: _shadow, border: Border(bottom: BorderSide(color: rim, width: 5))),
          padding: EdgeInsets.all(size * 0.19),
          child: Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ring, width: 3))),
        );
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(right: -18, top: -14, child: piece(96, const Color(0xFF9A6233), const Color(0xFF6E4321), const Color(0xFFC08A55))),
      Positioned(right: 46, top: 26, child: piece(58, const Color(0xFF2B211B), const Color(0xFF17110D), const Color(0xFF5A4A40))),
    ]);
  }

  Widget _karta() {
    Widget card(double angle, String rank, Color ink, {bool heart = false}) => Transform.rotate(
          angle: angle,
          child: Container(
            width: 50,
            height: 72,
            padding: const EdgeInsets.fromLTRB(7, 4, 7, 4),
            decoration: BoxDecoration(color: _ivory, borderRadius: BorderRadius.circular(9), boxShadow: _shadow),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(rank, style: AppType.display(size: 16, color: ink)),
              if (heart) Expanded(child: Center(child: Icon(Icons.favorite_rounded, size: 18, color: ink))),
            ]),
          ),
        );
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(right: 30, top: 12, child: card(-0.21, 'K', const Color(0xFF2B2B2B))),
      Positioned(right: -2, top: 20, child: card(0.17, 'A', const Color(0xFFC62828), heart: true)),
    ]);
  }
}

/// A small Ludo board: the four coloured yards with their tokens, the white
/// paths with each colour's start and home lane, and the coloured centre.
class _LudoBoardPainter extends CustomPainter {
  const _LudoBoardPainter({required this.radius});
  final double radius;

  static const _ivory = Color(0xFFFBF9F4);
  static const _line = Color(0xFFD8D1C3);
  // Clockwise from the top left, as on the board in a match.
  static const _red = BrandColors.red;
  static const _green = BrandColors.green;
  static const _yellow = BrandColors.yellow;
  static const _blue = BrandColors.blue;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width / 15;
    final fill = Paint();
    Rect cell(int row, int col) => Rect.fromLTWH(col * c, row * c, c, c);

    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    canvas.drawRect(Offset.zero & size, fill..color = _ivory);

    // The paths: a 3-wide cross, cell by cell.
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = c * 0.07
      ..color = _line;
    for (var row = 0; row < 15; row++) {
      for (var col = 0; col < 15; col++) {
        final onCross = (col >= 6 && col <= 8) != (row >= 6 && row <= 8);
        if (onCross) canvas.drawRect(cell(row, col), grid);
      }
    }
    // Each colour's start cell and home lane.
    void lane(Color color, List<(int, int)> cells) {
      for (final (row, col) in cells) {
        canvas.drawRect(cell(row, col).deflate(c * 0.04), fill..color = color);
      }
    }

    lane(_red, [(6, 1), for (var col = 1; col <= 5; col++) (7, col)]);
    lane(_green, [(1, 8), for (var row = 1; row <= 5; row++) (row, 7)]);
    lane(_yellow, [(8, 13), for (var col = 9; col <= 13; col++) (7, col)]);
    lane(_blue, [(13, 6), for (var row = 9; row <= 13; row++) (row, 7)]);

    // The yards, each with four tokens on an ivory pad.
    void yard(Color color, double left, double top) {
      canvas.drawRect(Rect.fromLTWH(left, top, 6 * c, 6 * c), fill..color = color);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left + c, top + c, 4 * c, 4 * c), Radius.circular(c * 0.7)), fill..color = _ivory);
      for (final (dx, dy) in const [(2.0, 2.0), (4.0, 2.0), (2.0, 4.0), (4.0, 4.0)]) {
        final centre = Offset(left + dx * c, top + dy * c);
        canvas.drawCircle(centre, c * 0.72, fill..color = color);
        canvas.drawCircle(centre, c * 0.3, fill..color = _ivory.withValues(alpha: 0.85));
      }
    }

    yard(_red, 0, 0);
    yard(_green, 9 * c, 0);
    yard(_yellow, 9 * c, 9 * c);
    yard(_blue, 0, 9 * c);

    // Home: four triangles meeting in the middle, each by its own lane.
    final mid = Offset(7.5 * c, 7.5 * c);
    void home(Color color, Offset a, Offset b) => canvas.drawPath(
          Path()
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy)
            ..lineTo(mid.dx, mid.dy)
            ..close(),
          fill..color = color,
        );
    home(_red, Offset(6 * c, 6 * c), Offset(6 * c, 9 * c));
    home(_green, Offset(6 * c, 6 * c), Offset(9 * c, 6 * c));
    home(_yellow, Offset(9 * c, 6 * c), Offset(9 * c, 9 * c));
    home(_blue, Offset(6 * c, 9 * c), Offset(9 * c, 9 * c));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LudoBoardPainter old) => old.radius != radius;
}

/// A die showing five.
class _Pips extends StatelessWidget {
  const _Pips();

  @override
  Widget build(BuildContext context) {
    Widget pip(bool on) => Expanded(
          child: Center(
            child: on
                ? Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF16264F), shape: BoxShape.circle))
                : const SizedBox.shrink(),
          ),
        );
    Widget row(List<bool> on) => Expanded(child: Row(children: [for (final p in on) pip(p)]));
    return Column(children: [
      row(const [true, false, true]),
      row(const [false, true, false]),
      row(const [true, false, true]),
    ]);
  }
}
