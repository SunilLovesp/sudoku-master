import '../entities/game_stats.dart';
import '../entities/reward_state.dart';

/// Persists statistics, unlocked achievements and daily rewards.
abstract class StatsRepository {
  Future<GameStats> loadStats();
  Future<void> saveStats(GameStats stats);

  /// Map of achievement name -> date key it was unlocked.
  Future<Map<String, String>> loadAchievements();
  Future<void> saveAchievements(Map<String, String> unlocked);

  Future<RewardState> loadRewards();
  Future<void> saveRewards(RewardState rewards);

  Future<void> clearAll();
}
