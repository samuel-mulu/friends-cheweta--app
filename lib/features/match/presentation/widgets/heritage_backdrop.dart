import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:friends_game_app/features/match/domain/table_scene.dart';
import 'package:friends_game_app/features/match/presentation/widgets/table_backdrop.dart';

/// The game table behind the board: the game's own colour, and in the free
/// space above and below the board a scene that weaves the game into
/// Ethiopian everyday culture: the coffee ceremony (buna), the mesob basket or
/// the tilet cloth border, with this game's own pieces in it (Ludo tokens and
/// a die, Dama pieces, Karta cards). Or the classic dice pattern.
///
/// Drawn scenes stay flat and faint so the board reads first. A picture scene
/// fills the same full-screen layer behind the board (the board, seats and
/// controls stay on top, so Ludo, Dama and Karta are unchanged). Painted once
/// or decoded once: no animation while playing.
class HeritageBackdrop extends StatelessWidget {
  const HeritageBackdrop({super.key, required this.scene, required this.base, this.game = TableGame.ludo});
  final TableScene scene;

  /// The game's table colour (Ludo night, Dama wood, Karta felt).
  final Color base;
  final TableGame game;

  @override
  Widget build(BuildContext context) {
    final asset = scene.asset;
    if (asset != null) {
      return ColoredBox(
        color: base,
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          width: double.infinity,
          height: double.infinity,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => const SizedBox.expand(),
        ),
      );
    }
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: scene == TableScene.classic ? TableBackdrop(base: base) : HeritagePainter(scene: scene, base: base, game: game),
      ),
    );
  }
}

/// Paints one scene: a top tilet band in the game's colours and the scene
/// along the bottom, with the game's pieces.
class HeritagePainter extends CustomPainter {
  const HeritagePainter({required this.scene, required this.base, required this.game});
  final TableScene scene;
  final Color base;
  final TableGame game;

  /// The game's own colours: Ludo's four, Dama's wood and gold, Karta's felt
  /// and card colours.
  List<Color> get _accents => switch (game) {
        TableGame.ludo => const [Color(0xFFE53935), Color(0xFF1FA35A), Color(0xFFF5B800), Color(0xFF1E88E5)],
        TableGame.dama => const [Color(0xFFD4A23C), Color(0xFFB5652A), Color(0xFFF2CF7A), Color(0xFF8A4A22)],
        TableGame.karta => const [Color(0xFFFFC83D), Color(0xFFD32F2F), Color(0xFFF5F0E6), Color(0xFF2E9E6A)],
      };

  Paint _accent(int i, [double alpha = 0.22]) => Paint()..color = _accents[i % _accents.length].withValues(alpha: alpha);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    if (size.isEmpty) return;
    final w = size.width;
    final h = size.height;
    final u = math.min(w, 520) / 400; // one design unit, capped on tablets

    final ink = Paint()..color = Colors.white.withValues(alpha: 0.09);
    final faint = Paint()..color = Colors.white.withValues(alpha: 0.045);
    final cut = Paint()..color = base;

    _stars(canvas, size, u);
    _tiletBand(canvas, Offset(0, h * 0.145), w, 13 * u);

    // The scene: a fifth of the height (the free space under the board),
    // standing on the bottom edge.
    final sky = math.min(h * 0.2, w * 0.55);
    final ground = h;
    switch (scene) {
      case TableScene.buna:
        _buna(canvas, w, ground, sky, ink, faint, cut);
      case TableScene.mesob:
        _mesob(canvas, w, ground, sky, ink, faint, cut);
      case TableScene.tilet:
        _tiletScene(canvas, w, ground, sky, ink, cut);
      case TableScene.gondar:
      case TableScene.lalibela:
      case TableScene.axum:
      case TableScene.orbit:
      case TableScene.aurora:
      case TableScene.reef:
      case TableScene.neon:
      case TableScene.relic:
      case TableScene.classic:
        break;
    }
  }

  // ---- Shared ---------------------------------------------------------------

  /// A few faint stars at the very top (fixed positions).
  void _stars(Canvas canvas, Size size, double u) {
    final random = math.Random(7);
    final star = Paint()..color = Colors.white.withValues(alpha: 0.09);
    for (var i = 0; i < 18; i++) {
      canvas.drawCircle(Offset(random.nextDouble() * size.width, random.nextDouble() * size.height * 0.12), (0.8 + random.nextDouble()) * u, star);
    }
  }

  /// A tilet border (the woven edge of Ethiopian cloth) in the game's
  /// colours: fine lines, a row of woven diamonds and zigzags, a diamond
  /// rosette at the middle.
  void _tiletBand(Canvas canvas, Offset at, double width, double band) {
    final line = Paint()
      ..color = _accents[0].withValues(alpha: 0.2)
      ..strokeWidth = band * 0.09;
    canvas.drawLine(at, at + Offset(width, 0), line);
    canvas.drawLine(at + Offset(0, band), at + Offset(width, band), line);
    final mid = at.dy + band / 2;
    final step = band * 1.7;
    var i = 0;
    for (var x = step / 2; x < width; x += step, i++) {
      if ((x - width / 2).abs() < step) continue;
      final d = band * 0.34;
      final paint = _accent(i, 0.2);
      if (i.isEven) {
        canvas.drawPath(_diamond(Offset(x, mid), d), paint);
      } else {
        // Two small chevrons, like the woven zigzag.
        final z = Path()
          ..moveTo(x - d, mid - d * 0.5)
          ..lineTo(x, mid + d * 0.5)
          ..lineTo(x + d, mid - d * 0.5);
        canvas.drawPath(
          z,
          Paint()
            ..color = paint.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = band * 0.1,
        );
      }
    }
    // The middle: a diamond rosette (four diamonds around one).
    final c = Offset(width / 2, mid);
    final r = band * 0.3;
    canvas.drawPath(_diamond(c, r), _accent(0, 0.3));
    for (final (k, o) in [Offset(-1, 0), Offset(1, 0), Offset(0, -1), Offset(0, 1)].indexed) {
      canvas.drawPath(_diamond(c + o * r * 1.6, r * 0.55), _accent(k + 1, 0.26));
    }
  }

  Path _diamond(Offset c, double d) => Path()
    ..moveTo(c.dx, c.dy - d)
    ..lineTo(c.dx + d, c.dy)
    ..lineTo(c.dx, c.dy + d)
    ..lineTo(c.dx - d, c.dy)
    ..close();

  // ---- The game's pieces ----------------------------------------------------

  /// A Ludo token (a pin: round head on a cone).
  void _token(Canvas canvas, Offset foot, double s, Paint paint, Paint cut) {
    canvas.drawPath(
      Path()
        ..moveTo(foot.dx - s * 0.45, foot.dy)
        ..lineTo(foot.dx - s * 0.18, foot.dy - s * 0.75)
        ..lineTo(foot.dx + s * 0.18, foot.dy - s * 0.75)
        ..lineTo(foot.dx + s * 0.45, foot.dy)
        ..close(),
      paint,
    );
    canvas.drawCircle(foot - Offset(0, s * 0.95), s * 0.32, paint);
    canvas.drawCircle(foot - Offset(0, s * 0.95), s * 0.12, cut);
  }

  /// A die showing five.
  void _die(Canvas canvas, Offset center, double s, double angle, Paint paint, Paint cut) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s, height: s), Radius.circular(s * 0.22)), paint);
    for (final p in const [Offset(-0.25, -0.25), Offset(0.25, -0.25), Offset(0, 0), Offset(-0.25, 0.25), Offset(0.25, 0.25)]) {
      canvas.drawCircle(p * s, s * 0.08, cut);
    }
    canvas.restore();
  }

  /// A Dama piece (a disc with a ring).
  void _damaPiece(Canvas canvas, Offset c, double r, Paint paint, Paint cut) {
    canvas.drawCircle(c, r, paint);
    canvas.drawCircle(
      c,
      r * 0.62,
      Paint()
        ..color = cut.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.12,
    );
  }

  /// A playing card, tilted, with a woven tilet stripe across its back.
  void _card(Canvas canvas, Offset c, double cw, double angle, Paint paint, Paint stripe, Paint cut) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    final rect = Rect.fromCenter(center: Offset.zero, width: cw, height: cw * 1.4);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(cw * 0.12)), paint);
    canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: cw * 0.8, height: cw * 0.16), stripe);
    canvas.drawPath(_diamond(Offset.zero, cw * 0.12), cut);
    canvas.restore();
  }

  /// This game's pieces in a little group standing at [foot]; [extra] adds
  /// the die (Ludo) or a crowned stack (Dama) to the right of the group.
  void _pieces(Canvas canvas, Offset foot, double s, Paint ink, Paint cut, {bool extra = true}) {
    switch (game) {
      case TableGame.ludo:
        for (var i = 0; i < 4; i++) {
          _token(canvas, foot + Offset((i - 1.5) * s * 0.62, 0), s * 0.55, _accent(i, 0.28), cut);
        }
        if (extra) _die(canvas, foot + Offset(s * 1.45, -s * 0.28), s * 0.46, 0.25, ink, cut);
      case TableGame.dama:
        for (var i = 0; i < 4; i++) {
          final light = i.isEven;
          _damaPiece(canvas, foot + Offset((i - 1.5) * s * 0.62, -s * 0.26), s * 0.26, light ? _accent(2, 0.26) : _accent(3, 0.32), cut);
        }
        if (extra) {
          // A short stack, like a crowned piece.
          _damaPiece(canvas, foot + Offset(s * 1.45, -s * 0.26), s * 0.26, _accent(0, 0.3), cut);
          _damaPiece(canvas, foot + Offset(s * 1.45, -s * 0.48), s * 0.26, _accent(0, 0.3), cut);
        }
      case TableGame.karta:
        for (var i = 0; i < 3; i++) {
          _card(canvas, foot + Offset((i - 1) * s * 0.42, -s * 0.5), s * 0.5, (i - 1) * 0.32, i == 1 ? _accent(2, 0.22) : ink, _accent(1, 0.28), cut);
        }
    }
  }

  // ---- Scenes ---------------------------------------------------------------

  /// Buna: the coffee ceremony. A clay jebena with steam rising, sini cups on
  /// the rekebot tray (in the game's colours), and the game's pieces beside it.
  void _buna(Canvas canvas, double w, double ground, double sky, Paint ink, Paint faint, Paint cut) {
    // The grass mat (getaba) the ceremony sits on.
    for (var i = 0; i < 4; i++) {
      final y = ground - sky * 0.05 - i * sky * 0.035;
      canvas.drawRect(Rect.fromLTWH(w * 0.08, y, w * 0.84, sky * 0.012), faint);
    }
    // The jebena: round clay body, long neck, spout and handle.
    final jx = w * 0.46;
    final r = sky * 0.27;
    final body = Offset(jx, ground - sky * 0.08 - r);
    canvas.drawRect(Rect.fromCenter(center: Offset(jx, ground - sky * 0.06), width: r * 1.1, height: sky * 0.06), ink); // stand
    canvas.drawCircle(body, r, ink);
    final neckTop = body.dy - r - sky * 0.36;
    canvas.drawRect(Rect.fromLTRB(jx - r * 0.17, neckTop, jx + r * 0.17, body.dy - r * 0.6), ink);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(jx, neckTop), width: r * 0.55, height: r * 0.16), Radius.circular(r * 0.08)), ink);
    canvas.drawPath(
      Path()
        ..moveTo(jx + r * 0.6, body.dy - r * 0.55)
        ..lineTo(jx + r * 1.35, body.dy - r * 1.25)
        ..lineTo(jx + r * 1.42, body.dy - r * 1.12)
        ..lineTo(jx + r * 0.8, body.dy - r * 0.25)
        ..close(),
      ink,
    ); // spout
    canvas.drawArc(
      Rect.fromLTRB(jx - r * 1.0, neckTop + r * 0.3, jx - r * 0.1, body.dy - r * 0.1),
      math.pi / 2,
      math.pi,
      false,
      Paint()
        ..color = ink.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.12,
    ); // handle
    // A woven band around the body in the game's colours.
    for (var i = 0; i < 5; i++) {
      final a = -math.pi * 0.85 + i * math.pi * 0.32;
      canvas.drawPath(_diamond(body + Offset(math.cos(a), math.sin(a) * 0.35) * r * 0.82, r * 0.11), _accent(i, 0.3));
    }
    // Steam (or incense) curling up.
    final steam = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = sky * 0.02
      ..strokeCap = StrokeCap.round;
    for (final dx in [-0.1, 0.12]) {
      final x = jx + r * dx;
      canvas.drawPath(
        Path()
          ..moveTo(x, neckTop - sky * 0.04)
          ..cubicTo(x - sky * 0.08, neckTop - sky * 0.14, x + sky * 0.08, neckTop - sky * 0.22, x, neckTop - sky * 0.32),
        steam,
      );
    }
    // The rekebot tray with sini cups in the game's colours.
    final tx = w * 0.8;
    final ty = ground - sky * 0.1;
    canvas.drawRect(Rect.fromCenter(center: Offset(tx, ty), width: sky * 0.8, height: sky * 0.06), ink);
    canvas.drawRect(Rect.fromLTWH(tx - sky * 0.36, ty, sky * 0.05, sky * 0.1), ink);
    canvas.drawRect(Rect.fromLTWH(tx + sky * 0.31, ty, sky * 0.05, sky * 0.1), ink);
    for (var i = 0; i < 4; i++) {
      final cx = tx + (i - 1.5) * sky * 0.17;
      final top = ty - sky * 0.03 - sky * 0.13;
      canvas.drawPath(
        Path()
          ..moveTo(cx - sky * 0.07, top)
          ..lineTo(cx + sky * 0.07, top)
          ..lineTo(cx + sky * 0.045, ty - sky * 0.03)
          ..lineTo(cx - sky * 0.045, ty - sky * 0.03)
          ..close(),
        _accent(i, 0.3),
      );
    }
    // The game's own pieces on the mat, at the left (clear of the edge).
    final s = sky * 0.28;
    _pieces(canvas, Offset(math.max(w * 0.17, s * 1.5), ground - sky * 0.1), s, ink, cut, extra: false);
  }

  /// Mesob: the woven basket with its pointed lid, banded in the game's
  /// colours, between round woven plates.
  void _mesob(Canvas canvas, double w, double ground, double sky, Paint ink, Paint faint, Paint cut) {
    final cx = w / 2;
    final bw = sky * 0.62; // bowl width
    final footTop = ground - sky * 0.32;
    final bowlTop = ground - sky * 0.55;
    // Foot (flared) and bowl.
    canvas.drawPath(
      Path()
        ..moveTo(cx - bw * 0.42, ground)
        ..lineTo(cx - bw * 0.22, footTop)
        ..lineTo(cx + bw * 0.22, footTop)
        ..lineTo(cx + bw * 0.42, ground)
        ..close(),
      ink,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx - bw * 0.22, footTop)
        ..quadraticBezierTo(cx - bw * 0.62, bowlTop + sky * 0.08, cx - bw * 0.5, bowlTop)
        ..lineTo(cx + bw * 0.5, bowlTop)
        ..quadraticBezierTo(cx + bw * 0.62, bowlTop + sky * 0.08, cx + bw * 0.22, footTop)
        ..close(),
      ink,
    );
    // The pointed lid.
    final tip = ground - sky * 1.0;
    canvas.drawPath(
      Path()
        ..moveTo(cx - bw * 0.5, bowlTop)
        ..quadraticBezierTo(cx - bw * 0.2, bowlTop - sky * 0.12, cx, tip)
        ..quadraticBezierTo(cx + bw * 0.2, bowlTop - sky * 0.12, cx + bw * 0.5, bowlTop)
        ..close(),
      ink,
    );
    canvas.drawCircle(Offset(cx, tip), sky * 0.03, _accent(0, 0.35));
    // Woven bands: rows of small triangles in the game's colours.
    void band(double y, double halfWidth, int colour) {
      final n = (halfWidth * 2 / (sky * 0.07)).floor().clamp(3, 14);
      final step = halfWidth * 2 / n;
      for (var i = 0; i < n; i++) {
        final x = cx - halfWidth + step * (i + 0.5);
        canvas.drawPath(
          Path()
            ..moveTo(x - step * 0.4, y + step * 0.3)
            ..lineTo(x, y - step * 0.3)
            ..lineTo(x + step * 0.4, y + step * 0.3)
            ..close(),
          _accent(colour + i, 0.3),
        );
      }
    }

    band(bowlTop + sky * 0.1, bw * 0.42, 0);
    band(bowlTop - sky * 0.1, bw * 0.34, 1);
    band(bowlTop - sky * 0.25, bw * 0.2, 2);
    // Round woven plates on either side (concentric rings, coloured).
    for (final (k, x) in [w * 0.17, w * 0.83].indexed) {
      final c = Offset(x, ground - sky * 0.42);
      final pr = sky * 0.3;
      canvas.drawCircle(c, pr, faint);
      for (var ring = 0; ring < 3; ring++) {
        canvas.drawCircle(
          c,
          pr * (0.85 - ring * 0.25),
          Paint()
            ..color = _accents[(k * 2 + ring) % _accents.length].withValues(alpha: 0.24)
            ..style = PaintingStyle.stroke
            ..strokeWidth = pr * 0.08,
        );
      }
      // The game's piece at the plate's heart.
      switch (game) {
        case TableGame.ludo:
          _token(canvas, c + Offset(0, pr * 0.32), pr * 0.5, _accent(k * 2, 0.4), cut);
        case TableGame.dama:
          _damaPiece(canvas, c, pr * 0.22, _accent(k == 0 ? 2 : 3, 0.4), cut);
        case TableGame.karta:
          _card(canvas, c, pr * 0.38, k == 0 ? -0.2 : 0.2, _accent(2, 0.3), _accent(1, 0.35), cut);
      }
    }
  }

  /// Tilet: a wide woven cloth border along the bottom, stripes, zigzags and
  /// diamonds in the game's colours, with the game's pieces resting on it.
  void _tiletScene(Canvas canvas, double w, double ground, double sky, Paint ink, Paint cut) {
    final top = ground - sky * 0.5;
    canvas.drawRect(Rect.fromLTWH(0, top, w, sky * 0.5), Paint()..color = Colors.white.withValues(alpha: 0.05));
    // Stripes.
    for (final (i, f) in [0.04, 0.16, 0.36, 0.46].indexed) {
      canvas.drawRect(Rect.fromLTWH(0, top + sky * f, w, sky * 0.022), _accent(i, 0.26));
    }
    // A row of diamonds and a zigzag between the stripes.
    final step = sky * 0.16;
    var i = 0;
    for (var x = step / 2; x < w; x += step, i++) {
      canvas.drawPath(_diamond(Offset(x, top + sky * 0.26), sky * 0.06), _accent(i, 0.3));
      canvas.drawPath(_diamond(Offset(x, top + sky * 0.26), sky * 0.022), cut);
    }
    final zig = Path()..moveTo(0, top + sky * 0.105);
    for (var x = 0.0, up = true; x < w + step; x += step / 2, up = !up) {
      zig.lineTo(x, top + sky * (up ? 0.08 : 0.13));
    }
    canvas.drawPath(
      zig,
      Paint()
        ..color = _accents[2].withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = sky * 0.018,
    );
    // Fringe along the bottom edge of the cloth.
    final fringe = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = sky * 0.012;
    for (var x = sky * 0.04; x < w; x += sky * 0.05) {
      canvas.drawLine(Offset(x, ground - sky * 0.035), Offset(x, ground), fringe);
    }
    // The game's pieces resting on the cloth, on both sides.
    _pieces(canvas, Offset(w * 0.24, top - sky * 0.02), sky * 0.34, ink, cut);
    if (game == TableGame.karta) {
      _pieces(canvas, Offset(w * 0.78, top - sky * 0.02), sky * 0.34, ink, cut);
    } else {
      _die(canvas, Offset(w * 0.74, top - sky * 0.2), sky * 0.17, -0.3, ink, cut);
      if (game == TableGame.dama) {
        _damaPiece(canvas, Offset(w * 0.84, top - sky * 0.1), sky * 0.09, _accent(2, 0.3), cut);
      } else {
        _token(canvas, Offset(w * 0.84, top - sky * 0.01), sky * 0.18, _accent(3, 0.3), cut);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HeritagePainter old) => old.scene != scene || old.base != base || old.game != game;
}
