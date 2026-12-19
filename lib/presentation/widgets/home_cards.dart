import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../domain/entities/difficulty.dart';

/// Daily challenge card shown on the home screen.
class DailyChallengeCard extends StatelessWidget {
  const DailyChallengeCard({
    super.key,
    required this.date,
    required this.difficulty,
    required this.streak,
    required this.completed,
    required this.inProgress,
    required this.onPlay,
  });

  final DateTime date;
  final Difficulty difficulty;
  final int streak;
  final bool completed;
  final bool inProgress;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dateLabel = MaterialLocalizations.of(context).formatMediumDate(date);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.tertiaryContainer, scheme.primaryContainer],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: completed ? null : onPlay,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  if (constraints.maxWidth >= 300) ...[
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: scheme.surface.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${date.day}',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scheme.onPrimaryContainer,
                              height: 1,
                            ),
                          ),
                          Icon(Icons.calendar_today_rounded, size: 14, color: scheme.onPrimaryContainer),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('daily_challenge'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$dateLabel • ${context.tr(difficulty.labelKey)}',
                          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onPrimaryContainer),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.local_fire_department_rounded, size: 18, color: scheme.error),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                context.tr('streak_days', {'n': streak}),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (completed)
                    Chip(
                      avatar: Icon(Icons.check_circle_rounded, color: scheme.primary),
                      label: Text(context.tr('daily_completed')),
                    )
                  else
                    FilledButton(
                      onPressed: onPlay,
                      style: FilledButton.styleFrom(minimumSize: const Size(72, 44)),
                      child: Text(context.tr(inProgress ? 'continue_short' : 'play')),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Daily reward card; collapses once claimed.
class DailyRewardCard extends StatelessWidget {
  const DailyRewardCard({super.key, required this.day, required this.amount, required this.onClaim});

  final int day;
  final int amount;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: -0.08, end: 0.08),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeInOut,
              builder: (context, angle, child) => Transform.rotate(angle: angle, child: child),
              child: Icon(Icons.card_giftcard_rounded, size: 36, color: scheme.onSecondaryContainer),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('daily_reward_title'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                  Text(
                    context.tr('daily_reward_body', {'day': day, 'n': amount}),
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSecondaryContainer),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: onClaim,
              style: FilledButton.styleFrom(minimumSize: const Size(72, 40)),
              child: Text(context.tr('claim')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Square menu tile (Statistics, Achievements, ...).
class MenuTile extends StatelessWidget {
  const MenuTile({super.key, required this.icon, required this.label, required this.onTap, this.subtitle});

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: scheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
