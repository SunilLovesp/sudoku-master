import '../sudoku/sudoku_generator.dart';
import '../sudoku/sudoku_rules.dart';
import 'difficulty.dart';

enum GameStatus { playing, won, lost }

/// An immutable copy of the mutable parts of the board, used for undo/redo.
class BoardSnapshot {
  BoardSnapshot({required List<int> values, required List<int> notes, required Set<int> hinted})
    : values = List<int>.unmodifiable(values),
      notes = List<int>.unmodifiable(notes),
      hinted = Set<int>.unmodifiable(hinted);

  final List<int> values;
  final List<int> notes;
  final Set<int> hinted;
}

/// Complete state of one Sudoku game.
///
/// Notes (pencil marks) are stored as a bitmask per cell, where bit `d`
/// is set when digit `d` is noted.
class GameState {
  GameState({
    required this.id,
    required this.difficulty,
    required this.puzzle,
    required this.solution,
    required this.values,
    required this.notes,
    required this.hinted,
    required this.startedAt,
    required this.seed,
    this.elapsedSeconds = 0,
    this.mistakes = 0,
    this.hintsUsed = 0,
    this.isDaily = false,
    this.dailyDate,
    this.status = GameStatus.playing,
  });

  factory GameState.fromPuzzle(SudokuPuzzle puzzle, {bool isDaily = false, String? dailyDate, DateTime? now}) {
    final started = now ?? DateTime.now();
    return GameState(
      id: '${started.microsecondsSinceEpoch}-${puzzle.seed}',
      difficulty: puzzle.difficulty,
      puzzle: List<int>.unmodifiable(puzzle.puzzle),
      solution: List<int>.unmodifiable(puzzle.solution),
      values: List<int>.of(puzzle.puzzle),
      notes: List<int>.filled(SudokuRules.cellCount, 0),
      hinted: <int>{},
      startedAt: started,
      seed: puzzle.seed,
      isDaily: isDaily,
      dailyDate: dailyDate,
    );
  }

  final String id;
  final Difficulty difficulty;
  final List<int> puzzle;
  final List<int> solution;
  final List<int> values;
  final List<int> notes;
  final Set<int> hinted;
  final DateTime startedAt;
  final int seed;
  final bool isDaily;
  final String? dailyDate;

  int elapsedSeconds;
  int mistakes;
  int hintsUsed;
  GameStatus status;

  bool get isPlaying => status == GameStatus.playing;

  bool isGiven(int index) => puzzle[index] != 0;

  /// Locked cells cannot be edited (givens and revealed hints).
  bool isLocked(int index) => isGiven(index) || hinted.contains(index);

  bool isError(int index) => values[index] != 0 && values[index] != solution[index];

  bool get isSolved {
    for (var i = 0; i < SudokuRules.cellCount; i++) {
      if (values[i] != solution[i]) return false;
    }
    return true;
  }

  static bool hasNote(int mask, int digit) => mask & (1 << digit) != 0;

  /// How many times [digit] appears on the board (correct or not).
  int countOf(int digit) => values.where((v) => v == digit).length;

  BoardSnapshot snapshot() => BoardSnapshot(values: values, notes: notes, hinted: hinted);

  void restore(BoardSnapshot snapshot) {
    values.setAll(0, snapshot.values);
    notes.setAll(0, snapshot.notes);
    hinted
      ..clear()
      ..addAll(snapshot.hinted);
  }

  /// Reset to the initial puzzle (used by "Restart").
  void reset() {
    values.setAll(0, puzzle);
    notes.fillRange(0, notes.length, 0);
    hinted.clear();
    elapsedSeconds = 0;
    mistakes = 0;
    hintsUsed = 0;
    status = GameStatus.playing;
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'id': id,
    'difficulty': difficulty.name,
    'puzzle': puzzle.join(),
    'solution': solution.join(),
    'values': values.join(),
    'notes': notes,
    'hinted': hinted.toList(),
    'startedAt': startedAt.toIso8601String(),
    'seed': seed,
    'elapsedSeconds': elapsedSeconds,
    'mistakes': mistakes,
    'hintsUsed': hintsUsed,
    'isDaily': isDaily,
    'dailyDate': dailyDate,
    'status': status.name,
  };

  /// Throws [FormatException] if the data is malformed.
  factory GameState.fromJson(Map<String, dynamic> json) {
    List<int> digits(String key) {
      final raw = json[key];
      if (raw is! String || raw.length != SudokuRules.cellCount) {
        throw FormatException('Invalid "$key" in saved game');
      }
      return raw.split('').map(int.parse).toList();
    }

    final notesRaw = json['notes'];
    if (notesRaw is! List || notesRaw.length != SudokuRules.cellCount) {
      throw const FormatException('Invalid notes in saved game');
    }

    final puzzle = digits('puzzle');
    final solution = digits('solution');
    if (!SudokuRules.isSolved(solution)) {
      throw const FormatException('Saved solution is not a valid Sudoku');
    }

    return GameState(
      id: json['id'] as String? ?? 'restored',
      difficulty: Difficulty.fromName(json['difficulty'] as String?),
      puzzle: List<int>.unmodifiable(puzzle),
      solution: List<int>.unmodifiable(solution),
      values: digits('values'),
      notes: notesRaw.map((e) => (e as num).toInt()).toList(),
      hinted: ((json['hinted'] as List?) ?? const []).map((e) => (e as num).toInt()).toSet(),
      startedAt: DateTime.tryParse(json['startedAt'] as String? ?? '') ?? DateTime.now(),
      seed: (json['seed'] as num?)?.toInt() ?? 0,
      elapsedSeconds: (json['elapsedSeconds'] as num?)?.toInt() ?? 0,
      mistakes: (json['mistakes'] as num?)?.toInt() ?? 0,
      hintsUsed: (json['hintsUsed'] as num?)?.toInt() ?? 0,
      isDaily: json['isDaily'] as bool? ?? false,
      dailyDate: json['dailyDate'] as String?,
      status: GameStatus.values.firstWhere((s) => s.name == json['status'], orElse: () => GameStatus.playing),
    );
  }
}
