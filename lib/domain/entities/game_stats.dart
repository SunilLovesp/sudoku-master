import '../../core/utils/date_key.dart';
import 'difficulty.dart';

class DifficultyStats {
  DifficultyStats({this.played = 0, this.completed = 0, this.bestTimeSeconds, this.totalTimeSeconds = 0});

  int played;
  int completed;

  /// `null` until a game of this difficulty is completed.
  int? bestTimeSeconds;
  int totalTimeSeconds;

  double get winRate => played == 0 ? 0 : completed / played;

  int? get averageTimeSeconds => completed == 0 ? null : totalTimeSeconds ~/ completed;

  int? get bestTime => bestTimeSeconds;

  Map<String, dynamic> toJson() => {
    'played': played,
    'completed': completed,
    'best': bestTimeSeconds,
    'total': totalTimeSeconds,
  };

  factory DifficultyStats.fromJson(Map<String, dynamic>? json) {
    if (json == null) return DifficultyStats();
    int read(String k) => (json[k] as num?)?.toInt() ?? 0;
    return DifficultyStats(
      played: read('played'),
      completed: read('completed'),
      bestTimeSeconds: (json['best'] as num?)?.toInt(),
      totalTimeSeconds: read('total'),
    );
  }
}

/// Aggregated player statistics.
class GameStats {
  GameStats({
    Map<Difficulty, DifficultyStats>? byDifficulty,
    this.dailyStreak = 0,
    this.bestDailyStreak = 0,
    this.dailyCompleted = 0,
    this.lastDailyDate,
    this.flawlessWins = 0,
    this.noHintWins = 0,
  }) : byDifficulty = {for (final d in Difficulty.values) d: byDifficulty?[d] ?? DifficultyStats()};

  final Map<Difficulty, DifficultyStats> byDifficulty;

  /// Streak value as of [lastDailyDate]. Use [currentDailyStreak] for display.
  int dailyStreak;
  int bestDailyStreak;
  int dailyCompleted;
  String? lastDailyDate;
  int flawlessWins;
  int noHintWins;

  DifficultyStats of(Difficulty d) => byDifficulty[d]!;

  int get totalPlayed => byDifficulty.values.fold(0, (s, e) => s + e.played);
  int get totalCompleted => byDifficulty.values.fold(0, (s, e) => s + e.completed);
  double get winRate => totalPlayed == 0 ? 0 : totalCompleted / totalPlayed;

  int? get bestTimeSeconds {
    final times = byDifficulty.values.map((e) => e.bestTime).whereType<int>();
    return times.isEmpty ? null : times.reduce((a, b) => a < b ? a : b);
  }

  int? get averageTimeSeconds {
    final completed = totalCompleted;
    if (completed == 0) return null;
    final total = byDifficulty.values.fold(0, (s, e) => s + e.totalTimeSeconds);
    return total ~/ completed;
  }

  /// The streak is still alive if the last daily was completed today or yesterday.
  int currentDailyStreak(String todayKey) {
    final last = lastDailyDate;
    if (last == null) return 0;
    final gap = DateKey.daysBetween(last, todayKey);
    return gap <= 1 ? dailyStreak : 0;
  }

  /// Records completion of the daily challenge for [dateKey].
  void recordDailyCompletion(String dateKey) {
    final last = lastDailyDate;
    if (last == null) {
      dailyStreak = 1;
    } else {
      final gap = DateKey.daysBetween(last, dateKey);
      if (gap < 0) return; // older puzzle; doesn't affect streak
      if (gap == 0) return; // already counted today
      dailyStreak = gap == 1 ? dailyStreak + 1 : 1;
    }
    dailyCompleted++;
    lastDailyDate = dateKey;
    if (dailyStreak > bestDailyStreak) bestDailyStreak = dailyStreak;
  }

  Map<String, dynamic> toJson() => {
    'byDifficulty': {for (final e in byDifficulty.entries) e.key.name: e.value.toJson()},
    'dailyStreak': dailyStreak,
    'bestDailyStreak': bestDailyStreak,
    'dailyCompleted': dailyCompleted,
    'lastDailyDate': lastDailyDate,
    'flawlessWins': flawlessWins,
    'noHintWins': noHintWins,
  };

  factory GameStats.fromJson(Map<String, dynamic> json) {
    final raw = json['byDifficulty'];
    final map = raw is Map ? raw : const {};
    int read(String k) => (json[k] as num?)?.toInt() ?? 0;
    return GameStats(
      byDifficulty: {
        for (final d in Difficulty.values) d: DifficultyStats.fromJson((map[d.name] as Map?)?.cast<String, dynamic>()),
      },
      dailyStreak: read('dailyStreak'),
      bestDailyStreak: read('bestDailyStreak'),
      dailyCompleted: read('dailyCompleted'),
      lastDailyDate: json['lastDailyDate'] as String?,
      flawlessWins: read('flawlessWins'),
      noHintWins: read('noHintWins'),
    );
  }
}
