import 'package:flutter/material.dart';

/// Gradient tile with a stylized mini Sudoku grid.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  final double size;

  static const _digits = [5, 0, 3, 0, 7, 0, 9, 0, 1];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.tertiary],
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.35),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: size * 0.04,
        crossAxisSpacing: size * 0.04,
        padding: EdgeInsets.zero,
        children: [
          for (final d in _digits)
            Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.onPrimary.withValues(alpha: d == 0 ? 0.18 : 0.92),
                borderRadius: BorderRadius.circular(size * 0.06),
              ),
              child: d == 0
                  ? null
                  : Text(
                      '$d',
                      style: TextStyle(
                        fontSize: size * 0.15,
                        fontWeight: FontWeight.w800,
                        color: scheme.primary,
                        height: 1,
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
