import '../../domain/entities/game_stats.dart';
import '../../domain/entities/reward_state.dart';
import '../../domain/repositories/stats_repository.dart';
import '../datasources/local_storage.dart';

class LocalStatsRepository implements StatsRepository {
  LocalStatsRepository(this._storage);

  static const _statsKey = 'stats_v1';
  static const _achievementsKey = 'achievements_v1';
  static const _rewardsKey = 'rewards_v1';

  final LocalStorage _storage;

  @override
  Future<GameStats> loadStats() async {
    final json = _storage.readJson(_statsKey);
    return json == null ? GameStats() : GameStats.fromJson(json);
  }

  @override
  Future<void> saveStats(GameStats stats) => _storage.writeJson(_statsKey, stats.toJson());

  @override
  Future<Map<String, String>> loadAchievements() async {
    final json = _storage.readJson(_achievementsKey);
    if (json == null) return {};
    return {
      for (final e in json.entries)
        if (e.value is String) e.key: e.value as String,
    };
  }

  @override
  Future<void> saveAchievements(Map<String, String> unlocked) => _storage.writeJson(_achievementsKey, unlocked);

  @override
  Future<RewardState> loadRewards() async {
    final json = _storage.readJson(_rewardsKey);
    return json == null ? RewardState() : RewardState.fromJson(json);
  }

  @override
  Future<void> saveRewards(RewardState rewards) => _storage.writeJson(_rewardsKey, rewards.toJson());

  @override
  Future<void> clearAll() async {
    await _storage.remove(_statsKey);
    await _storage.remove(_achievementsKey);
    await _storage.remove(_rewardsKey);
  }
}
