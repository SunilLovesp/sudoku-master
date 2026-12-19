import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/time_format.dart';
import '../providers/game_provider.dart';
import 'achievement_visuals.dart';
import 'confetti_overlay.dart';

/// Scrim + animated card used by the victory and game over screens.
class _OverlayShell extends StatelessWidget {
  const _OverlayShell({required this.child, this.celebrate = false});

  final Widget child;
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 300),
            builder: (context, t, _) => ColoredBox(color: Colors.black.withValues(alpha: 0.5 * t)),
          ),
        ),
        if (celebrate) const Positioned.fill(child: ConfettiOverlay()),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 550),
              curve: Curves.easeOutBack,
              builder: (context, t, child) => Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.scale(scale: 0.75 + 0.25 * t, child: child),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Card(
                  elevation: 8,
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  child: Padding(padding: const EdgeInsets.fromLTRB(24, 28, 24, 20), child: child),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class VictoryOverlay extends StatelessWidget {
  const VictoryOverlay({super.key, required this.summary, required this.onNewGame, required this.onHome});

  final WinSummary summary;
  final VoidCallback onNewGame;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _OverlayShell(
      celebrate: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [scheme.primary, scheme.tertiary]),
              boxShadow: [BoxShadow(color: scheme.primary.withValues(alpha: 0.4), blurRadius: 20)],
            ),
            child: Icon(Icons.emoji_events_rounded, size: 46, color: scheme.onPrimary),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr(summary.isDaily ? 'victory_daily_title' : 'victory_title'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(summary.difficulty.labelKey),
            style: theme.textTheme.titleSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (summary.isNewBest) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF5A623).withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded, color: Color(0xFFF5A623), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    context.tr('new_best'),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFB7791F),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              _ResultStat(
                icon: Icons.timer_outlined,
                label: context.tr('time'),
                value: formatDuration(summary.timeSeconds),
              ),
              _ResultStat(icon: Icons.close_rounded, label: context.tr('mistakes'), value: '${summary.mistakes}'),
              _ResultStat(icon: Icons.lightbulb_outline, label: context.tr('hints'), value: '${summary.hintsUsed}'),
            ],
          ),
          if (summary.newAchievements.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(context.tr('achievements_unlocked'), style: theme.textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final a in summary.newAchievements)
                  Chip(
                    avatar: AchievementBadge(id: a, size: 24),
                    label: Text(context.tr(a.titleKey)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onNewGame,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(context.tr('new_game')),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onHome,
              icon: const Icon(Icons.home_rounded),
              label: Text(context.tr('home')),
            ),
          ),
        ],
      ),
    );
  }
}

class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({
    super.key,
    required this.mistakes,
    required this.onRestart,
    required this.onNewGame,
    required this.onHome,
  });

  final int mistakes;
  final VoidCallback onRestart;
  final VoidCallback onNewGame;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _OverlayShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.errorContainer),
            child: Icon(Icons.sentiment_dissatisfied_rounded, size: 44, color: scheme.onErrorContainer),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('game_over_title'),
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('game_over_message', {'n': mistakes}),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onRestart,
              icon: const Icon(Icons.replay_rounded),
              label: Text(context.tr('try_again')),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onNewGame,
              icon: const Icon(Icons.add_rounded),
              label: Text(context.tr('new_game')),
            ),
          ),
          TextButton(onPressed: onHome, child: Text(context.tr('home'))),
        ],
      ),
    );
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(height: 4),
          Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}
