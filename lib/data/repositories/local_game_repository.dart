import 'package:flutter/foundation.dart';

import '../../domain/entities/game_state.dart';
import '../../domain/repositories/game_repository.dart';
import '../datasources/local_storage.dart';

class LocalGameRepository implements GameRepository {
  LocalGameRepository(this._storage);

  static const _key = 'saved_game_v1';
  final LocalStorage _storage;

  @override
  Future<GameState?> loadGame() async {
    final json = _storage.readJson(_key);
    if (json == null) return null;
    try {
      return GameState.fromJson(json);
    } catch (e) {
      debugPrint('LocalGameRepository: discarding unreadable save: $e');
      await _storage.remove(_key);
      return null;
    }
  }

  @override
  Future<void> saveGame(GameState game) => _storage.writeJson(_key, game.toJson());

  @override
  Future<void> clearGame() => _storage.remove(_key);
}
