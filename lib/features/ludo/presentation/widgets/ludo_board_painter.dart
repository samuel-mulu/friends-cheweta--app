import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';
import 'package:friends_game_app/features/ludo/presentation/widgets/ludo_board_geometry.dart';

/// Static classic board, flat and bright with thin dark lines: coloured yards
/// with a white square and four pockets, coloured home lanes with a small arrow
/// before each, coloured start squares, starred safe squares, and the
/// four-triangle home. Tokens are painted in a separate
/// layer, so this is drawn once (shouldRepaint is false).
class LudoBoardPainter extends CustomPainter {
  const LudoBoardPainter();

  static const _cell = Color(0xFFFFFFFF);
  static const _line = Color(0xFF26324A);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / LudoBoardGeometry.gridSize;
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, cell * 0.035)
      ..color = _line;
    final fill = Paint();

    final board = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(8));
    canvas.drawRRect(board, Paint()..color = _cell);

    _yard(canvas, cell, 0, 0, LudoColor.red);
    _yard(canvas, cell, 9, 0, LudoColor.green);
    _yard(canvas, cell, 9, 9, LudoColor.yellow);
    _yard(canvas, cell, 0, 9, LudoColor.blue);

    // Track and home lanes.
    final laneColor = <String, Color>{
      for (final entry in LudoBoardGeometry.homePaths.entries)
        for (final grid in entry.value) '${grid.row}:${grid.column}': entry.key.boardColor,
    };
    for (final grid in [...LudoBoardGeometry.track, for (final lane in LudoBoardGeometry.homePaths.values) ...lane]) {
      final rect = Rect.fromLTWH(grid.column * cell, grid.row * cell, cell, cell);
      fill.color = laneColor['${grid.row}:${grid.column}'] ?? _cell;
      canvas.drawRect(rect, fill);
      canvas.drawRect(rect, gridPaint);
    }

    // Start squares in the owner's colour; a small arrow on the square before
    // each home lane points into it.
    for (final color in LudoColor.values) {
      final from = LudoBoardGeometry.track[color.startIndex];
      final rect = Rect.fromLTWH(from.column * cell, from.row * cell, cell, cell);
      canvas.drawRect(rect, fill..color = color.boardColor);
      canvas.drawRect(rect, gridPaint);
      final door = LudoBoardGeometry.track[(color.startIndex + 50) % 52];
      final lane = LudoBoardGeometry.homePaths[color]!.first;
      _arrow(
        canvas,
        Offset((door.column + .5) * cell, (door.row + .5) * cell),
        Offset((lane.column - door.column).toDouble(), (lane.row - door.row).toDouble()),
        cell,
        color.boardColor,
      );
    }

    // Safe squares (not starts): star in the color of that arm.
    for (final index in LudoBoardGeometry.safeGlobalSquares) {
      if (index % 13 == 0) continue;
      final grid = LudoBoardGeometry.track[index];
      final owner = LudoColor.values[(index ~/ 13) % 4];
      final center = Offset((grid.column + .5) * cell, (grid.row + .5) * cell);
      canvas.drawPath(_star(center, cell * 0.34, cell * 0.15), fill..color = owner.boardColor);
    }

    _home(canvas, cell, gridPaint);

    canvas.drawRRect(
      board.deflate(cell * 0.03),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, cell * 0.06)
        ..color = _line,
    );
  }

  void _yard(Canvas canvas, double cell, int col, int row, LudoColor color) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, cell * 0.035)
      ..color = _line;
    final outer = Rect.fromLTWH(col * cell, row * cell, 6 * cell, 6 * cell);
    canvas.drawRect(outer, Paint()..color = color.boardColor);
    canvas.drawRect(outer, line);
    final inset = Rect.fromLTWH((col + 1) * cell, (row + 1) * cell, 4 * cell, 4 * cell);
    canvas.drawRect(inset, Paint()..color = _cell);
    canvas.drawRect(inset, line);
    for (final local in LudoBoardGeometry.yardPockets) {
      final center = Offset((col + local.dx) * cell, (row + local.dy) * cell);
      canvas.drawCircle(center, cell * LudoBoardGeometry.yardPocket, Paint()..color = color.boardColor);
      canvas.drawCircle(center, cell * LudoBoardGeometry.yardPocket, line);
    }
  }

  void _home(Canvas canvas, double cell, Paint line) {
    final l = 6 * cell, t = 6 * cell, r = 9 * cell, b = 9 * cell;
    final c = Offset(7.5 * cell, 7.5 * cell);
    final triangles = <(LudoColor, List<Offset>)>[
      (LudoColor.red, [Offset(l, t), Offset(l, b), c]),
      (LudoColor.green, [Offset(l, t), Offset(r, t), c]),
      (LudoColor.yellow, [Offset(r, t), Offset(r, b), c]),
      (LudoColor.blue, [Offset(l, b), Offset(r, b), c]),
    ];
    for (final (color, points) in triangles) {
      final path = Path()..addPolygon(points, true);
      canvas.drawPath(path, Paint()..color = color.boardColor);
      canvas.drawPath(path, line);
    }
  }

  /// A thin line arrow along [d] (one of the four directions).
  void _arrow(Canvas canvas, Offset center, Offset d, double cell, Color color) {
    final n = Offset(-d.dy, d.dx);
    final tip = center + d * cell * 0.2;
    final path = Path()
      ..moveTo((center - d * cell * 0.2).dx, (center - d * cell * 0.2).dy)
      ..lineTo(tip.dx, tip.dy);
    for (final side in const [1.0, -1.0]) {
      final wing = tip - d * cell * 0.13 + n * cell * 0.11 * side;
      path
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(wing.dx, wing.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, cell * 0.055)
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  Path _star(Offset center, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = center + Offset(radius * math.cos(angle), radius * math.sin(angle));
      i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant LudoBoardPainter oldDelegate) => false;
}
