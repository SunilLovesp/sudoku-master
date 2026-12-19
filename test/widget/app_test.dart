import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/app.dart';
import 'package:sudoku/data/repositories/local_game_repository.dart';
import 'package:sudoku/data/repositories/local_leaderboard_repository.dart';
import 'package:sudoku/data/repositories/local_settings_repository.dart';
import 'package:sudoku/data/repositories/local_stats_repository.dart';
import 'package:sudoku/domain/entities/game_state.dart';
import 'package:sudoku/presentation/providers/game_provider.dart';
import 'package:sudoku/presentation/providers/settings_provider.dart';
import 'package:sudoku/presentation/providers/stats_provider.dart';
import 'package:sudoku/presentation/widgets/sudoku_cell.dart';

import '../test_helpers.dart';

Future<GameProvider> pumpApp(WidgetTester tester, {Size size = const Size(400, 860)}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  late GameProvider game;
  await tester.runAsync(() async {
    final storage = await freshStorage();
    final settings = SettingsProvider(LocalSettingsRepository(storage));
    final stats = StatsProvider(LocalStatsRepository(storage));
    await settings.load();
    await stats.load();
    final leaderboard = LocalLeaderboardRepository(storage);
    game = GameProvider(
      gameRepository: LocalGameRepository(storage),
      leaderboardRepository: leaderboard,
      stats: stats,
      settings: () => settings.settings,
      puzzleFactory: knownPuzzleFactory,
    );
    await game.init();
    await tester.pumpWidget(SudokuApp(settings: settings, stats: stats, game: game, leaderboard: leaderboard));
  });
  await tester.pumpAndSettle();
  return game;
}

Finder padKey(int d) => find.byKey(ValueKey('numpad_$d'));

void main() {
  testWidgets('home screen shows title, play and menu', (tester) async {
    await pumpApp(tester);
    expect(find.text('Sudoku Master'), findsOneWidget);
    expect(find.text('Daily Challenge'), findsOneWidget);
    expect(find.text('Statistics'), findsWidgets);
    expect(find.text('Expert'), findsOneWidget);
    expect(find.text('Daily Reward'), findsOneWidget);
  });

  testWidgets('play a game: select cell, enter number, undo, timer, win', (tester) async {
    final game = await pumpApp(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Play').first);
    await tester.pumpAndSettle();
    expect(find.byType(SudokuCell), findsNWidgets(81));

    // Select empty cell (index 2) and enter the correct digit 4.
    await tester.tap(find.byType(SudokuCell).at(2));
    await tester.pump();
    await tester.tap(padKey(4));
    await tester.pump();
    expect(game.game!.values[2], 4);

    // Undo via the action bar.
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(game.game!.values[2], 0);

    // Timer runs while on screen.
    await tester.pump(const Duration(seconds: 3));
    expect(game.elapsed.value, greaterThanOrEqualTo(2));

    // Pause hides the board.
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.text('Paused'), findsOneWidget);
    final pausedAt = game.elapsed.value;
    await tester.pump(const Duration(seconds: 3));
    expect(game.elapsed.value, pausedAt);
    await tester.tap(find.widgetWithText(FilledButton, 'Resume'));
    await tester.pump();

    // Solve all but one cell programmatically, then finish via the UI.
    final g = game.game!;
    for (var i = 3; i < 81; i++) {
      if (g.values[i] != 0) continue;
      game.selectCell(i);
      game.inputNumber(g.solution[i]);
    }
    await tester.pump();
    await tester.tap(find.byType(SudokuCell).at(2));
    await tester.pump();
    await tester.tap(padKey(4));
    await tester.pumpAndSettle();

    expect(g.status, GameStatus.won);
    expect(find.text('Puzzle Solved!'), findsOneWidget);
    expect(find.text('New best time!'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Sudoku Master'), findsOneWidget);
  });

  testWidgets('restart asks for confirmation', (tester) async {
    final game = await pumpApp(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Play').first);
    await tester.pumpAndSettle();
    game.selectCell(2);
    game.inputNumber(4);
    await tester.pump();

    await tester.tap(find.byTooltip('Restart'));
    await tester.pumpAndSettle();
    expect(find.text('Restart puzzle?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(game.game!.values[2], 4);

    await tester.tap(find.byTooltip('Restart'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restart'));
    await tester.pumpAndSettle();
    expect(game.game!.values[2], 0);

    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('landscape layout renders without overflow', (tester) async {
    await pumpApp(tester, size: const Size(900, 420));
    final play = find.widgetWithText(FilledButton, 'Play').first;
    await tester.ensureVisible(play);
    await tester.pumpAndSettle();
    await tester.tap(play);
    await tester.pumpAndSettle();
    expect(find.byType(SudokuCell), findsNWidgets(81));
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('statistics, achievements, leaderboard and settings open', (tester) async {
    await pumpApp(tester, size: const Size(400, 1000));
    for (final label in ['Statistics', 'Achievements', 'Leaderboard', 'Settings']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, label), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('switching language and theme updates the UI', (tester) async {
    await pumpApp(tester, size: const Size(400, 1000));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(ListView))).brightness, Brightness.dark);

    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
  });
}
