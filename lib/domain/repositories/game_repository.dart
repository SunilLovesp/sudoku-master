import '../entities/game_state.dart';

/// Persists the in-progress game so it can be resumed later.
abstract class GameRepository {
  Future<GameState?> loadGame();
  Future<void> saveGame(GameState game);
  Future<void> clearGame();
}
