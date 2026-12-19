import 'dart:math';

import 'sudoku_rules.dart';

/// Fast backtracking Sudoku solver using bitmasks and the
/// "minimum remaining values" heuristic.
class SudokuSolver {
  SudokuSolver._();

  /// Solves [grid] and returns the first solution found, or `null` if the
  /// grid is invalid or unsolvable. When [random] is supplied, candidate
  /// digits are tried in random order (used to create random full grids).
  static List<int>? solve(List<int> grid, {Random? random}) {
    final search = _Search(grid, limit: 1, random: random);
    if (!search.init()) return null;
    search.run();
    return search.firstSolution;
  }

  /// Counts solutions of [grid], stopping once [limit] is reached.
  /// Returns 0 for invalid grids.
  static int countSolutions(List<int> grid, {int limit = 2}) {
    final search = _Search(grid, limit: limit);
    if (!search.init()) return 0;
    search.run();
    return search.solutions;
  }

  /// Whether [grid] has exactly one solution.
  static bool hasUniqueSolution(List<int> grid) => countSolutions(grid, limit: 2) == 1;
}

class _Search {
  _Search(List<int> grid, {required this.limit, this.random}) : cells = List<int>.of(grid);

  static const int _allDigits = 0x3FE; // bits 1..9

  final List<int> cells;
  final int limit;
  final Random? random;

  final List<int> _rows = List<int>.filled(9, 0);
  final List<int> _cols = List<int>.filled(9, 0);
  final List<int> _boxes = List<int>.filled(9, 0);

  int solutions = 0;
  List<int>? firstSolution;

  bool init() {
    if (cells.length != SudokuRules.cellCount) return false;
    for (var i = 0; i < SudokuRules.cellCount; i++) {
      final v = cells[i];
      if (v == 0) continue;
      if (v < 1 || v > 9) return false;
      final bit = 1 << v;
      final r = SudokuRules.rowOf(i);
      final c = SudokuRules.colOf(i);
      final b = SudokuRules.boxOf(i);
      if ((_rows[r] | _cols[c] | _boxes[b]) & bit != 0) return false;
      _rows[r] |= bit;
      _cols[c] |= bit;
      _boxes[b] |= bit;
    }
    return true;
  }

  void run() {
    if (solutions >= limit) return;

    // Find the empty cell with the fewest candidates.
    var best = -1;
    var bestMask = 0;
    var bestCount = 10;
    for (var i = 0; i < SudokuRules.cellCount; i++) {
      if (cells[i] != 0) continue;
      final mask =
          ~(_rows[SudokuRules.rowOf(i)] | _cols[SudokuRules.colOf(i)] | _boxes[SudokuRules.boxOf(i)]) & _allDigits;
      final count = _bitCount(mask);
      if (count == 0) return; // dead end
      if (count < bestCount) {
        best = i;
        bestMask = mask;
        bestCount = count;
        if (count == 1) break;
      }
    }

    if (best == -1) {
      solutions++;
      firstSolution ??= List<int>.of(cells);
      return;
    }

    final digits = <int>[
      for (var d = 1; d <= 9; d++)
        if (bestMask & (1 << d) != 0) d,
    ];
    if (random != null) digits.shuffle(random);

    final r = SudokuRules.rowOf(best);
    final c = SudokuRules.colOf(best);
    final b = SudokuRules.boxOf(best);
    for (final d in digits) {
      final bit = 1 << d;
      cells[best] = d;
      _rows[r] |= bit;
      _cols[c] |= bit;
      _boxes[b] |= bit;

      run();

      cells[best] = 0;
      _rows[r] &= ~bit;
      _cols[c] &= ~bit;
      _boxes[b] &= ~bit;
      if (solutions >= limit) return;
    }
  }

  static int _bitCount(int v) {
    var count = 0;
    while (v != 0) {
      v &= v - 1;
      count++;
    }
    return count;
  }
}
