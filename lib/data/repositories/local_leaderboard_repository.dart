import '../../domain/entities/difficulty.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../../domain/repositories/leaderboard_repository.dart';
import '../datasources/local_storage.dart';

/// Stores the player's personal top times per difficulty on device.
class LocalLeaderboardRepository implements LeaderboardRepository {
  LocalLeaderboardRepository(this._storage);

  static const int maxEntries = 10;
  final LocalStorage _storage;

  String _key(Difficulty d) => 'leaderboard_${d.name}_v1';

  @override
  bool get isRemote => false;

  @override
  Future<void> submitScore(LeaderboardEntry entry) async {
    final entries = await topScores(entry.difficulty, limit: maxEntries)
      ..add(entry)
      ..sort(_compare);
    await _storage.writeJson(_key(entry.difficulty), entries.take(maxEntries).map((e) => e.toJson()).toList());
  }

  @override
  Future<List<LeaderboardEntry>> topScores(Difficulty difficulty, {int limit = 10}) async {
    final raw = _storage.readJsonList(_key(difficulty)) ?? const [];
    final entries = raw.whereType<Map>().map((m) => LeaderboardEntry.fromJson(m.cast<String, dynamic>())).toList()
      ..sort(_compare);
    return entries.take(limit).toList();
  }

  @override
  Future<void> clear() async {
    for (final d in Difficulty.values) {
      await _storage.remove(_key(d));
    }
  }

  static int _compare(LeaderboardEntry a, LeaderboardEntry b) {
    final byTime = a.timeSeconds.compareTo(b.timeSeconds);
    return byTime != 0 ? byTime : a.mistakes.compareTo(b.mistakes);
  }
}
