import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/domain/entities/difficulty.dart';
import 'package:sudoku/domain/sudoku/sudoku_generator.dart';
import 'package:sudoku/domain/sudoku/sudoku_rules.dart';
import 'package:sudoku/domain/sudoku/sudoku_solver.dart';

void main() {
  group('SudokuGenerator', () {
    for (final difficulty in Difficulty.values) {
      test('generates valid, uniquely solvable ${difficulty.name} puzzles', () {
        for (var seed = 1; seed <= 5; seed++) {
          final p = SudokuGenerator(seed: seed * 7919).generate(difficulty);

          expect(p.puzzle.length, 81);
          expect(p.solution.length, 81);
          expect(SudokuRules.isSolved(p.solution), isTrue, reason: 'solution must be a valid grid');
          expect(SudokuRules.isValidGrid(p.puzzle), isTrue);

          // Every clue agrees with the solution.
          for (var i = 0; i < 81; i++) {
            if (p.puzzle[i] != 0) expect(p.puzzle[i], p.solution[i]);
          }

          // Exactly one solution, and it is the stored one.
          expect(SudokuSolver.countSolutions(p.puzzle), 1);
          expect(SudokuSolver.solve(p.puzzle), p.solution);

          // Clue count close to the target.
          expect(p.clueCount, greaterThanOrEqualTo(difficulty.targetClues));
          final slack = difficulty == Difficulty.expert ? 6 : 2;
          expect(p.clueCount, lessThanOrEqualTo(difficulty.targetClues + slack));
        }
      });
    }

    test('harder difficulties have fewer clues', () {
      int clues(Difficulty d) => SudokuGenerator(seed: 2024).generate(d).clueCount;
      expect(clues(Difficulty.easy), greaterThan(clues(Difficulty.medium)));
      expect(clues(Difficulty.medium), greaterThan(clues(Difficulty.hard)));
      expect(clues(Difficulty.hard), greaterThan(clues(Difficulty.expert)));
    });

    test('same seed produces the same puzzle (daily challenge)', () {
      final a = SudokuGenerator(seed: 20261219).generate(Difficulty.medium);
      final b = SudokuGenerator(seed: 20261219).generate(Difficulty.medium);
      expect(a.puzzle, b.puzzle);
      expect(a.solution, b.solution);
    });

    test('different seeds produce different puzzles', () {
      final a = SudokuGenerator(seed: 1).generate(Difficulty.easy);
      final b = SudokuGenerator(seed: 2).generate(Difficulty.easy);
      expect(a.solution, isNot(b.solution));
    });

    test('generatePuzzleTask (isolate entry point) works', () {
      final p = generatePuzzleTask(const GenerationRequest(difficulty: Difficulty.hard, seed: 99));
      expect(p.difficulty, Difficulty.hard);
      expect(p.seed, 99);
      expect(SudokuSolver.hasUniqueSolution(p.puzzle), isTrue);
    });
  });
}
