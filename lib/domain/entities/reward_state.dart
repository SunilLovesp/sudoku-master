import '../../core/utils/date_key.dart';

/// Daily login rewards. Claiming each day grants bonus hints; every 7th
/// consecutive day grants a bigger reward.
class RewardState {
  RewardState({this.bonusHints = 0, this.lastClaimDate, this.loginStreak = 0});

  static const int baseReward = 1;
  static const int weeklyReward = 3;

  int bonusHints;
  String? lastClaimDate;
  int loginStreak;

  bool canClaim(String todayKey) => lastClaimDate != todayKey;

  /// The streak the player will have after claiming today.
  int streakIfClaimed(String todayKey) {
    final last = lastClaimDate;
    if (last == null) return 1;
    final gap = DateKey.daysBetween(last, todayKey);
    if (gap == 0) return loginStreak;
    return gap == 1 ? loginStreak + 1 : 1;
  }

  int rewardFor(int streak) => streak % 7 == 0 ? weeklyReward : baseReward;

  /// Current streak for display (0 if it has been broken).
  int currentStreak(String todayKey) {
    final last = lastClaimDate;
    if (last == null) return 0;
    return DateKey.daysBetween(last, todayKey) <= 1 ? loginStreak : 0;
  }

  /// Claims today's reward and returns the number of hints granted
  /// (0 if already claimed).
  int claim(String todayKey) {
    if (!canClaim(todayKey)) return 0;
    loginStreak = streakIfClaimed(todayKey);
    lastClaimDate = todayKey;
    final amount = rewardFor(loginStreak);
    bonusHints += amount;
    return amount;
  }

  Map<String, dynamic> toJson() => {
    'bonusHints': bonusHints,
    'lastClaimDate': lastClaimDate,
    'loginStreak': loginStreak,
  };

  factory RewardState.fromJson(Map<String, dynamic> json) => RewardState(
    bonusHints: (json['bonusHints'] as num?)?.toInt() ?? 0,
    lastClaimDate: json['lastClaimDate'] as String?,
    loginStreak: (json['loginStreak'] as num?)?.toInt() ?? 0,
  );
}
