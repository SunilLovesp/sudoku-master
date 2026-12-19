import '../entities/achievement.dart';
import '../entities/difficulty.dart';
import '../entities/game_stats.dart';

/// Determines which achievements are earned from the player's statistics.
/// Evaluation is idempotent: it depends only on the (already updated) stats.
class AchievementEvaluator {
  const AchievementEvaluator();

  static const int speedEasySeconds = 5 * 60;
  static const int speedMediumSeconds = 10 * 60;

  Set<AchievementId> earned(GameStats stats) {
    final result = <AchievementId>{};
    final wins = stats.totalCompleted;
    if (wins >= 1) result.add(AchievementId.firstWin);
    if (wins >= 10) result.add(AchievementId.tenWins);
    if (wins >= 50) result.add(AchievementId.fiftyWins);
    if (stats.flawlessWins >= 1) result.add(AchievementId.flawless);
    if (stats.noHintWins >= 1) result.add(AchievementId.noHints);

    final easyBest = stats.of(Difficulty.easy).bestTime;
    if (easyBest != null && easyBest <= speedEasySeconds) result.add(AchievementId.speedEasy);
    final mediumBest = stats.of(Difficulty.medium).bestTime;
    if (mediumBest != null && mediumBest <= speedMediumSeconds) {
      result.add(AchievementId.speedMedium);
    }

    if (stats.of(Difficulty.hard).completed >= 1) result.add(AchievementId.hardWin);
    if (stats.of(Difficulty.expert).completed >= 1) result.add(AchievementId.expertWin);
    if (Difficulty.values.every((d) => stats.of(d).completed >= 1)) {
      result.add(AchievementId.allDifficulties);
    }
    if (stats.dailyCompleted >= 1) result.add(AchievementId.dailyFirst);
    if (stats.bestDailyStreak >= 3) result.add(AchievementId.streak3);
    if (stats.bestDailyStreak >= 7) result.add(AchievementId.streak7);
    return result;
  }
}
