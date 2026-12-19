import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/time_format.dart';
import '../../domain/entities/difficulty.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../../domain/repositories/leaderboard_repository.dart';
import '../widgets/common.dart';

/// Shows the best times per difficulty from the configured
/// [LeaderboardRepository] (local for now; online-ready).
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.read<LeaderboardRepository>();
    return DefaultTabController(
      length: Difficulty.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('leaderboard')),
          bottom: TabBar(tabs: [for (final d in Difficulty.values) Tab(text: context.tr(d.labelKey))]),
        ),
        body: Column(
          children: [
            if (!repo.isRemote)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: MaxWidth(
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.cloud_off_rounded),
                      title: Text(context.tr('leaderboard_local_title')),
                      subtitle: Text(context.tr('leaderboard_local_note')),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: TabBarView(
                children: [for (final d in Difficulty.values) _ScoresList(repo: repo, difficulty: d)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoresList extends StatefulWidget {
  const _ScoresList({required this.repo, required this.difficulty});

  final LeaderboardRepository repo;
  final Difficulty difficulty;

  @override
  State<_ScoresList> createState() => _ScoresListState();
}

class _ScoresListState extends State<_ScoresList> {
  late final Future<List<LeaderboardEntry>> _future = widget.repo.topScores(widget.difficulty);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return FutureBuilder<List<LeaderboardEntry>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text(context.tr('leaderboard_error')));
        }
        final entries = snap.data ?? const [];
        if (entries.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.hourglass_empty_rounded, size: 48, color: scheme.outline),
                  const SizedBox(height: 12),
                  Text(context.tr('leaderboard_empty'), textAlign: TextAlign.center),
                ],
              ),
            ),
          );
        }
        final localizations = MaterialLocalizations.of(context);
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final e = entries[i];
            final medal = switch (i) {
              0 => const Color(0xFFF5A623),
              1 => const Color(0xFFA0AEC0),
              2 => const Color(0xFFCD7F32),
              _ => scheme.surfaceContainerHighest,
            };
            return MaxWidth(
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: medal,
                    foregroundColor: i < 3 ? Colors.white : scheme.onSurface,
                    child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  title: Text(
                    formatDuration(e.timeSeconds),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${localizations.formatMediumDate(e.date)} • '
                    '${context.tr('mistakes')}: ${e.mistakes} • ${context.tr('hints')}: ${e.hintsUsed}',
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
