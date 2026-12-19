/// Pure Sudoku rules and board geometry helpers.
///
/// Boards are represented as flat `List<int>` of length 81 in row-major order,
/// where `0` means an empty cell and `1..9` are digits.
class SudokuRules {
  SudokuRules._();

  static const int size = 9;
  static const int cellCount = 81;

  static int rowOf(int index) => index ~/ 9;
  static int colOf(int index) => index % 9;
  static int boxOf(int index) => (index ~/ 27) * 3 + (index % 9) ~/ 3;

  /// Cell indices for each row, column and 3×3 box.
  static final List<List<int>> rows = List.unmodifiable(
    List.generate(9, (r) => List<int>.unmodifiable(List.generate(9, (c) => r * 9 + c))),
  );

  static final List<List<int>> cols = List.unmodifiable(
    List.generate(9, (c) => List<int>.unmodifiable(List.generate(9, (r) => r * 9 + c))),
  );

  static final List<List<int>> boxes = List.unmodifiable(
    List.generate(9, (b) {
      final r0 = (b ~/ 3) * 3;
      final c0 = (b % 3) * 3;
      return List<int>.unmodifiable([
        for (var dr = 0; dr < 3; dr++)
          for (var dc = 0; dc < 3; dc++) (r0 + dr) * 9 + c0 + dc,
      ]);
    }),
  );

  /// The 20 peers (same row, column or box) of each cell.
  static final List<List<int>> peers = List.unmodifiable(
    List.generate(cellCount, (i) {
      final set = <int>{...rows[rowOf(i)], ...cols[colOf(i)], ...boxes[boxOf(i)]}..remove(i);
      return List<int>.unmodifiable(set.toList()..sort());
    }),
  );

  /// Whether [value] can be placed at [index] without clashing with a peer.
  static bool isValidPlacement(List<int> grid, int index, int value) {
    if (value < 1 || value > 9) return false;
    for (final p in peers[index]) {
      if (grid[p] == value) return false;
    }
    return true;
  }

  /// Whether [grid] is well-formed and contains no duplicate digits in any
  /// unit. Empty cells are allowed.
  static bool isValidGrid(List<int> grid) {
    if (grid.length != cellCount) return false;
    for (final v in grid) {
      if (v < 0 || v > 9) return false;
    }
    for (final unit in [...rows, ...cols, ...boxes]) {
      var seen = 0;
      for (final i in unit) {
        final v = grid[i];
        if (v == 0) continue;
        final bit = 1 << v;
        if (seen & bit != 0) return false;
        seen |= bit;
      }
    }
    return true;
  }

  /// Whether [grid] is completely filled and valid.
  static bool isSolved(List<int> grid) => !grid.contains(0) && isValidGrid(grid);

  /// Indices of filled cells that share a digit with one of their peers.
  static Set<int> conflictingCells(List<int> grid) {
    final result = <int>{};
    for (var i = 0; i < cellCount; i++) {
      final v = grid[i];
      if (v == 0) continue;
      for (final p in peers[i]) {
        if (grid[p] == v) {
          result.add(i);
          break;
        }
      }
    }
    return result;
  }

  /// Units (row, column, box) containing [index] that are fully and correctly
  /// filled. Each unit is returned as a list of cell indices.
  static List<List<int>> completedUnits(List<int> values, List<int> solution, int index) {
    final candidates = [rows[rowOf(index)], cols[colOf(index)], boxes[boxOf(index)]];
    return [
      for (final unit in candidates)
        if (unit.every((i) => values[i] != 0 && values[i] == solution[i])) unit,
    ];
  }

  /// Digits (1..9) that could legally go in [index] given the current [grid].
  static List<int> candidatesFor(List<int> grid, int index) {
    if (grid[index] != 0) return const [];
    var used = 0;
    for (final p in peers[index]) {
      used |= 1 << grid[p];
    }
    return [
      for (var d = 1; d <= 9; d++)
        if (used & (1 << d) == 0) d,
    ];
  }
}
