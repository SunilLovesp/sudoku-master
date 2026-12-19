import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/data/datasources/local_storage.dart';
import 'package:sudoku/data/repositories/local_game_repository.dart';
import 'package:sudoku/data/repositories/local_leaderboard_repository.dart';
import 'package:sudoku/data/repositories/local_stats_repository.dart';
import 'package:sudoku/domain/entities/achievement.dart';
import 'package:sudoku/domain/entities/app_settings.dart';
import 'package:sudoku/domain/entities/difficulty.dart';
import 'package:sudoku/domain/entities/game_state.dart';
import 'package:sudoku/presentation/providers/game_provider.dart';
import 'package:sudoku/presentation/providers/stats_provider.dart';

import '../test_helpers.dart';

/// Index of an empty cell in [kPuzzle] and its correct digit.
const emptyCell = 2; // solution digit 4
const givenCell = 0; // given 5

class Harness {
  Harness(this.game, this.stats, this.storageRepo, this.leaderboard);

  final GameProvider game;
  final StatsProvider stats;
  final LocalGameRepository storageRepo;
  final LocalLeaderboardRepository leaderboard;
}

AppSettings currentSettings = const AppSettings();

Future<Harness> createHarness({bool reuseStorage = false, DateTime? now}) async {
  final storage = reuseStorage ? _shared! : await freshStorage();
  _shared = storage;
  final stats = StatsProvider(LocalStatsRepository(storage), clock: () => now ?? DateTime(2026, 12, 19));
  await stats.load();
  final repo = LocalGameRepository(storage);
  final leaderboard = LocalLeaderboardRepository(storage);
  final game = GameProvider(
    gameRepository: repo,
    leaderboardRepository: leaderboard,
    stats: stats,
    settings: () => currentSettings,
    puzzleFactory: knownPuzzleFactory,
    clock: () => now ?? DateTime(2026, 12, 19),
  );
  await game.init();
  return Harness(game, stats, repo, leaderboard);
}

LocalStorage? _shared;

void solveAllExcept(GameProvider game, Set<int> skip) {
  final g = game.game!;
  for (var i = 0; i < 81; i++) {
    if (g.isLocked(i) || skip.contains(i) || g.values[i] == g.solution[i]) continue;
    game.selectCell(i);
    game.inputNumber(g.solution[i]);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => currentSettings = const AppSettings());

  test('starting a game loads the puzzle and counts it as played', () async {
    final h = await createHarness();
    expect(h.game.hasResumableGame, isFalse);
    expect(await h.game.startNewGame(Difficulty.medium), isTrue);
    expect(h.game.game!.values, digits(kPuzzle));
    expect(h.game.game!.difficulty, Difficulty.medium);
    expect(h.stats.stats.of(Difficulty.medium).played, 1);
    expect(h.game.hasResumableGame, isTrue);
  });

  test('placing correct and incorrect numbers', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    final game = h.game;

    game.selectCell(emptyCell);
    game.inputNumber(9); // wrong
    expect(game.game!.values[emptyCell], 9);
    expect(game.game!.isError(emptyCell), isTrue);
    expect(game.game!.mistakes, 1);

    game.inputNumber(4); // correct
    expect(game.game!.isError(emptyCell), isFalse);
    expect(game.game!.mistakes, 1);
  });

  test('given cells cannot be edited', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    h.game.selectCell(givenCell);
    h.game.inputNumber(1);
    h.game.erase();
    expect(h.game.game!.values[givenCell], 5);
    expect(h.game.canUndo, isFalse);
  });

  test('three mistakes ends the game when mistake highlighting is on', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    h.game.selectCell(emptyCell);
    h.game.inputNumber(1);
    h.game.inputNumber(2);
    expect(h.game.game!.status, GameStatus.playing);
    h.game.inputNumber(9);
    expect(h.game.game!.status, GameStatus.lost);
    expect(h.game.hasResumableGame, isFalse);
    expect(await h.storageRepo.loadGame(), isNull, reason: 'lost games are not resumable');

    h.game.restart();
    expect(h.game.game!.status, GameStatus.playing);
    expect(h.game.game!.mistakes, 0);
    expect(h.game.game!.values, digits(kPuzzle));
  });

  test('no mistake limit when highlighting is off', () async {
    currentSettings = const AppSettings(highlightMistakes: false);
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    h.game.selectCell(emptyCell);
    for (final d in [1, 2, 9, 1, 2]) {
      h.game.inputNumber(d);
    }
    expect(h.game.game!.mistakes, 5);
    expect(h.game.game!.status, GameStatus.playing);
  });

  test('notes toggle, and auto-remove clears peers on placement', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    final game = h.game;

    // Note 4 in cell 3 (same row as emptyCell) and cell 20 (same box).
    game.toggleNotesMode();
    game.selectCell(3);
    game.inputNumber(4);
    game.inputNumber(6);
    game.selectCell(20);
    game.inputNumber(4);
    expect(GameState.hasNote(game.game!.notes[3], 4), isTrue);
    expect(GameState.hasNote(game.game!.notes[3], 6), isTrue);

    game.inputNumber(4); // toggle off in cell 20
    expect(game.game!.notes[20], 0);
    game.inputNumber(4); // back on

    game.toggleNotesMode();
    game.selectCell(emptyCell);
    game.inputNumber(4);
    expect(GameState.hasNote(game.game!.notes[3], 4), isFalse);
    expect(GameState.hasNote(game.game!.notes[3], 6), isTrue);
    expect(game.game!.notes[20], 0);
  });

  test('auto-remove notes can be disabled', () async {
    currentSettings = const AppSettings(autoRemoveNotes: false);
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    h.game
      ..toggleNotesMode()
      ..selectCell(3)
      ..inputNumber(4)
      ..toggleNotesMode()
      ..selectCell(emptyCell)
      ..inputNumber(4);
    expect(GameState.hasNote(h.game.game!.notes[3], 4), isTrue);
  });

  test('undo and redo restore board states', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    final game = h.game;
    game.selectCell(emptyCell);
    game.inputNumber(4);
    game.selectCell(3);
    game.inputNumber(6);
    expect(game.canUndo, isTrue);

    game.undo();
    expect(game.game!.values[3], 0);
    expect(game.game!.values[emptyCell], 4);
    game.undo();
    expect(game.game!.values[emptyCell], 0);
    expect(game.canUndo, isFalse);

    game.redo();
    game.redo();
    expect(game.game!.values[emptyCell], 4);
    expect(game.game!.values[3], 6);
    expect(game.canRedo, isFalse);

    // A new move clears the redo stack.
    game.undo();
    game.selectCell(5);
    game.inputNumber(8);
    expect(game.canRedo, isFalse);
  });

  test('erase clears values and notes', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    h.game
      ..selectCell(emptyCell)
      ..inputNumber(4)
      ..erase();
    expect(h.game.game!.values[emptyCell], 0);
  });

  test('hint reveals the selected cell and locks it', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    h.game.selectCell(emptyCell);
    expect(h.game.useHint(), HintOutcome.revealed);
    final g = h.game.game!;
    expect(g.values[emptyCell], 4);
    expect(g.isLocked(emptyCell), isTrue);
    expect(g.hintsUsed, 1);
    expect(h.game.hintsAvailable, GameProvider.freeHintsPerGame - 1);
  });

  test('hint picks a cell automatically when the selection is solved', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    h.game.selectCell(givenCell);
    expect(h.game.useHint(), HintOutcome.revealed);
    final target = h.game.selectedIndex!;
    expect(target, isNot(givenCell));
    expect(h.game.game!.values[target], h.game.game!.solution[target]);
  });

  test('free hints run out, then bonus hints are consumed', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    for (var i = 0; i < GameProvider.freeHintsPerGame; i++) {
      h.game.selectCell(givenCell);
      expect(h.game.useHint(), HintOutcome.revealed);
    }
    expect(h.game.useHint(), HintOutcome.noHintsLeft);

    expect(h.stats.claimDailyReward(), 1);
    expect(h.game.hintsAvailable, 1);
    expect(h.game.useHint(), HintOutcome.revealed);
    expect(h.stats.bonusHints, 0);
    expect(h.game.useHint(), HintOutcome.noHintsLeft);
  });

  test('detects completed units for animation', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.easy);
    final g = h.game.game!;
    // Fill all of row 0 except the last empty cell, then complete it.
    final row0Empty = [
      for (var i = 0; i < 9; i++)
        if (g.values[i] == 0) i,
    ];
    for (final i in row0Empty.take(row0Empty.length - 1)) {
      h.game.selectCell(i);
      h.game.inputNumber(g.solution[i]);
    }
    final tick = h.game.flashTick;
    final last = row0Empty.last;
    h.game.selectCell(last);
    h.game.inputNumber(g.solution[last]);
    expect(h.game.flashTick, tick + 1);
    expect(h.game.flashCells, containsAll(List.generate(9, (i) => i)));
  });

  test('solving the puzzle wins, records stats and clears the save', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.hard);
    solveAllExcept(h.game, {});
    final g = h.game.game!;
    expect(g.status, GameStatus.won);
    expect(h.game.lastWin, isNotNull);
    expect(h.game.lastWin!.isNewBest, isTrue);
    expect(
      h.game.lastWin!.newAchievements,
      containsAll([AchievementId.firstWin, AchievementId.flawless, AchievementId.hardWin]),
    );
    expect(h.stats.stats.of(Difficulty.hard).completed, 1);
    expect(h.stats.isUnlocked(AchievementId.firstWin), isTrue);
    expect(h.game.hasResumableGame, isFalse);
    expect(await h.storageRepo.loadGame(), isNull);
    await pumpEventQueue();
    expect(await h.leaderboard.topScores(Difficulty.hard), hasLength(1));
  });

  test('progress is saved automatically and can be resumed', () async {
    final h = await createHarness();
    await h.game.startNewGame(Difficulty.expert);
    h.game.selectCell(emptyCell);
    h.game.inputNumber(4);
    h.game.toggleNotesMode();
    h.game.selectCell(3);
    h.game.inputNumber(6);
    await pumpEventQueue();

    final h2 = await createHarness(reuseStorage: true);
    expect(h2.game.hasResumableGame, isTrue);
    final g = h2.game.game!;
    expect(g.difficulty, Difficulty.expert);
    expect(g.values[emptyCell], 4);
    expect(GameState.hasNote(g.notes[3], 6), isTrue);
  });

  test('daily challenge is deterministic and tracked for streaks', () async {
    final h = await createHarness();
    final h2 = await createHarness();
    // Use the real generator for both.
    final day = DateTime(2026, 12, 16); // Wednesday -> medium
    final a = GameProvider(
      gameRepository: h.storageRepo,
      leaderboardRepository: h.leaderboard,
      stats: h.stats,
      settings: () => currentSettings,
      puzzleFactory: inlineGenerator,
      clock: () => day,
    );
    final b = GameProvider(
      gameRepository: h2.storageRepo,
      leaderboardRepository: h2.leaderboard,
      stats: h2.stats,
      settings: () => currentSettings,
      puzzleFactory: inlineGenerator,
      clock: () => day,
    );
    await a.startDailyChallenge();
    await b.startDailyChallenge();
    expect(a.game!.puzzle, b.game!.puzzle);
    expect(a.game!.difficulty, Difficulty.medium);
    expect(a.game!.isDaily, isTrue);
    expect(a.hasDailyInProgress, isTrue);

    solveAllExcept(a, {});
    expect(a.game!.status, GameStatus.won);
    expect(h.stats.stats.lastDailyDate, '2026-12-16');
    expect(h.stats.stats.dailyCompleted, 1);
  });
}
