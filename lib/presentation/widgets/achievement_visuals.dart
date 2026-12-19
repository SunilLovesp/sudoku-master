import 'package:flutter/material.dart';

import '../../domain/entities/achievement.dart';

extension AchievementVisuals on AchievementId {
  IconData get icon => switch (this) {
    AchievementId.firstWin => Icons.emoji_events_rounded,
    AchievementId.tenWins => Icons.military_tech_rounded,
    AchievementId.fiftyWins => Icons.workspace_premium_rounded,
    AchievementId.flawless => Icons.verified_rounded,
    AchievementId.noHints => Icons.psychology_rounded,
    AchievementId.speedEasy => Icons.bolt_rounded,
    AchievementId.speedMedium => Icons.speed_rounded,
    AchievementId.hardWin => Icons.local_fire_department_rounded,
    AchievementId.expertWin => Icons.diamond_rounded,
    AchievementId.allDifficulties => Icons.stars_rounded,
    AchievementId.dailyFirst => Icons.today_rounded,
    AchievementId.streak3 => Icons.whatshot_rounded,
    AchievementId.streak7 => Icons.calendar_month_rounded,
  };

  Color color(ColorScheme scheme) => switch (this) {
    AchievementId.firstWin || AchievementId.tenWins || AchievementId.fiftyWins => const Color(0xFFF5A623),
    AchievementId.flawless || AchievementId.noHints => const Color(0xFF2EB67D),
    AchievementId.speedEasy || AchievementId.speedMedium => const Color(0xFF3D8BFD),
    AchievementId.hardWin || AchievementId.expertWin || AchievementId.allDifficulties => const Color(0xFFE5484D),
    AchievementId.dailyFirst || AchievementId.streak3 || AchievementId.streak7 => scheme.tertiary,
  };
}

/// Round badge used in lists and the victory screen.
class AchievementBadge extends StatelessWidget {
  const AchievementBadge({super.key, required this.id, this.unlocked = true, this.size = 48});

  final AchievementId id;
  final bool unlocked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = unlocked ? id.color(scheme) : scheme.outline;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: unlocked
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.withValues(alpha: 0.95), c.withValues(alpha: 0.65)],
              )
            : null,
        color: unlocked ? null : scheme.surfaceContainerHighest,
      ),
      child: Icon(unlocked ? id.icon : Icons.lock_rounded, color: unlocked ? Colors.white : c, size: size * 0.52),
    );
  }
}
