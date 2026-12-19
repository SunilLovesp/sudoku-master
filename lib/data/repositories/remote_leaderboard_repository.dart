import '../../domain/entities/difficulty.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../../domain/repositories/leaderboard_repository.dart';

/// Placeholder for a future online leaderboard.
///
/// Wire this up to a backend of your choice, for example:
///  * `submitScore` -> POST /scores  { difficulty, time, mistakes, hints, player }
///  * `topScores`   -> GET  /scores?difficulty=hard&limit=10
///
/// Then register it in `main.dart` instead of (or alongside)
/// `LocalLeaderboardRepository`. Until then it is not used by the app.
class RemoteLeaderboardRepository implements LeaderboardRepository {
  RemoteLeaderboardRepository({required this.baseUrl});

  final Uri baseUrl;

  @override
  bool get isRemote => true;

  @override
  Future<void> submitScore(LeaderboardEntry entry) =>
      Future.error(UnsupportedError('Online leaderboard is not configured ($baseUrl)'));

  @override
  Future<List<LeaderboardEntry>> topScores(Difficulty difficulty, {int limit = 10}) =>
      Future.error(UnsupportedError('Online leaderboard is not configured ($baseUrl)'));

  @override
  Future<void> clear() async {}
}
