import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/data/repositories/local_stats_repository.dart';
import 'package:sudoku/domain/entities/achievement.dart';
import 'package:sudoku/domain/entities/difficulty.dart';
import 'package:sudoku/presentation/providers/stats_provider.dart';

import '../test_helpers.dart';

void main() {
  late DateTime now;
  late StatsProvider stats;

  setUp(() async {
    now = DateTime(2026, 12, 19);
    stats = StatsProvider(LocalStatsRepository(await freshStorage()), clock: () => now);
    await stats.load();
  });

  test('best time tracking (including a 0-second time)', () {
    stats.recordGameStarted(Difficulty.easy);
    final first = stats.recordWin(difficulty: Difficulty.easy, timeSeconds: 0, mistakes: 1, hintsUsed: 1);
    expect(first.isNewBest, isTrue);
    expect(stats.stats.of(Difficulty.easy).bestTime, 0);

    final second = stats.recordWin(difficulty: Difficulty.easy, timeSeconds: 30, mistakes: 1, hintsUsed: 1);
    expect(second.isNewBest, isFalse);
    expect(stats.stats.of(Difficulty.easy).averageTimeSeconds, 15);
  });

  test('achievements unlock once and persist', () async {
    final win = stats.recordWin(difficulty: Difficulty.expert, timeSeconds: 900, mistakes: 0, hintsUsed: 0);
    expect(win.newAchievements, containsAll([AchievementId.firstWin, AchievementId.expertWin]));
    final again = stats.recordWin(difficulty: Difficulty.expert, timeSeconds: 900, mistakes: 0, hintsUsed: 0);
    expect(again.newAchievements, isNot(contains(AchievementId.firstWin)));
  });

  test('daily challenge streak across days', () {
    for (var day = 15; day <= 17; day++) {
      now = DateTime(2026, 12, day);
      stats.recordWin(
        difficulty: Difficulty.medium,
        timeSeconds: 300,
        mistakes: 0,
        hintsUsed: 0,
        dailyDate: stats.todayKey,
      );
    }
    expect(stats.currentDailyStreak, 3);
    expect(stats.isDailyCompleted('2026-12-17'), isTrue);
    expect(stats.isUnlocked(AchievementId.streak3), isTrue);
    now = DateTime(2026, 12, 19); // missed the 18th
    expect(stats.currentDailyStreak, 0);
  });

  test('daily reward can be claimed once per day', () {
    expect(stats.canClaimDailyReward, isTrue);
    expect(stats.claimDailyReward(), 1);
    expect(stats.canClaimDailyReward, isFalse);
    expect(stats.claimDailyReward(), 0);
    now = DateTime(2026, 12, 20);
    expect(stats.canClaimDailyReward, isTrue);
    expect(stats.nextRewardAmount, 1);
  });

  test('reset clears progress but keeps bonus hints', () async {
    stats.claimDailyReward();
    stats.recordWin(difficulty: Difficulty.easy, timeSeconds: 100, mistakes: 0, hintsUsed: 0);
    await stats.resetAll();
    expect(stats.stats.totalCompleted, 0);
    expect(stats.unlockedCount, 0);
    expect(stats.bonusHints, 1);
  });
}
