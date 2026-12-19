import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/time_format.dart';
import '../../domain/entities/difficulty.dart';
import '../providers/stats_provider.dart';
import '../widgets/common.dart';
import 'leaderboard_screen.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StatsProvider>();
    final stats = provider.stats;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final cards = [
      _StatCard(icon: Icons.grid_view_rounded, label: context.tr('games_played'), value: '${stats.totalPlayed}'),
      _StatCard(
        icon: Icons.check_circle_rounded,
        label: context.tr('games_completed'),
        value: '${stats.totalCompleted}',
      ),
      _StatCard(icon: Icons.percent_rounded, label: context.tr('win_rate'), value: '${(stats.winRate * 100).round()}%'),
      _StatCard(
        icon: Icons.emoji_events_rounded,
        label: context.tr('best_time'),
        value: formatOptionalDuration(stats.bestTimeSeconds),
      ),
      _StatCard(
        icon: Icons.timer_outlined,
        label: context.tr('average_time'),
        value: formatOptionalDuration(stats.averageTimeSeconds),
      ),
      _StatCard(
        icon: Icons.local_fire_department_rounded,
        label: context.tr('daily_streak'),
        value: '${provider.currentDailyStreak}',
        footnote: context.tr('best_streak', {'n': stats.bestDailyStreak}),
        color: scheme.error,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('statistics')),
        actions: [
          IconButton(
            tooltip: context.tr('leaderboard'),
            icon: const Icon(Icons.leaderboard_rounded),
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen())),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: MaxWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, c) {
                    final columns = c.maxWidth > 480 ? 3 : 2;
                    final w = (c.maxWidth - 12 * (columns - 1)) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (var i = 0; i < cards.length; i++)
                          SizedBox(
                            width: w,
                            child: FadeSlideIn(
                              delay: Duration(milliseconds: 50 * i),
                              child: cards[i],
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 28),
                Text(
                  context.tr('by_difficulty'),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                for (final d in Difficulty.values) ...[_DifficultyRow(difficulty: d), const SizedBox(height: 10)],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value, this.footnote, this.color});

  final IconData icon;
  final String label;
  final String value;
  final String? footnote;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = color ?? scheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: c),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (footnote != null)
              Text(
                footnote!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(color: c),
              ),
          ],
        ),
      ),
    );
  }
}

class _DifficultyRow extends StatelessWidget {
  const _DifficultyRow({required this.difficulty});

  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<StatsProvider>().stats.of(difficulty);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  context.tr(difficulty.labelKey),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  '${(s.winRate * 100).round()}%',
                  style: theme.textTheme.titleSmall?.copyWith(color: scheme.primary, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: s.winRate),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: v, minHeight: 8),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _mini(context, context.tr('played'), '${s.played}'),
                _mini(context, context.tr('won'), '${s.completed}'),
                _mini(context, context.tr('best'), formatOptionalDuration(s.bestTime)),
                _mini(context, context.tr('average'), formatOptionalDuration(s.averageTimeSeconds)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _mini(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(value, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}
