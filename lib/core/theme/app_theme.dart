import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Board-specific colors, derived from the Material 3 color scheme so they
/// adapt automatically to light and dark mode.
@immutable
class SudokuColors extends ThemeExtension<SudokuColors> {
  const SudokuColors({
    required this.boardBackground,
    required this.thinLine,
    required this.thickLine,
    required this.selectedCell,
    required this.regionHighlight,
    required this.sameNumber,
    required this.givenText,
    required this.userText,
    required this.hintText,
    required this.errorText,
    required this.errorBackground,
    required this.noteText,
    required this.completedFlash,
  });

  factory SudokuColors.fromScheme(ColorScheme s) {
    final dark = s.brightness == Brightness.dark;
    return SudokuColors(
      boardBackground: dark ? s.surfaceContainerHigh : s.surfaceContainerLowest,
      thinLine: s.outlineVariant.withValues(alpha: dark ? 0.6 : 0.9),
      thickLine: s.onSurface.withValues(alpha: dark ? 0.55 : 0.75),
      selectedCell: s.primary.withValues(alpha: dark ? 0.55 : 0.32),
      regionHighlight: s.primary.withValues(alpha: dark ? 0.12 : 0.07),
      sameNumber: s.primary.withValues(alpha: dark ? 0.30 : 0.18),
      givenText: s.onSurface,
      userText: s.primary,
      hintText: s.tertiary,
      errorText: s.error,
      errorBackground: s.error.withValues(alpha: dark ? 0.22 : 0.12),
      noteText: s.onSurfaceVariant,
      completedFlash: s.tertiary.withValues(alpha: dark ? 0.45 : 0.30),
    );
  }

  final Color boardBackground;
  final Color thinLine;
  final Color thickLine;
  final Color selectedCell;
  final Color regionHighlight;
  final Color sameNumber;
  final Color givenText;
  final Color userText;
  final Color hintText;
  final Color errorText;
  final Color errorBackground;
  final Color noteText;
  final Color completedFlash;

  @override
  SudokuColors copyWith({Color? boardBackground}) => SudokuColors(
    boardBackground: boardBackground ?? this.boardBackground,
    thinLine: thinLine,
    thickLine: thickLine,
    selectedCell: selectedCell,
    regionHighlight: regionHighlight,
    sameNumber: sameNumber,
    givenText: givenText,
    userText: userText,
    hintText: hintText,
    errorText: errorText,
    errorBackground: errorBackground,
    noteText: noteText,
    completedFlash: completedFlash,
  );

  @override
  SudokuColors lerp(ThemeExtension<SudokuColors>? other, double t) {
    if (other is! SudokuColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return SudokuColors(
      boardBackground: l(boardBackground, other.boardBackground),
      thinLine: l(thinLine, other.thinLine),
      thickLine: l(thickLine, other.thickLine),
      selectedCell: l(selectedCell, other.selectedCell),
      regionHighlight: l(regionHighlight, other.regionHighlight),
      sameNumber: l(sameNumber, other.sameNumber),
      givenText: l(givenText, other.givenText),
      userText: l(userText, other.userText),
      hintText: l(hintText, other.hintText),
      errorText: l(errorText, other.errorText),
      errorBackground: l(errorBackground, other.errorBackground),
      noteText: l(noteText, other.noteText),
      completedFlash: l(completedFlash, other.completedFlash),
    );
  }
}

class AppTheme {
  AppTheme._();

  static const Color seed = Color(0xFF5B5BD6);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      extensions: [SudokuColors.fromScheme(scheme)],
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: base.textTheme.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: base.textTheme.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

extension SudokuThemeX on BuildContext {
  SudokuColors get sudokuColors => Theme.of(this).extension<SudokuColors>()!;
}
