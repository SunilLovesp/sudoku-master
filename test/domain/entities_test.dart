import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/utils/date_key.dart';
import 'package:sudoku/core/utils/time_format.dart';
import 'package:sudoku/domain/entities/achievement.dart';
import 'package:sudoku/domain/entities/app_settings.dart';
import 'package:sudoku/domain/entities/difficulty.dart';
import 'package:sudoku/domain/entities/game_state.dart';
import 'package:sudoku/domain/entities/game_stats.dart';
import 'package:sudoku/domain/entities/reward_state.dart';
import 'package:sudoku/domain/logic/achievement_evaluator.dart';

import '../test_helpers.dart';

void main() {
  group('GameState', () {
    test('JSON round trip preserves everything', () {
      final g = GameState.fromPuzzle(knownPuzzle(Difficulty.hard), isDaily: true, dailyDate: '2026-12-19')
        ..values[2] = 4
        ..notes[3] = (1 << 2) | (1 << 6)
        ..hinted.add(2)
        ..elapsedSeconds = 125
        ..mistakes = 2
        ..hintsUsed = 1;
      final restored = GameState.fromJson(g.toJson());
      expect(restored.values, g.values);
      expect(restored.notes, g.notes);
      expect(restored.hinted, {2});
      expect(restored.puzzle, g.puzzle);
      expect(restored.solution, g.solution);
      expect(restored.difficulty, Difficulty.hard);
      expect(restored.elapsedSeconds, 125);
      expect(restored.mistakes, 2);
      expect(restored.hintsUsed, 1);
      expect(restored.isDaily, isTrue);
      expect(restored.dailyDate, '2026-12-19');
      expect(restored.isLocked(2), isTrue);
    });

    test('fromJson rejects corrupted data', () {
      final json = GameState.fromPuzzle(knownPuzzle()).toJson()..['values'] = '123';
      expect(() => GameState.fromJson(json), throwsFormatException);
      final bad = GameState.fromPuzzle(knownPuzzle()).toJson()..['solution'] = kPuzzle;
      expect(() => GameState.fromJson(bad), throwsFormatException);
    });

    test('snapshot / restore / reset', () {
      final g = GameState.fromPuzzle(knownPuzzle());
      final snap = g.snapshot();
      g.values[2] = 4;
      g.notes[3] = 8;
      g.hinted.add(2);
      g.restore(snap);
      expect(g.values, digits(kPuzzle));
      expect(g.notes.every((n) => n == 0), isTrue);
      expect(g.hinted, isEmpty);

      g
        ..values[2] = 9
        ..mistakes = 2
        ..elapsedSeconds = 50
        ..status = GameStatus.lost;
      g.reset();
      expect(g.values, digits(kPuzzle));
      expect(g.mistakes, 0);
      expect(g.elapsedSeconds, 0);
      expect(g.status, GameStatus.playing);
    });

    test('isError / isSolved', () {
      final g = GameState.fromPuzzle(knownPuzzle());
      g.values[2] = 9;
      expect(g.isError(2), isTrue);
      g.values.setAll(0, digits(kSolution));
      expect(g.isSolved, isTrue);
    });
  });

  group('GameStats', () {
    test('aggregates totals, best and average times', () {
      final s = GameStats();
      s.of(Difficulty.easy)
        ..played = 3
        ..completed = 2
        ..bestTimeSeconds = 200
        ..totalTimeSeconds = 500;
      s.of(Difficulty.hard)
        ..played = 1
        ..completed = 1
        ..bestTimeSeconds = 900
        ..totalTimeSeconds = 900;
      expect(s.totalPlayed, 4);
      expect(s.totalCompleted, 3);
      expect(s.winRate, closeTo(0.75, 1e-9));
      expect(s.bestTimeSeconds, 200);
      expect(s.averageTimeSeconds, 1400 ~/ 3);
    });

    test('daily streak increments on consecutive days and resets after a gap', () {
      final s = GameStats();
      s.recordDailyCompletion('2026-12-01');
      s.recordDailyCompletion('2026-12-02');
      s.recordDailyCompletion('2026-12-02'); // duplicate ignored
      s.recordDailyCompletion('2026-12-03');
      expect(s.dailyStreak, 3);
      expect(s.dailyCompleted, 3);
      expect(s.currentDailyStreak('2026-12-04'), 3); // still alive
      expect(s.currentDailyStreak('2026-12-05'), 0); // broken
      s.recordDailyCompletion('2026-12-06');
      expect(s.dailyStreak, 1);
      expect(s.bestDailyStreak, 3);
    });

    test('streaks work across month boundaries', () {
      final s = GameStats()
        ..recordDailyCompletion('2026-11-30')
        ..recordDailyCompletion('2026-12-01');
      expect(s.dailyStreak, 2);
    });

    test('JSON round trip', () {
      final s = GameStats()
        ..recordDailyCompletion('2026-12-01')
        ..flawlessWins = 2;
      s.of(Difficulty.expert).completed = 4;
      final r = GameStats.fromJson(s.toJson());
      expect(r.of(Difficulty.expert).completed, 4);
      expect(r.flawlessWins, 2);
      expect(r.lastDailyDate, '2026-12-01');
    });
  });

  group('RewardState', () {
    test('claiming grants hints once per day and tracks streak', () {
      final r = RewardState();
      expect(r.claim('2026-12-01'), RewardState.baseReward);
      expect(r.claim('2026-12-01'), 0);
      expect(r.loginStreak, 1);
      for (var d = 2; d <= 7; d++) {
        r.claim('2026-12-0$d');
      }
      expect(r.loginStreak, 7);
      expect(r.bonusHints, 6 * RewardState.baseReward + RewardState.weeklyReward);
      r.claim('2026-12-10'); // gap -> reset
      expect(r.loginStreak, 1);
    });
  });

  group('AchievementEvaluator', () {
    test('awards achievements from stats', () {
      const e = AchievementEvaluator();
      final s = GameStats();
      expect(e.earned(s), isEmpty);
      s.of(Difficulty.easy)
        ..completed = 1
        ..bestTimeSeconds = 120;
      s.flawlessWins = 1;
      expect(e.earned(s), containsAll([AchievementId.firstWin, AchievementId.flawless, AchievementId.speedEasy]));
      expect(e.earned(s), isNot(contains(AchievementId.expertWin)));
      for (final d in Difficulty.values) {
        s.of(d).completed = 3;
      }
      expect(e.earned(s), containsAll([AchievementId.allDifficulties, AchievementId.tenWins]));
    });
  });

  group('Utilities', () {
    test('formatDuration', () {
      expect(formatDuration(0), '00:00');
      expect(formatDuration(65), '01:05');
      expect(formatDuration(3725), '1:02:05');
    });

    test('DateKey', () {
      expect(DateKey.of(DateTime(2026, 3, 7)), '2026-03-07');
      expect(DateKey.daysBetween('2026-03-07', '2026-03-09'), 2);
      expect(DateKey.seedFor(DateTime(2026, 12, 19)), 20261219);
    });

    test('Settings JSON round trip & defaults', () {
      const s = AppSettings(themeMode: AppThemeMode.dark, languageCode: 'fr', showTimer: false);
      final r = AppSettings.fromJson(s.toJson());
      expect(r.themeMode, AppThemeMode.dark);
      expect(r.languageCode, 'fr');
      expect(r.showTimer, isFalse);
      expect(AppSettings.fromJson({'language': 'xx'}).languageCode, 'en');
    });

    test('daily difficulty rotates through the week', () {
      final days = List.generate(7, (i) => Difficulty.forDailyChallenge(DateTime(2026, 12, 14 + i)));
      expect(days.toSet(), Difficulty.values.toSet());
    });
  });
}
