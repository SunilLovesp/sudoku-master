import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/time_format.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';

/// Mistakes, difficulty and timer with pause/resume.
class GameInfoBar extends StatelessWidget {
  const GameInfoBar({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final settings = context.watch<SettingsProvider>().settings;
    final state = game.game;
    if (state == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final labelStyle = theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant);
    final valueStyle = theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: game.mistakeLimitEnabled
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('mistakes'), style: labelStyle),
                      TweenAnimationBuilder<double>(
                        key: ValueKey(state.mistakes),
                        tween: Tween(begin: 1.4, end: 1),
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutBack,
                        builder: (context, scale, child) =>
                            Transform.scale(scale: scale, alignment: Alignment.centerLeft, child: child),
                        child: Text(
                          '${state.mistakes}/${GameProvider.maxMistakes}',
                          style: valueStyle?.copyWith(color: state.mistakes > 0 ? scheme.error : null),
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: Column(
              children: [
                Text(context.tr(state.isDaily ? 'daily' : 'difficulty'), style: labelStyle),
                Text(context.tr(state.difficulty.labelKey), style: valueStyle),
              ],
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (settings.showTimer)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ValueListenableBuilder<int>(
                        valueListenable: game.elapsed,
                        builder: (context, seconds, _) => Text(
                          formatDuration(seconds),
                          style: valueStyle?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  visualDensity: VisualDensity.compact,
                  tooltip: context.tr(game.isPaused ? 'resume' : 'pause'),
                  onPressed: state.isPlaying ? (game.isPaused ? game.resume : game.pause) : null,
                  icon: Icon(game.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
