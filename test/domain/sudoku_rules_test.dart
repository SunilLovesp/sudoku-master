import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/domain/sudoku/sudoku_rules.dart';

import '../test_helpers.dart';

void main() {
  group('SudokuRules geometry', () {
    test('row/col/box indices', () {
      expect(SudokuRules.rowOf(0), 0);
      expect(SudokuRules.colOf(80), 8);
      expect(SudokuRules.boxOf(0), 0);
      expect(SudokuRules.boxOf(40), 4);
      expect(SudokuRules.boxOf(80), 8);
      expect(SudokuRules.boxOf(26), 2);
    });

    test('every cell has 20 peers that exclude itself', () {
      for (var i = 0; i < 81; i++) {
        expect(SudokuRules.peers[i].length, 20);
        expect(SudokuRules.peers[i], isNot(contains(i)));
      }
    });

    test('units cover all cells exactly once', () {
      for (final units in [SudokuRules.rows, SudokuRules.cols, SudokuRules.boxes]) {
        final all = units.expand((u) => u).toList()..sort();
        expect(all, List.generate(81, (i) => i));
      }
    });
  });

  group('SudokuRules validation', () {
    test('isValidPlacement detects conflicts', () {
      final g = digits(kPuzzle);
      expect(SudokuRules.isValidPlacement(g, 2, 5), isFalse); // 5 already in row
      expect(SudokuRules.isValidPlacement(g, 2, 6), isFalse); // 6 in column (row 1)
      expect(SudokuRules.isValidPlacement(g, 2, 4), isTrue);
      expect(SudokuRules.isValidPlacement(g, 2, 0), isFalse);
    });

    test('isValidGrid / isSolved', () {
      expect(SudokuRules.isValidGrid(digits(kPuzzle)), isTrue);
      expect(SudokuRules.isSolved(digits(kPuzzle)), isFalse);
      expect(SudokuRules.isSolved(digits(kSolution)), isTrue);
      final bad = digits(kSolution)..[0] = 9;
      expect(SudokuRules.isSolved(bad), isFalse);
      expect(SudokuRules.isValidGrid(List.filled(80, 0)), isFalse);
    });

    test('conflictingCells reports both clashing cells', () {
      final g = digits(kPuzzle)..[2] = 3; // row 0 already has 3 at index 1
      expect(SudokuRules.conflictingCells(g), containsAll([1, 2]));
    });

    test('candidatesFor lists legal digits', () {
      final g = digits(kPuzzle);
      expect(SudokuRules.candidatesFor(g, 2), [1, 2, 4]);
      expect(SudokuRules.candidatesFor(g, 0), isEmpty); // filled cell
    });

    test('completedUnits detects finished row, column and box', () {
      final solution = digits(kSolution);
      final values = List<int>.of(solution);
      expect(SudokuRules.completedUnits(values, solution, 0).length, 3);

      values[1] = 0; // breaks row 0 and box 0, column 0 still complete
      final units = SudokuRules.completedUnits(values, solution, 0);
      expect(units, [SudokuRules.cols[0]]);

      values[1] = 9; // wrong value is not "complete"
      expect(SudokuRules.completedUnits(values, solution, 1), isEmpty);
    });
  });
}
