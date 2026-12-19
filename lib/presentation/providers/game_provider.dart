import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/services/feedback_service.dart';
import '../../core/utils/date_key.dart';
import '../../domain/entities/achievement.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/difficulty.dart';
import '../../domain/entities/game_state.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../../domain/repositories/game_repository.dart';
import '../../domain/repositories/leaderboard_repository.dart';
import '../../domain/sudoku/sudoku_generator.dart';
import '../../domain/sudoku/sudoku_rules.dart';
import 'stats_provider.dart';

/// Creates a puzzle for a request. The default runs generation in a
/// background isolate so the UI never janks.
typedef PuzzleFactory = Future<SudokuPuzzle> Function(GenerationRequest request);

Future<SudokuPuzzle> _defaultPuzzleFactory(GenerationRequest request) => compute(generatePuzzleTask, request);

enum HintOutcome { revealed, noHintsLeft, nothingToReveal }

/// Shown on the victory screen.
class WinSummary {
  const WinSummary({
    required this.difficulty,
    required this.timeSeconds,
    required this.mistakes,
    required this.hintsUsed,
    required this.isDaily,
    required this.isNewBest,
    required this.newAchievements,
  });

  final Difficulty difficulty;
  final int timeSeconds;
  final int mistakes;
  final int hintsUsed;
  final bool isDaily;
  final bool isNewBest;
  final List<AchievementId> newAchievements;
}

/// Gameplay state and actions for the Sudoku board.
class GameProvider extends ChangeNotifier {
  GameProvider({
    required GameRepository gameRepository,
    required LeaderboardRepository leaderboardRepository,
    required this._stats,
    required this._settings,
    this._feedback = const SilentFeedbackService(),
    PuzzleFactory? puzzleFactory,
    DateTime Function()? clock,
    Random? random,
  }) : _repository = gameRepository,
       _leaderboard = leaderboardRepository,
       _puzzleFactory = puzzleFactory ?? _defaultPuzzleFactory,
       _clock = clock ?? DateTime.now,
       _random = random ?? Random();

  static const int maxMistakes = 3;
  static const int freeHintsPerGame = 3;
  static const int _maxHistory = 200;
  static const int _autosaveEverySeconds = 10;

  final GameRepository _repository;
  final LeaderboardRepository _leaderboard;
  final StatsProvider _stats;
  final AppSettings Function() _settings;
  final FeedbackService _feedback;
  final PuzzleFactory _puzzleFactory;
  final DateTime Function() _clock;
  final Random _random;

  GameState? _game;
  bool _isLoading = false;
  bool _loadFailed = false;
  int? _selected;
  bool _notesMode = false;
  bool _isPaused = false;
  bool _onScreen = false;
  Timer? _timer;
  int _secondsSinceSave = 0;
  final List<BoardSnapshot> _undo = [];
  final List<BoardSnapshot> _redo = [];
  Set<int> _flashCells = const {};
  int _flashTick = 0;
  WinSummary? _lastWin;

  /// Elapsed time is published separately so the timer can tick without
  /// rebuilding the whole board every second.
  final ValueNotifier<int> elapsed = ValueNotifier<int>(0);

  // ---- Getters ---------------------------------------------------------------

  GameState? get game => _game;
  bool get isLoading => _isLoading;
  bool get loadFailed => _loadFailed;
  int? get selectedIndex => _selected;
  bool get notesMode => _notesMode;
  bool get isPaused => _isPaused;
  bool get canUndo => _undo.isNotEmpty && _isInteractive;
  bool get canRedo => _redo.isNotEmpty && _isInteractive;
  Set<int> get flashCells => _flashCells;
  int get flashTick => _flashTick;
  WinSummary? get lastWin => _lastWin;

  bool get hasResumableGame => _game?.isPlaying ?? false;

  bool get mistakeLimitEnabled => _settings().highlightMistakes;

  int get freeHintsLeft => max(0, freeHintsPerGame - (_game?.hintsUsed ?? 0));
  int get hintsAvailable => freeHintsLeft + _stats.bonusHints;

  bool get _isInteractive => !_isLoading && !_isPaused && (_game?.isPlaying ?? false);

  /// Whether today's daily challenge is the current saved game.
  bool get hasDailyInProgress => hasResumableGame && _game!.isDaily && _game!.dailyDate == DateKey.of(_clock());

  // ---- Lifecycle -------------------------------------------------------------

  Future<void> init() async {
    try {
      final saved = await _repository.loadGame();
      _game = (saved != null && saved.isPlaying) ? saved : null;
    } catch (e) {
      debugPrint('GameProvider: could not restore game ($e)');
      _game = null;
    }
    elapsed.value = _game?.elapsedSeconds ?? 0;
    notifyListeners();
  }

  Future<bool> startNewGame(Difficulty difficulty) {
    return _start(difficulty: difficulty, seed: _random.nextInt(1 << 31));
  }

  /// Starts (or resumes) today's daily challenge.
  Future<bool> startDailyChallenge() async {
    if (hasDailyInProgress) return true;
    final today = _clock();
    return _start(
      difficulty: Difficulty.forDailyChallenge(today),
      seed: DateKey.seedFor(today),
      dailyDate: DateKey.of(today),
    );
  }

  Future<bool> _start({required Difficulty difficulty, required int seed, String? dailyDate}) async {
    _stopTimer();
    _isLoading = true;
    _loadFailed = false;
    _lastWin = null;
    notifyListeners();
    try {
      final puzzle = await _puzzleFactory(GenerationRequest(difficulty: difficulty, seed: seed));
      _game = GameState.fromPuzzle(puzzle, isDaily: dailyDate != null, dailyDate: dailyDate, now: _clock());
      _resetSession();
      elapsed.value = 0;
      _stats.recordGameStarted(difficulty);
      await _persist();
      if (_onScreen) _startTimer();
      return true;
    } catch (e, st) {
      debugPrint('GameProvider: puzzle generation failed: $e\n$st');
      _loadFailed = true;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _resetSession() {
    _undo.clear();
    _redo.clear();
    _selected = null;
    _notesMode = false;
    _isPaused = false;
    _flashCells = const {};
  }

  /// Called when the game screen becomes visible.
  void enterGame() {
    _onScreen = true;
    if (hasResumableGame && !_isLoading) {
      _isPaused = false;
      _startTimer();
    }
  }

  /// Called when the game screen is closed. Does not notify listeners because
  /// it may run during widget disposal.
  void leaveGame() {
    _onScreen = false;
    _stopTimer();
    _persist();
  }

  void pause() {
    if (!hasResumableGame || _isPaused) return;
    _isPaused = true;
    _stopTimer();
    _persist();
    notifyListeners();
  }

  void resume() {
    if (!hasResumableGame) return;
    _isPaused = false;
    if (_onScreen) _startTimer();
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _tick() {
    final g = _game;
    if (g == null || !g.isPlaying || _isPaused || _isLoading) return;
    g.elapsedSeconds++;
    elapsed.value = g.elapsedSeconds;
    if (++_secondsSinceSave >= _autosaveEverySeconds) _persist();
  }

  // ---- Board interaction -----------------------------------------------------

  void selectCell(int index) {
    if (!_isInteractive || index < 0 || index >= SudokuRules.cellCount) return;
    _selected = index;
    notifyListeners();
  }

  void toggleNotesMode() {
    _notesMode = !_notesMode;
    _feedback.tap();
    notifyListeners();
  }

  /// Handles a keypad press, either placing a value or toggling a note.
  void inputNumber(int digit) {
    final g = _game;
    final i = _selected;
    if (g == null || i == null || !_isInteractive || digit < 1 || digit > 9) return;
    if (g.isLocked(i)) return;
    if (_notesMode) {
      _toggleNote(g, i, digit);
    } else {
      _placeValue(g, i, digit);
    }
  }

  void _toggleNote(GameState g, int i, int digit) {
    if (g.values[i] != 0) return;
    _pushHistory(g);
    g.notes[i] ^= 1 << digit;
    _feedback.tap();
    _afterMove();
  }

  void _placeValue(GameState g, int i, int digit) {
    if (g.values[i] == digit) return;
    _pushHistory(g);
    g.values[i] = digit;
    g.notes[i] = 0;
    if (_settings().autoRemoveNotes) _removeNoteFromPeers(g, i, digit);

    if (digit != g.solution[i]) {
      g.mistakes++;
      _feedback.error();
      if (mistakeLimitEnabled && g.mistakes >= maxMistakes) {
        _lose(g);
        return;
      }
    } else {
      _feedback.tap();
      _detectCompletedUnits(g, i);
    }

    if (g.isSolved) {
      _win(g);
      return;
    }
    _afterMove();
  }

  void erase() {
    final g = _game;
    final i = _selected;
    if (g == null || i == null || !_isInteractive || g.isLocked(i)) return;
    if (g.values[i] == 0 && g.notes[i] == 0) return;
    _pushHistory(g);
    g.values[i] = 0;
    g.notes[i] = 0;
    _feedback.tap();
    _afterMove();
  }

  void undo() {
    final g = _game;
    if (g == null || !canUndo) return;
    _redo.add(g.snapshot());
    g.restore(_undo.removeLast());
    _flashCells = const {};
    _feedback.tap();
    _afterMove();
  }

  void redo() {
    final g = _game;
    if (g == null || !canRedo) return;
    _undo.add(g.snapshot());
    g.restore(_redo.removeLast());
    _flashCells = const {};
    _feedback.tap();
    _afterMove();
  }

  /// Reveals the selected cell (if it is empty or wrong) or, otherwise, the
  /// most constrained unsolved cell on the board.
  HintOutcome useHint() {
    final g = _game;
    if (g == null || !_isInteractive) return HintOutcome.nothingToReveal;

    final target = _pickHintTarget(g);
    if (target == null) return HintOutcome.nothingToReveal;
    if (hintsAvailable <= 0) return HintOutcome.noHintsLeft;
    if (g.hintsUsed >= freeHintsPerGame && !_stats.useBonusHint()) {
      return HintOutcome.noHintsLeft;
    }

    _pushHistory(g);
    final digit = g.solution[target];
    g.values[target] = digit;
    g.notes[target] = 0;
    g.hinted.add(target);
    g.hintsUsed++;
    if (_settings().autoRemoveNotes) _removeNoteFromPeers(g, target, digit);
    _selected = target;
    _feedback.success();
    _detectCompletedUnits(g, target);

    if (g.isSolved) {
      _win(g);
    } else {
      _afterMove();
    }
    return HintOutcome.revealed;
  }

  int? _pickHintTarget(GameState g) {
    bool needsHint(int i) => !g.isLocked(i) && g.values[i] != g.solution[i];
    final sel = _selected;
    if (sel != null && needsHint(sel)) return sel;

    // Choose the cell with the fewest candidates, i.e. the most logical next move.
    final correctOnly = [for (var i = 0; i < SudokuRules.cellCount; i++) g.isError(i) ? 0 : g.values[i]];
    int? best;
    var bestCount = 10;
    for (var i = 0; i < SudokuRules.cellCount; i++) {
      if (!needsHint(i)) continue;
      final saved = correctOnly[i];
      correctOnly[i] = 0;
      final count = SudokuRules.candidatesFor(correctOnly, i).length;
      correctOnly[i] = saved;
      if (count < bestCount) {
        best = i;
        bestCount = count;
      }
    }
    return best;
  }

  /// Resets the current puzzle to its initial state.
  void restart() {
    final g = _game;
    if (g == null) return;
    g.reset();
    _resetSession();
    _lastWin = null;
    elapsed.value = 0;
    if (_onScreen) _startTimer();
    _persist();
    notifyListeners();
  }

  // ---- Derived info for UI -------------------------------------------------

  /// How many more of [digit] can be placed (counts all entries on the board).
  int remainingCount(int digit) => 9 - (_game?.countOf(digit) ?? 0);

  // ---- Internals -------------------------------------------------------------

  void _pushHistory(GameState g) {
    _undo.add(g.snapshot());
    if (_undo.length > _maxHistory) _undo.removeAt(0);
    _redo.clear();
  }

  void _removeNoteFromPeers(GameState g, int index, int digit) {
    final mask = ~(1 << digit);
    for (final p in SudokuRules.peers[index]) {
      g.notes[p] &= mask;
    }
  }

  void _detectCompletedUnits(GameState g, int index) {
    final units = SudokuRules.completedUnits(g.values, g.solution, index);
    if (units.isEmpty) return;
    _flashCells = {for (final u in units) ...u};
    _flashTick++;
  }

  void _afterMove() {
    _persist();
    notifyListeners();
  }

  void _win(GameState g) {
    g.status = GameStatus.won;
    _stopTimer();
    _selected = null;
    _notesMode = false;
    _feedback.success();
    final record = _stats.recordWin(
      difficulty: g.difficulty,
      timeSeconds: g.elapsedSeconds,
      mistakes: g.mistakes,
      hintsUsed: g.hintsUsed,
      dailyDate: g.isDaily ? g.dailyDate : null,
    );
    _lastWin = WinSummary(
      difficulty: g.difficulty,
      timeSeconds: g.elapsedSeconds,
      mistakes: g.mistakes,
      hintsUsed: g.hintsUsed,
      isDaily: g.isDaily,
      isNewBest: record.isNewBest,
      newAchievements: record.newAchievements,
    );
    _leaderboard
        .submitScore(
          LeaderboardEntry(
            playerName: 'You',
            difficulty: g.difficulty,
            timeSeconds: g.elapsedSeconds,
            mistakes: g.mistakes,
            hintsUsed: g.hintsUsed,
            date: _clock(),
          ),
        )
        .catchError((Object e) => debugPrint('Leaderboard submit failed: $e'));
    _repository.clearGame().catchError((Object e) => debugPrint('Clear save failed: $e'));
    notifyListeners();
  }

  void _lose(GameState g) {
    g.status = GameStatus.lost;
    _stopTimer();
    _selected = null;
    _repository.clearGame().catchError((Object e) => debugPrint('Clear save failed: $e'));
    notifyListeners();
  }

  Future<void> _persist() async {
    final g = _game;
    if (g == null || !g.isPlaying) return;
    _secondsSinceSave = 0;
    try {
      await _repository.saveGame(g);
    } catch (e) {
      debugPrint('GameProvider: autosave failed ($e)');
    }
  }

  @override
  void dispose() {
    _stopTimer();
    elapsed.dispose();
    super.dispose();
  }
}
