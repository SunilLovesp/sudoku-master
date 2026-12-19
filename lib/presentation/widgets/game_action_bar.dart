import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../providers/game_provider.dart';
import 'common.dart';

/// Undo / Redo / Erase / Notes / Hint controls.
class GameActionBar extends StatelessWidget {
  const GameActionBar({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    return Row(
      children: [
        for (final button in [
          _ActionButton(icon: Icons.undo_rounded, label: context.tr('undo'), onTap: game.canUndo ? game.undo : null),
          _ActionButton(icon: Icons.redo_rounded, label: context.tr('redo'), onTap: game.canRedo ? game.redo : null),
          _ActionButton(icon: Icons.backspace_outlined, label: context.tr('erase'), onTap: game.erase),
          _ActionButton(
            icon: Icons.edit_note_rounded,
            label: context.tr('notes'),
            active: game.notesMode,
            isToggle: true,
            badge: context.tr(game.notesMode ? 'on' : 'off'),
            onTap: game.toggleNotesMode,
          ),
          _ActionButton(
            icon: Icons.lightbulb_outline_rounded,
            label: context.tr('hint'),
            badge: '${game.hintsAvailable}',
            onTap: () => _onHint(context, game),
          ),
        ])
          Expanded(child: button),
      ],
    );
  }

  void _onHint(BuildContext context, GameProvider game) {
    switch (game.useHint()) {
      case HintOutcome.revealed:
        break;
      case HintOutcome.noHintsLeft:
        showAppSnackBar(context, context.tr('no_hints_left'), icon: Icons.lightbulb_outline);
      case HintOutcome.nothingToReveal:
        showAppSnackBar(context, context.tr('nothing_to_hint'), icon: Icons.info_outline);
    }
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.isToggle = false,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;
  final bool isToggle;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    final fg = active ? scheme.onPrimary : (enabled ? scheme.onSurface : scheme.onSurface.withValues(alpha: 0.35));
    return Semantics(
      button: true,
      enabled: enabled,
      toggled: isToggle ? active : null,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: double.infinity,
                    height: 44,
                    constraints: const BoxConstraints(maxWidth: 52),
                    decoration: BoxDecoration(
                      color: active ? scheme.primary : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: fg, size: 24),
                  ),
                  if (badge != null)
                    Positioned(
                      right: -6,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: active ? scheme.tertiary : scheme.secondary,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: scheme.surface, width: 1.5),
                        ),
                        child: Text(
                          badge!,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: active ? scheme.onTertiary : scheme.onSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: enabled ? scheme.onSurfaceVariant : scheme.onSurfaceVariant.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
