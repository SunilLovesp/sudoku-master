import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/game_provider.dart';

/// Number keypad (1–9). Shows remaining count under each digit and switches
/// style when notes mode is active.
class NumberPad extends StatelessWidget {
  const NumberPad({super.key, this.asGrid = false});

  /// Lay out keys in a 3×3 grid (used in landscape) instead of a single row.
  final bool asGrid;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    Widget key(int d) {
      final remaining = game.remainingCount(d);
      final enabled = game.notesMode || remaining > 0;
      return _NumberKey(
        key: ValueKey('numpad_$d'),
        digit: d,
        remaining: remaining,
        notesMode: game.notesMode,
        onTap: enabled ? () => game.inputNumber(d) : null,
      );
    }

    if (asGrid) {
      return Column(
        children: [
          for (var r = 0; r < 3; r++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    for (var c = 0; c < 3; c++)
                      Expanded(
                        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: key(r * 3 + c + 1)),
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    return SizedBox(
      height: 68,
      child: Row(
        children: [
          for (var d = 1; d <= 9; d++)
            Expanded(
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2.5), child: key(d)),
            ),
        ],
      ),
    );
  }
}

class _NumberKey extends StatefulWidget {
  const _NumberKey({
    super.key,
    required this.digit,
    required this.remaining,
    required this.notesMode,
    required this.onTap,
  });

  final int digit;
  final int remaining;
  final bool notesMode;
  final VoidCallback? onTap;

  @override
  State<_NumberKey> createState() => _NumberKeyState();
}

class _NumberKeyState extends State<_NumberKey> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onTap != null;
    final bg = widget.notesMode ? scheme.tertiaryContainer : scheme.surfaceContainerHigh;
    final fg = widget.notesMode ? scheme.onTertiaryContainer : scheme.primary;

    return Semantics(
      button: true,
      enabled: enabled,
      label: '${widget.digit}',
      child: GestureDetector(
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.9 : 1,
          duration: const Duration(milliseconds: 90),
          child: AnimatedOpacity(
            opacity: enabled ? 1 : 0.3,
            duration: const Duration(milliseconds: 200),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: _pressed ? Color.alphaBlend(fg.withValues(alpha: 0.12), bg) : bg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  final size = c.maxHeight.clamp(24.0, 72.0);
                  final showFooter = c.maxHeight >= 44;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${widget.digit}',
                          style: TextStyle(
                            fontSize: size * (widget.notesMode ? 0.38 : 0.44),
                            fontWeight: FontWeight.w600,
                            color: fg,
                            height: 1.1,
                          ),
                        ),
                      ),
                      if (!showFooter)
                        const SizedBox.shrink()
                      else if (widget.notesMode)
                        Icon(Icons.edit_rounded, size: size * 0.18, color: fg.withValues(alpha: 0.7))
                      else if (widget.remaining > 0)
                        Text(
                          '${widget.remaining}',
                          style: TextStyle(fontSize: size * 0.17, color: scheme.onSurfaceVariant, height: 1.2),
                        )
                      else
                        Icon(Icons.check_rounded, size: size * 0.2, color: scheme.onSurfaceVariant),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
