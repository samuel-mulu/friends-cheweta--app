import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_board_spec.dart';
import 'package:friends_game_app/features/ludo/domain/ludo_visual_models.dart';

class LudoGridCell {
  const LudoGridCell(this.row, this.column);
  final int row;
  final int column;
}

/// 15×15 grid geometry. Progress thresholds (where the track ends and the home
/// column begins) come from the match's [LudoBoardSpec], never from literals.
abstract final class LudoBoardGeometry {
  static const gridSize = 15;
  static const safeGlobalSquares = LudoBoardSpec.safeGlobalSquares;

  /// Token size in cells: one size for every colour, everywhere and always (in
  /// the yard, on the path, moving, movable). Its head is about a square wide.
  static const token = 1.75;

  /// Radius of a yard pocket, in cells.
  static const yardPocket = 0.5;

  /// Yard pocket centres, in cells from the yard's corner.
  static const yardPockets = <Offset>[Offset(2, 2), Offset(4, 2), Offset(2, 4), Offset(4, 4)];

  /// The shared loop, clockwise from RED's start square (6,1). GREEN starts at
  /// index 13, YELLOW at 26, BLUE at 39. Index 50 is RED's door square (7,0);
  /// index 51 (6,0) is the cell just before RED's start.
  static const track = <LudoGridCell>[
    LudoGridCell(6, 1), LudoGridCell(6, 2), LudoGridCell(6, 3), LudoGridCell(6, 4), LudoGridCell(6, 5),
    LudoGridCell(5, 6), LudoGridCell(4, 6), LudoGridCell(3, 6), LudoGridCell(2, 6), LudoGridCell(1, 6),
    LudoGridCell(0, 6), LudoGridCell(0, 7), LudoGridCell(0, 8),
    LudoGridCell(1, 8), LudoGridCell(2, 8), LudoGridCell(3, 8), LudoGridCell(4, 8), LudoGridCell(5, 8),
    LudoGridCell(6, 9), LudoGridCell(6, 10), LudoGridCell(6, 11), LudoGridCell(6, 12), LudoGridCell(6, 13),
    LudoGridCell(6, 14), LudoGridCell(7, 14), LudoGridCell(8, 14),
    LudoGridCell(8, 13), LudoGridCell(8, 12), LudoGridCell(8, 11), LudoGridCell(8, 10), LudoGridCell(8, 9),
    LudoGridCell(9, 8), LudoGridCell(10, 8), LudoGridCell(11, 8), LudoGridCell(12, 8), LudoGridCell(13, 8),
    LudoGridCell(14, 8), LudoGridCell(14, 7), LudoGridCell(14, 6),
    LudoGridCell(13, 6), LudoGridCell(12, 6), LudoGridCell(11, 6), LudoGridCell(10, 6), LudoGridCell(9, 6),
    LudoGridCell(8, 5), LudoGridCell(8, 4), LudoGridCell(8, 3), LudoGridCell(8, 2), LudoGridCell(8, 1),
    LudoGridCell(8, 0), LudoGridCell(7, 0), LudoGridCell(6, 0),
  ];

  static const homePaths = <LudoColor, List<LudoGridCell>>{
    LudoColor.red: [
      LudoGridCell(7, 1), LudoGridCell(7, 2), LudoGridCell(7, 3), LudoGridCell(7, 4), LudoGridCell(7, 5),
    ],
    LudoColor.green: [
      LudoGridCell(1, 7), LudoGridCell(2, 7), LudoGridCell(3, 7), LudoGridCell(4, 7), LudoGridCell(5, 7),
    ],
    LudoColor.yellow: [
      LudoGridCell(7, 13), LudoGridCell(7, 12), LudoGridCell(7, 11), LudoGridCell(7, 10), LudoGridCell(7, 9),
    ],
    LudoColor.blue: [
      LudoGridCell(13, 7), LudoGridCell(12, 7), LudoGridCell(11, 7), LudoGridCell(10, 7), LudoGridCell(9, 7),
    ],
  };

  /// Logical cell key for stacking (base tokens use unique keys so yard layout stays clean).
  static String occupancyKey({
    required LudoColor color,
    required int progress,
    required String tokenId,
    LudoBoardSpec board = LudoBoardSpec.standard,
  }) {
    if (progress < 0) return 'base-$tokenId';
    final square = board.globalSquare(color, progress);
    if (square != null) return 'track-$square';
    if (board.isHome(progress)) return 'home-${color.name}-$progress';
    return 'finish-${color.name}';
  }

  static Offset tokenCenter({
    required LudoColor color,
    required int progress,
    required int baseIndex,
    required double boardSize,
    LudoBoardSpec board = LudoBoardSpec.standard,
    int stackIndex = 0,
    int stackCount = 1,
  }) {
    final cell = boardSize / gridSize;
    Offset center;

    if (progress < 0) {
      // Yard uses designated pocket spots — no track stacking.
      return _baseCenter(color, baseIndex, cell);
    }
    final square = board.globalSquare(color, progress);
    if (square != null) {
      final grid = track[square % track.length];
      center = Offset((grid.column + .5) * cell, (grid.row + .5) * cell);
    } else if (board.isHome(progress)) {
      final path = homePaths[color]!;
      final index = (progress - board.homeStart).clamp(0, path.length - 1).toInt();
      final grid = path[index];
      center = Offset((grid.column + .5) * cell, (grid.row + .5) * cell);
    } else {
      center = _finishCenter(color, cell);
    }

    return center + stackOffset(stackIndex: stackIndex, stackCount: stackCount, cellSize: cell);
  }

  /// Distinct offsets for 2 or more tokens sharing a cell.
  static Offset stackOffset({
    required int stackIndex,
    required int stackCount,
    required double cellSize,
  }) {
    if (stackCount <= 1 || stackIndex < 0) return Offset.zero;
    final o = cellSize * 0.27; // in step with [token]
    if (stackCount == 2) {
      return stackIndex == 0 ? Offset(-o, -o * 0.25) : Offset(o, o * 0.25);
    }
    if (stackCount == 3) {
      return switch (stackIndex.clamp(0, 2)) {
        0 => Offset(0, -o * 0.95),
        1 => Offset(-o, o * 0.55),
        _ => Offset(o, o * 0.55),
      };
    }
    if (stackCount > 4) {
      // Crowded (tokens never block): a ring, so each pin still shows.
      final angle = -math.pi / 2 + stackIndex * 2 * math.pi / stackCount;
      return Offset(math.cos(angle), math.sin(angle)) * (o * 1.45);
    }
    return switch (stackIndex % 4) {
      0 => Offset(-o, -o),
      1 => Offset(o, -o),
      2 => Offset(-o, o),
      _ => Offset(o, o),
    };
  }

  static Offset _baseCenter(LudoColor color, int index, double cell) {
    final local = yardPockets[index.clamp(0, 3).toInt()];
    final origin = switch (color) {
      LudoColor.red => Offset.zero,
      LudoColor.green => const Offset(9, 0),
      LudoColor.yellow => const Offset(9, 9),
      LudoColor.blue => const Offset(0, 9),
    };
    return Offset((origin.dx + local.dx) * cell, (origin.dy + local.dy) * cell);
  }

  static Offset _finishCenter(LudoColor color, double cell) {
    final local = switch (color) {
      LudoColor.red => const Offset(6.75, 7.5),
      LudoColor.green => const Offset(7.5, 6.75),
      LudoColor.yellow => const Offset(8.25, 7.5),
      LudoColor.blue => const Offset(7.5, 8.25),
    };
    return Offset(local.dx * cell, local.dy * cell);
  }
}
