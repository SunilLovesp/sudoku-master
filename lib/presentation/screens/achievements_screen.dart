import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/date_key.dart';
import '../../domain/entities/achievement.dart';
import '../providers/stats_provider.dart';
import '../widgets/achievement_visuals.dart';
import '../widgets/common.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<StatsProvider>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = AchievementId.values.length;
    final unlocked = stats.unlockedCount;
    final localizations = MaterialLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('achievements'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            MaxWidth(
              child: Card(
                color: scheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.emoji_events_rounded, color: scheme.onPrimaryContainer, size: 32),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              context.tr('achievements_progress', {'n': unlocked, 'total': total}),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: unlocked / total),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: v,
                            minHeight: 10,
                            backgroundColor: scheme.surface.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.card_giftcard_rounded, size: 18, color: scheme.onPrimaryContainer),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              context.tr('login_streak', {'n': stats.loginStreak}),
                              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onPrimaryContainer),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < AchievementId.values.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MaxWidth(
                  child: FadeSlideIn(
                    delay: Duration(milliseconds: 30 * i),
                    child: _AchievementTile(
                      id: AchievementId.values[i],
                      unlockedOn: stats.unlockedOn(AchievementId.values[i]),
                      localizations: localizations,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.id, required this.unlockedOn, required this.localizations});

  final AchievementId id;
  final String? unlockedOn;
  final MaterialLocalizations localizations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final unlocked = unlockedOn != null;
    String? dateLabel;
    if (unlockedOn != null) {
      try {
        dateLabel = localizations.formatMediumDate(DateKey.parse(unlockedOn!));
      } on FormatException {
        dateLabel = unlockedOn;
      }
    }
    return Opacity(
      opacity: unlocked ? 1 : 0.7,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              AchievementBadge(id: id, unlocked: unlocked),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(id.titleKey),
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(id.descriptionKey),
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    if (dateLabel != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        context.tr('unlocked_on', {'date': dateLabel}),
                        style: theme.textTheme.labelSmall?.copyWith(color: scheme.primary, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ],
                ),
              ),
              if (unlocked) Icon(Icons.check_circle_rounded, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
