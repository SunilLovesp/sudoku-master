import 'dart:math';

import '../entities/difficulty.dart';
import 'sudoku_rules.dart';
import 'sudoku_solver.dart';

/// A generated puzzle together with its unique solution.
class SudokuPuzzle {
  const SudokuPuzzle({required this.puzzle, required this.solution, required this.difficulty, required this.seed});

  final List<int> puzzle;
  final List<int> solution;
  final Difficulty difficulty;
  final int seed;

  int get clueCount => puzzle.where((v) => v != 0).length;
}

/// Parameters for puzzle generation. Kept as a plain object so it can be sent
/// to a background isolate via `compute`.
class GenerationRequest {
  const GenerationRequest({required this.difficulty, required this.seed});

  final Difficulty difficulty;
  final int seed;
}

/// Top-level entry point suitable for `compute()`.
SudokuPuzzle generatePuzzleTask(GenerationRequest request) {
  return SudokuGenerator(seed: request.seed).generate(request.difficulty);
}

/// Generates Sudoku puzzles that always have exactly one solution.
///
/// Algorithm:
/// 1. Build a random, fully-solved grid with a randomized backtracking solver.
/// 2. Visit cells in random order and remove clues (in rotationally symmetric
///    pairs first, then singly) as long as the puzzle keeps a unique solution,
///    until the target clue count for the difficulty is reached.
class SudokuGenerator {
  SudokuGenerator({int? seed}) : seed = seed ?? Random().nextInt(1 << 31), _random = Random(seed);

  final int seed;
  final Random _random;

  SudokuPuzzle generate(Difficulty difficulty) {
    final solution = SudokuSolver.solve(List<int>.filled(SudokuRules.cellCount, 0), random: _random);
    if (solution == null) {
      // Solving an empty grid always succeeds; this guards against regressions.
      throw StateError('Failed to build a solved Sudoku grid');
    }

    final puzzle = List<int>.of(solution);
    var clues = SudokuRules.cellCount;
    final target = difficulty.targetClues;

    // Phase 1: symmetric pair removal for nicer looking boards.
    final order = List<int>.generate(41, (i) => i)..shuffle(_random);
    for (final i in order) {
      if (clues <= target) break;
      final j = SudokuRules.cellCount - 1 - i;
      final removeCount = i == j ? 1 : 2;
      if (clues - removeCount < target) continue;
      final a = puzzle[i];
      final b = puzzle[j];
      puzzle[i] = 0;
      puzzle[j] = 0;
      if (SudokuSolver.hasUniqueSolution(puzzle)) {
        clues -= removeCount;
      } else {
        puzzle[i] = a;
        puzzle[j] = b;
      }
    }

    // Phase 2: single-cell removal to get as close to the target as possible.
    if (clues > target) {
      final singles = List<int>.generate(SudokuRules.cellCount, (i) => i)..shuffle(_random);
      for (final i in singles) {
        if (clues <= target) break;
        if (puzzle[i] == 0) continue;
        final v = puzzle[i];
        puzzle[i] = 0;
        if (SudokuSolver.hasUniqueSolution(puzzle)) {
          clues--;
        } else {
          puzzle[i] = v;
        }
      }
    }

    return SudokuPuzzle(
      puzzle: List<int>.unmodifiable(puzzle),
      solution: List<int>.unmodifiable(solution),
      difficulty: difficulty,
      seed: seed,
    );
  }
}
