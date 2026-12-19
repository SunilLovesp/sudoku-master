# Sudoku Master

A modern, fully playable Sudoku game for Android and iOS, built with Flutter (Material 3, light and dark themes).

<p>
  <img src="docs/screenshots/01_home_light.png" width="190" alt="Home screen">
  <img src="docs/screenshots/02_game_light.png" width="190" alt="Gameplay">
  <img src="docs/screenshots/03_game_dark_notes.png" width="190" alt="Dark mode with notes">
  <img src="docs/screenshots/04_victory.png" width="190" alt="Victory screen">
</p>

## Features

**Gameplay**
- Puzzles are generated on the device, and every puzzle has **exactly one solution**.
- Four difficulty levels: Easy, Medium, Hard and Expert.
- Tapping a cell highlights it, along with its row, column and box. Matching numbers and notes are highlighted too.
- Givens, your entries, revealed hints and wrong entries each have their own style.
- 1–9 keypad that shows how many of each digit are left. A digit is marked ✓ once all nine are placed.
- Erase, Undo and Redo.
- **Notes (pencil) mode** for candidate numbers. Notes are cleared from the row, column and box when you place a number (can be turned off).
- A short flash animation when a row, column or box is completed.
- Mistake counter (3-mistake limit), and a game over screen with *Try Again* or *New Game*.
- Hints: 3 free per game, plus bonus hints from daily rewards. A hint reveals the selected cell, or the most constrained cell if the selected one doesn't need help.
- Timer with pause/resume. The game pauses itself when the app goes to the background.
- The game is saved after every move and every 10 seconds, and you can resume it from the home screen.
- Victory screen with a confetti animation, your time, a new-best-time badge and newly unlocked achievements.
- You're asked to confirm before restarting or replacing a game in progress.

**Progression**
- **Daily Challenge**: the same puzzle for everyone on a given date (seeded by the date). The difficulty changes with the day of the week.
- Daily challenge streak and best streak.
- **Daily rewards**: bonus hints each day, and a bigger reward every 7th day in a row.
- 13 **achievement badges** (first win, flawless, no hints, speed runs, Expert solved, streaks, …).
- **Statistics**: games played and completed, win %, best and average time, a breakdown by difficulty, and the daily streak.
- **Leaderboard**: your top 10 times per difficulty on this device. The data layer is ready for online rankings (see below).

**Settings**: theme (system, light or dark), sound, vibration, highlight mistakes, highlight same numbers, auto-remove notes, show timer, language (English, Español, Français, Deutsch) and reset statistics.

## Getting started

Requirements: Flutter 3.47+ (Dart 3.13+), matching the SDK constraint in `pubspec.yaml`.

```bash
flutter pub get
flutter run                 # on a connected device or emulator
flutter test                # run all tests
flutter analyze             # static analysis
```

Release builds:

```bash
flutter build apk --release        # Android
flutter build appbundle --release  # Android (Play Store)
flutter build ios --release        # iOS (needs signing set up in Xcode)
```

## Architecture

The code follows Clean Architecture with three layers. Dependencies point inwards: `presentation → domain ← data`.

```
lib/
├── main.dart                 # Composition root: builds repositories & providers
├── app.dart                  # MaterialApp, themes, localization, providers
├── core/
│   ├── l10n/                 # AppStrings + translation tables (en/es/fr/de)
│   ├── services/             # Sound & haptic feedback
│   ├── theme/                # Material 3 theme + SudokuColors extension
│   └── utils/                # Date keys, time formatting
├── domain/                   # Pure Dart, no Flutter UI dependencies
│   ├── entities/             # GameState, GameStats, AppSettings, Difficulty, ...
│   ├── logic/                # AchievementEvaluator
│   ├── repositories/         # Abstract repository interfaces
│   └── sudoku/               # Rules, solver, generator
├── data/
│   ├── datasources/          # LocalStorage (SharedPreferences + JSON)
│   └── repositories/         # Local*Repository implementations, remote leaderboard stub
└── presentation/
    ├── providers/            # GameProvider, StatsProvider, SettingsProvider (ChangeNotifier)
    ├── screens/              # Home, Game, Statistics, Achievements, Leaderboard, Settings
    └── widgets/              # Board, cell, keypad, action bar, overlays, confetti, ...
```

### Key design decisions

- **State management**: Provider with `ChangeNotifier`. The timer is published through a separate `ValueNotifier`, so the board doesn't rebuild every second.
- **Storage**: `shared_preferences` holding versioned JSON documents. Corrupted entries are discarded instead of crashing the app.
- **Generation off the UI thread**: puzzles are generated with `compute()` in a background isolate. A loading state is shown in the meantime.
- **Undo/redo**: before each move the board is snapshotted (values, notes and hinted cells), and the history is capped at 200 moves.
- **Notes** are stored as a 9-bit mask per cell.
- **Error handling**: storage, generation and feedback errors are caught and logged. Global Flutter and platform error handlers are set up in `main.dart`.

### Puzzle generation and solving

`domain/sudoku/sudoku_solver.dart` is a backtracking solver. It uses bitmasks for the row, column and box constraints, and always fills the empty cell with the fewest candidates first. It can:
- solve a grid (optionally trying digits in random order, which is how full grids are created)
- count solutions up to a limit, which is how uniqueness is checked

`domain/sudoku/sudoku_generator.dart`:
1. Builds a random solved grid.
2. Removes clues in random order, in symmetric pairs first and then one at a time. After each removal it checks that the puzzle still has exactly one solution, and puts the clue back if not.
3. Stops at the target clue count for the difficulty (Easy 42, Medium 34, Hard 29, Expert ~24). It never gives up uniqueness to reach the target.

A seed makes generation deterministic. The daily challenge uses `yyyymmdd` as its seed.

### Adding an online leaderboard

`LeaderboardRepository` (`domain/repositories/leaderboard_repository.dart`) is the extension point. Implement it against your backend; `data/repositories/remote_leaderboard_repository.dart` is a starting stub. Then pass your implementation to `SudokuApp` and `GameProvider` in `main.dart`. The leaderboard screen detects remote repositories through `isRemote`.

### Adding a language

Add a map to `lib/core/l10n/translations.dart` and its code to `AppSettings.supportedLanguages`. A test fails if any key is missing.

## Tests

`flutter test` runs 68 tests:

| File | Covers |
| --- | --- |
| `test/domain/sudoku_solver_test.dart` | Solving, solution counting, invalid and unsolvable grids |
| `test/domain/sudoku_generator_test.dart` | Valid grids, **unique solutions** for every difficulty, clue counts, determinism |
| `test/domain/sudoku_rules_test.dart` | Geometry, placement validation, conflicts, completed units |
| `test/domain/entities_test.dart` | Save/restore JSON, streaks, rewards, achievements, utilities |
| `test/presentation/game_provider_test.dart` | Placing numbers, mistakes, game over, notes, undo/redo, hints, winning, autosave/resume, daily challenge |
| `test/presentation/stats_provider_test.dart` | Best times, achievements, daily streaks, rewards, reset |
| `test/l10n_test.dart` | Every language has every key; every key used in code exists |
| `test/widget/app_test.dart` | Full UI flows: play to victory, pause, restart confirmation, landscape, navigation, theme and language switching |

## Notes

- Sound uses the platform's built-in system click and alert sounds (no audio assets). On iOS, system sounds are limited, but haptics work.
- The 3-mistake limit applies only while **Highlight mistakes** is on. With it off, mistakes stay hidden, so there's no limit.
