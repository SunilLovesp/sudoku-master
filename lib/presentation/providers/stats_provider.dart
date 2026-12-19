import 'package:flutter/foundation.dart';

import '../../core/utils/date_key.dart';
import '../../domain/entities/achievement.dart';
import '../../domain/entities/difficulty.dart';
import '../../domain/entities/game_stats.dart';
import '../../domain/entities/reward_state.dart';
import '../../domain/logic/achievement_evaluator.dart';
import '../../domain/repositories/stats_repository.dart';

/// Outcome of recording a win.
class WinRecord {
  const WinRecord({required this.isNewBest, required this.newAchievements});

  final bool isNewBest;
  final List<AchievementId> newAchievements;
}

/// Holds statistics, achievements, streaks and daily rewards.
class StatsProvider extends ChangeNotifier {
  StatsProvider(this._repository, {DateTime Function()? clock, this._evaluator = const AchievementEvaluator()})
    : _clock = clock ?? DateTime.now;

  final StatsRepository _repository;
  final DateTime Function() _clock;
  final AchievementEvaluator _evaluator;

  GameStats _stats = GameStats();
  Map<String, String> _unlocked = {};
  RewardState _rewards = RewardState();

  GameStats get stats => _stats;
  RewardState get rewards => _rewards;
  String get todayKey => DateKey.of(_clock());

  Future<void> load() async {
    try {
      _stats = await _repository.loadStats();
      _unlocked = await _repository.loadAchievements();
      _rewards = await _repository.loadRewards();
    } catch (e) {
      debugPrint('StatsProvider: failed to load ($e)');
    }
    notifyListeners();
  }

  // ---- Games ---------------------------------------------------------------

  void recordGameStarted(Difficulty difficulty) {
    _stats.of(difficulty).played++;
    _saveStats();
    notifyListeners();
  }

  WinRecord recordWin({
    required Difficulty difficulty,
    required int timeSeconds,
    required int mistakes,
    required int hintsUsed,
    String? dailyDate,
  }) {
    final d = _stats.of(difficulty);
    final best = d.bestTimeSeconds;
    final isNewBest = best == null || timeSeconds < best;
    d.completed++;
    d.totalTimeSeconds += timeSeconds;
    if (isNewBest) d.bestTimeSeconds = timeSeconds;
    if (mistakes == 0) _stats.flawlessWins++;
    if (hintsUsed == 0) _stats.noHintWins++;
    if (dailyDate != null) _stats.recordDailyCompletion(dailyDate);

    final newAchievements = _unlockAchievements();
    _saveStats();
    notifyListeners();
    return WinRecord(isNewBest: isNewBest, newAchievements: newAchievements);
  }

  bool isDailyCompleted(String dateKey) => _stats.lastDailyDate == dateKey;

  int get currentDailyStreak => _stats.currentDailyStreak(todayKey);

  // ---- Achievements --------------------------------------------------------

  bool isUnlocked(AchievementId id) => _unlocked.containsKey(id.name);

  String? unlockedOn(AchievementId id) => _unlocked[id.name];

  int get unlockedCount => AchievementId.values.where(isUnlocked).length;

  List<AchievementId> _unlockAchievements() {
    final earned = _evaluator.earned(_stats);
    final fresh = earned.where((a) => !isUnlocked(a)).toList();
    if (fresh.isNotEmpty) {
      for (final a in fresh) {
        _unlocked[a.name] = todayKey;
      }
      _repository.saveAchievements(_unlocked);
    }
    return fresh;
  }

  // ---- Rewards & hints -----------------------------------------------------

  bool get canClaimDailyReward => _rewards.canClaim(todayKey);

  int get loginStreak => _rewards.currentStreak(todayKey);

  int get nextRewardAmount => _rewards.rewardFor(_rewards.streakIfClaimed(todayKey));

  int get bonusHints => _rewards.bonusHints;

  /// Returns the number of hints granted.
  int claimDailyReward() {
    final amount = _rewards.claim(todayKey);
    if (amount > 0) {
      _repository.saveRewards(_rewards);
      notifyListeners();
    }
    return amount;
  }

  bool useBonusHint() {
    if (_rewards.bonusHints <= 0) return false;
    _rewards.bonusHints--;
    _repository.saveRewards(_rewards);
    notifyListeners();
    return true;
  }

  // ---- Maintenance -----------------------------------------------------------

  Future<void> resetAll() async {
    final bonus = _rewards;
    _stats = GameStats();
    _unlocked = {};
    await _repository.clearAll();
    // Keep earned hints & login streak; only progress stats are reset.
    _rewards = bonus;
    await _repository.saveRewards(_rewards);
    notifyListeners();
  }

  void _saveStats() => _repository.saveStats(_stats);
}
