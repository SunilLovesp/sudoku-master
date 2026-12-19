import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/time_format.dart';
import '../../domain/entities/achievement.dart';
import '../../domain/entities/difficulty.dart';
import '../providers/game_provider.dart';
import '../providers/stats_provider.dart';
import '../widgets/app_logo.dart';
import '../widgets/common.dart';
import '../widgets/difficulty_selector.dart';
import '../widgets/home_cards.dart';
import 'achievements_screen.dart';
import 'game_screen.dart';
import 'leaderboard_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Difficulty _difficulty = Difficulty.easy;

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<bool> _confirmReplaceGame() async {
    final game = context.read<GameProvider>();
    if (!game.hasResumableGame) return true;
    return showConfirmDialog(
      context,
      title: context.tr('start_new_title'),
      message: context.tr('start_new_message'),
      confirmLabel: context.tr('start_new_confirm'),
    );
  }

  Future<void> _play() async {
    if (!await _confirmReplaceGame() || !mounted) return;
    context.read<GameProvider>().startNewGame(_difficulty);
    _open(const GameScreen());
  }

  void _continue() => _open(const GameScreen());

  Future<void> _playDaily() async {
    final game = context.read<GameProvider>();
    if (!game.hasDailyInProgress && !await _confirmReplaceGame()) return;
    if (!mounted) return;
    game.startDailyChallenge();
    _open(const GameScreen());
  }

  void _claimReward() {
    final amount = context.read<StatsProvider>().claimDailyReward();
    if (amount > 0) {
      showAppSnackBar(context, context.tr('reward_claimed', {'n': amount}), icon: Icons.card_giftcard_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final game = context.watch<GameProvider>();
    final stats = context.watch<StatsProvider>();
    final today = DateTime.now();
    final saved = game.game;

    Duration delay(int i) => Duration(milliseconds: 60 * i);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: MaxWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top bar: streak + bonus hints + settings.
                Row(
                  children: [
                    InfoChip(
                      icon: Icons.local_fire_department_rounded,
                      label: '${stats.currentDailyStreak}',
                      color: scheme.error,
                    ),
                    const SizedBox(width: 8),
                    InfoChip(icon: Icons.lightbulb_rounded, label: '${stats.bonusHints}', color: scheme.tertiary),
                    const Spacer(),
                    IconButton(
                      tooltip: context.tr('settings'),
                      onPressed: () => _open(const SettingsScreen()),
                      icon: const Icon(Icons.settings_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FadeSlideIn(
                  child: Column(
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.6, end: 1),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.elasticOut,
                        builder: (context, s, child) => Transform.scale(scale: s, child: child),
                        child: const AppLogo(size: 92),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        context.tr('app_name'),
                        style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr('app_tagline'),
                        style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  child: stats.canClaimDailyReward
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: FadeSlideIn(
                            delay: delay(1),
                            child: DailyRewardCard(
                              day: stats.rewards.streakIfClaimed(stats.todayKey),
                              amount: stats.nextRewardAmount,
                              onClaim: _claimReward,
                            ),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                FadeSlideIn(
                  delay: delay(2),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            context.tr('select_difficulty'),
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 12),
                          DifficultySelector(selected: _difficulty, onChanged: (d) => setState(() => _difficulty = d)),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _play,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(context.tr('play')),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 250),
                            child: game.hasResumableGame && saved != null
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: OutlinedButton(
                                      onPressed: _continue,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.history_rounded),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              '${context.tr('continue_game')} • '
                                              '${context.tr(saved.difficulty.labelKey)} • '
                                              '${formatDuration(saved.elapsedSeconds)}',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : const SizedBox(width: double.infinity),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FadeSlideIn(
                  delay: delay(3),
                  child: DailyChallengeCard(
                    date: today,
                    difficulty: Difficulty.forDailyChallenge(today),
                    streak: stats.currentDailyStreak,
                    completed: stats.isDailyCompleted(stats.todayKey),
                    inProgress: game.hasDailyInProgress,
                    onPlay: _playDaily,
                  ),
                ),
                const SizedBox(height: 16),
                FadeSlideIn(
                  delay: delay(4),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final tileWidth = (c.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: tileWidth,
                            child: MenuTile(
                              icon: Icons.bar_chart_rounded,
                              label: context.tr('statistics'),
                              subtitle: context.tr('wins_count', {'n': stats.stats.totalCompleted}),
                              onTap: () => _open(const StatisticsScreen()),
                            ),
                          ),
                          SizedBox(
                            width: tileWidth,
                            child: MenuTile(
                              icon: Icons.emoji_events_rounded,
                              label: context.tr('achievements'),
                              subtitle: '${stats.unlockedCount}/${AchievementId.values.length}',
                              onTap: () => _open(const AchievementsScreen()),
                            ),
                          ),
                          SizedBox(
                            width: tileWidth,
                            child: MenuTile(
                              icon: Icons.leaderboard_rounded,
                              label: context.tr('leaderboard'),
                              subtitle: context.tr('best_times'),
                              onTap: () => _open(const LeaderboardScreen()),
                            ),
                          ),
                          SizedBox(
                            width: tileWidth,
                            child: MenuTile(
                              icon: Icons.settings_rounded,
                              label: context.tr('settings'),
                              subtitle: context.tr('customize'),
                              onTap: () => _open(const SettingsScreen()),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
