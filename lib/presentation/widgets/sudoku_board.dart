import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/sudoku/sudoku_rules.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import 'sudoku_cell.dart';

/// Interactive 9×9 board. Reads state from [GameProvider].
class SudokuBoard extends StatefulWidget {
  const SudokuBoard({super.key});

  @override
  State<SudokuBoard> createState() => _SudokuBoardState();
}

class _SudokuBoardState extends State<SudokuBoard> with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(vsync: this, duration: const Duration(milliseconds: 750));
  int _seenFlashTick = 0;

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GameProvider>();
    final settings = context.watch<SettingsProvider>().settings;
    final colors = context.sudokuColors;
    final game = provider.game;
    if (game == null) return const SizedBox.shrink();

    if (provider.flashTick != _seenFlashTick) {
      _seenFlashTick = provider.flashTick;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _flash.forward(from: 0);
      });
    }

    final selected = provider.selectedIndex;
    final selectedValue = selected == null ? 0 : game.values[selected];
    final showErrors = settings.highlightMistakes;

    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cellSize = constraints.maxWidth / 9;
          return Container(
            decoration: BoxDecoration(
              color: colors.boardBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.thickLine, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  CustomPaint(
                    foregroundPainter: _GridPainter(thin: colors.thinLine, thick: colors.thickLine),
                    child: Column(
                      children: [
                        for (var r = 0; r < 9; r++)
                          Expanded(
                            child: Row(
                              children: [
                                for (var c = 0; c < 9; c++)
                                  Expanded(
                                    child: _buildCell(
                                      provider: provider,
                                      index: r * 9 + c,
                                      selected: selected,
                                      selectedValue: selectedValue,
                                      showErrors: showErrors,
                                      highlightSame: settings.highlightSameNumbers,
                                      cellSize: cellSize,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (provider.isPaused) Positioned.fill(child: _PausedCover(onResume: provider.resume)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCell({
    required GameProvider provider,
    required int index,
    required int? selected,
    required int selectedValue,
    required bool showErrors,
    required bool highlightSame,
    required double cellSize,
  }) {
    final game = provider.game!;
    final value = game.values[index];
    final inRegion =
        selected != null &&
        index != selected &&
        (SudokuRules.rowOf(index) == SudokuRules.rowOf(selected) ||
            SudokuRules.colOf(index) == SudokuRules.colOf(selected) ||
            SudokuRules.boxOf(index) == SudokuRules.boxOf(selected));
    return SudokuCell(
      row: SudokuRules.rowOf(index),
      col: SudokuRules.colOf(index),
      value: value,
      notes: game.notes[index],
      cellSize: cellSize,
      isGiven: game.isGiven(index),
      isHinted: game.hinted.contains(index),
      isSelected: index == selected,
      isInRegion: inRegion,
      isSameNumber: highlightSame && selectedValue != 0 && value == selectedValue && index != selected,
      isError: showErrors && game.isError(index),
      highlightDigit: highlightSame ? selectedValue : 0,
      flash: provider.flashCells.contains(index) ? _flash : null,
      onTap: () => provider.selectCell(index),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({required this.thin, required this.thick});

  final Color thin;
  final Color thick;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 9;
    final thinPaint = Paint()
      ..color = thin
      ..strokeWidth = 1;
    final thickPaint = Paint()
      ..color = thick
      ..strokeWidth = 2;
    for (var i = 1; i < 9; i++) {
      if (i % 3 == 0) continue;
      final p = cell * i;
      canvas.drawLine(Offset(p, 0), Offset(p, size.height), thinPaint);
      canvas.drawLine(Offset(0, p), Offset(size.width, p), thinPaint);
    }
    for (final i in const [3, 6]) {
      final p = cell * i;
      canvas.drawLine(Offset(p, 0), Offset(p, size.height), thickPaint);
      canvas.drawLine(Offset(0, p), Offset(size.width, p), thickPaint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.thin != thin || old.thick != thick;
}

class _PausedCover extends StatelessWidget {
  const _PausedCover({required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: context.sudokuColors.boardBackground,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.pause_circle_filled_rounded, size: 72, color: scheme.primary),
            const SizedBox(height: 12),
            Text(context.tr('paused'), style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onResume,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(context.tr('resume')),
            ),
          ],
        ),
      ),
    );
  }
}
