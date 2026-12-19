import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/data/datasources/local_storage.dart';
import 'package:sudoku/domain/entities/difficulty.dart';
import 'package:sudoku/domain/sudoku/sudoku_generator.dart';

/// A well-known puzzle with a unique solution.
const kPuzzle = '530070000600195000098000060800060003400803001700020006060000280000419005000080079';
const kSolution = '534678912672195348198342567859761423426853791713924856961537284287419635345286179';

List<int> digits(String s) => s.split('').map(int.parse).toList();

SudokuPuzzle knownPuzzle([Difficulty difficulty = Difficulty.easy]) =>
    SudokuPuzzle(puzzle: digits(kPuzzle), solution: digits(kSolution), difficulty: difficulty, seed: 42);

/// Puzzle factory that returns [knownPuzzle] immediately.
Future<SudokuPuzzle> knownPuzzleFactory(GenerationRequest r) async => knownPuzzle(r.difficulty);

/// Synchronous real generator (no isolate) for deterministic tests.
Future<SudokuPuzzle> inlineGenerator(GenerationRequest r) async => generatePuzzleTask(r);

Future<LocalStorage> freshStorage([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return LocalStorage.create();
}
