import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/domain/sudoku/sudoku_rules.dart';
import 'package:sudoku/domain/sudoku/sudoku_solver.dart';

import '../test_helpers.dart';

void main() {
  group('SudokuSolver', () {
    test('solves a known puzzle correctly', () {
      final solved = SudokuSolver.solve(digits(kPuzzle));
      expect(solved, digits(kSolution));
      expect(SudokuRules.isSolved(solved!), isTrue);
    });

    test('known puzzle has exactly one solution', () {
      expect(SudokuSolver.countSolutions(digits(kPuzzle)), 1);
      expect(SudokuSolver.hasUniqueSolution(digits(kPuzzle)), isTrue);
    });

    test('empty grid has multiple solutions', () {
      expect(SudokuSolver.countSolutions(List.filled(81, 0)), 2);
      expect(SudokuSolver.hasUniqueSolution(List.filled(81, 0)), isFalse);
    });

    test('countSolutions respects the limit', () {
      expect(SudokuSolver.countSolutions(List.filled(81, 0), limit: 5), 5);
      expect(SudokuSolver.countSolutions(List.filled(81, 0), limit: 1), 1);
    });

    test('returns null / 0 for grids with duplicate digits', () {
      final g = digits(kPuzzle);
      g[1] = 5; // duplicate 5 in row 0
      expect(SudokuSolver.solve(g), isNull);
      expect(SudokuSolver.countSolutions(g), 0);
    });

    test('returns null for valid-looking but unsolvable grids', () {
      final g = List<int>.filled(81, 0);
      for (var c = 0; c < 8; c++) {
        g[c] = c + 1; // row 0: 1..8
      }
      g[9 + 8 + 9] = 9; // row 2, col 8 = 9 -> cell (0,8) has no candidates
      expect(SudokuRules.isValidGrid(g), isTrue);
      expect(SudokuSolver.solve(g), isNull);
      expect(SudokuSolver.countSolutions(g), 0);
    });

    test('rejects malformed input', () {
      expect(SudokuSolver.solve([1, 2, 3]), isNull);
      final g = List<int>.filled(81, 0)..[0] = 12;
      expect(SudokuSolver.solve(g), isNull);
    });

    test('does not mutate the input grid', () {
      final g = digits(kPuzzle);
      final copy = List<int>.of(g);
      SudokuSolver.solve(g);
      SudokuSolver.countSolutions(g);
      expect(g, copy);
    });
  });
}
