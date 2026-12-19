import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/game_state.dart';

/// A single board cell. Purely presentational.
class SudokuCell extends StatelessWidget {
  const SudokuCell({
    super.key,
    required this.row,
    required this.col,
    required this.value,
    required this.notes,
    required this.cellSize,
    required this.isGiven,
    required this.isHinted,
    required this.isSelected,
    required this.isInRegion,
    required this.isSameNumber,
    required this.isError,
    required this.highlightDigit,
    required this.onTap,
    this.flash,
  });

  final int row;
  final int col;
  final int value;
  final int notes;
  final double cellSize;
  final bool isGiven;
  final bool isHinted;
  final bool isSelected;
  final bool isInRegion;
  final bool isSameNumber;
  final bool isError;
  final int highlightDigit;
  final VoidCallback onTap;
  final Animation<double>? flash;

  @override
  Widget build(BuildContext context) {
    final colors = context.sudokuColors;

    final Color background;
    if (isSelected) {
      background = colors.selectedCell;
    } else if (isError) {
      background = colors.errorBackground;
    } else if (isSameNumber) {
      background = colors.sameNumber;
    } else if (isInRegion) {
      background = colors.regionHighlight;
    } else {
      background = Colors.transparent;
    }

    final label = 'Row ${row + 1}, column ${col + 1}${value == 0 ? ', empty' : ', $value'}';

    return Semantics(
      label: label,
      selected: isSelected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          color: background,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (flash != null)
                AnimatedBuilder(
                  animation: flash!,
                  builder: (context, _) {
                    final t = math.sin(math.pi * flash!.value);
                    return ColoredBox(color: colors.completedFlash.withValues(alpha: colors.completedFlash.a * t));
                  },
                ),
              Center(child: value != 0 ? _buildValue(colors) : _buildNotes(colors)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildValue(SudokuColors colors) {
    final Color color;
    if (isError) {
      color = colors.errorText;
    } else if (isGiven) {
      color = colors.givenText;
    } else if (isHinted) {
      color = colors.hintText;
    } else {
      color = colors.userText;
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: child,
      ),
      child: Text(
        '$value',
        key: ValueKey(value),
        style: TextStyle(
          fontSize: cellSize * 0.56,
          height: 1,
          color: color,
          fontWeight: isGiven ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildNotes(SudokuColors colors) {
    if (notes == 0) return const SizedBox.shrink();
    final fontSize = cellSize * 0.24;
    return Padding(
      padding: EdgeInsets.all(cellSize * 0.04),
      child: Column(
        children: [
          for (var r = 0; r < 3; r++)
            Expanded(
              child: Row(
                children: [for (var c = 0; c < 3; c++) Expanded(child: _note(r * 3 + c + 1, fontSize, colors))],
              ),
            ),
        ],
      ),
    );
  }

  Widget _note(int digit, double fontSize, SudokuColors colors) {
    if (!GameState.hasNote(notes, digit)) return const SizedBox.shrink();
    final highlighted = digit == highlightDigit;
    return Center(
      child: Container(
        decoration: highlighted
            ? BoxDecoration(color: colors.sameNumber, borderRadius: BorderRadius.circular(4))
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Text(
          '$digit',
          style: TextStyle(
            fontSize: fontSize,
            height: 1.1,
            fontWeight: highlighted ? FontWeight.w800 : FontWeight.w500,
            color: highlighted ? colors.userText : colors.noteText,
          ),
        ),
      ),
    );
  }
}
