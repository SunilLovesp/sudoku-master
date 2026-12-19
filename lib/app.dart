import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'domain/repositories/leaderboard_repository.dart';
import 'presentation/providers/game_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/stats_provider.dart';
import 'presentation/screens/home_screen.dart';

/// Root widget. Dependencies are created in `main.dart` (composition root)
/// and injected here, which keeps the widget tree easy to test.
class SudokuApp extends StatelessWidget {
  const SudokuApp({
    super.key,
    required this.settings,
    required this.stats,
    required this.game,
    required this.leaderboard,
  });

  final SettingsProvider settings;
  final StatsProvider stats;
  final GameProvider game;
  final LeaderboardRepository leaderboard;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: stats),
        ChangeNotifierProvider.value(value: game),
        Provider<LeaderboardRepository>.value(value: leaderboard),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) => MaterialApp(
          title: 'Sudoku Master',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          locale: settings.locale,
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
