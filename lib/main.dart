import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/services/feedback_service.dart';
import 'data/datasources/local_storage.dart';
import 'data/repositories/local_game_repository.dart';
import 'data/repositories/local_leaderboard_repository.dart';
import 'data/repositories/local_settings_repository.dart';
import 'data/repositories/local_stats_repository.dart';
import 'presentation/providers/game_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/stats_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Log uncaught errors instead of crashing silently.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('Flutter error: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    return true;
  };

  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);

  // ---- Composition root ------------------------------------------------------
  final storage = await LocalStorage.create();

  final settings = SettingsProvider(LocalSettingsRepository(storage));
  final stats = StatsProvider(LocalStatsRepository(storage));
  await Future.wait([settings.load(), stats.load()]);

  final leaderboard = LocalLeaderboardRepository(storage);
  final game = GameProvider(
    gameRepository: LocalGameRepository(storage),
    leaderboardRepository: leaderboard,
    stats: stats,
    settings: () => settings.settings,
    feedback: PlatformFeedbackService(
      soundEnabled: () => settings.settings.soundEnabled,
      vibrationEnabled: () => settings.settings.vibrationEnabled,
    ),
  );
  await game.init();

  runApp(SudokuApp(settings: settings, stats: stats, game: game, leaderboard: leaderboard));
}
