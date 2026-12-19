import '../entities/difficulty.dart';
import '../entities/leaderboard_entry.dart';

/// Leaderboard abstraction.
///
/// The app ships with a local implementation. To add online rankings,
/// implement this interface against your backend (e.g. Firebase, Supabase or
/// a REST API) and swap it in where repositories are created in `main.dart`.
/// See `RemoteLeaderboardRepository` for a starting point.
abstract class LeaderboardRepository {
  /// Whether scores are shared online.
  bool get isRemote;

  Future<void> submitScore(LeaderboardEntry entry);

  /// Best (fastest) scores for [difficulty], ordered fastest first.
  Future<List<LeaderboardEntry>> topScores(Difficulty difficulty, {int limit = 10});

  Future<void> clear();
}
