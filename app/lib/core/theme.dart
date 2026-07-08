import 'package:flutter/material.dart';

/// Brand palette + difficulty colors + the signature gradient.
class AppColors {
  static const primary = Color(0xFF6366F1); // indigo
  static const secondary = Color(0xFF8B5CF6); // violet
  static const pink = Color(0xFFEC4899);
  static const easy = Color(0xFF10B981);
  static const medium = Color(0xFFF59E0B);
  static const hard = Color(0xFFEF4444);

  /// Signature diagonal brand gradient used on hero + headers.
  static const brand = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6), Color(0xFFEC4899)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static Color difficulty(String d) => switch (d) {
        'EASY' => easy,
        'MEDIUM' => medium,
        'HARD' => hard,
        _ => primary,
      };

  static Color contestStatus(String s) => switch (s) {
        'LIVE' => easy,
        'SCHEDULED' => medium,
        'FINISHED' => const Color(0xFF94A3B8),
        _ => primary,
      };
}

class AppTheme {
  static ThemeData light() => _base(Brightness.light);
  static ThemeData dark() => _base(Brightness.dark);

  // On a VARIABLE font, fontWeight alone does not reliably select a weight —
  // the `wght` axis must be driven explicitly. This maps a FontWeight (100..900)
  // to the matching axis value so bundled Inter/Space Grotesk render exactly.
  static List<FontVariation> _wght(FontWeight w) =>
      [FontVariation('wght', w.value.toDouble())];

  // Reaffirm each slot's own fontWeight on the `wght` axis.
  static TextStyle? _axis(TextStyle? s) =>
      s?.copyWith(fontVariations: _wght(s.fontWeight ?? FontWeight.w400));

  static TextTheme _withWeightAxis(TextTheme t) => t.copyWith(
        displayLarge: _axis(t.displayLarge),
        displayMedium: _axis(t.displayMedium),
        displaySmall: _axis(t.displaySmall),
        headlineLarge: _axis(t.headlineLarge),
        headlineMedium: _axis(t.headlineMedium),
        headlineSmall: _axis(t.headlineSmall),
        titleLarge: _axis(t.titleLarge),
        titleMedium: _axis(t.titleMedium),
        titleSmall: _axis(t.titleSmall),
        bodyLarge: _axis(t.bodyLarge),
        bodyMedium: _axis(t.bodyMedium),
        bodySmall: _axis(t.bodySmall),
        labelLarge: _axis(t.labelLarge),
        labelMedium: _axis(t.labelMedium),
        labelSmall: _axis(t.labelSmall),
      );

  static ThemeData _base(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    );
    final baseText = brightness == Brightness.dark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;

    // Inter for body, Space Grotesk for headings — BUNDLED variable TTFs
    // (assets/fonts/, registered in pubspec). No runtime fetch (offline-safe),
    // and _withWeightAxis sets the `wght` axis per slot so weights are exact.
    const heading = TextStyle(fontFamily: 'SpaceGrotesk');
    final headingsApplied = baseText.apply(fontFamily: 'Inter').copyWith(
          displaySmall: heading.copyWith(fontWeight: FontWeight.w700),
          headlineMedium: heading.copyWith(fontWeight: FontWeight.w700),
          headlineSmall: heading.copyWith(fontWeight: FontWeight.w700),
          titleLarge: heading.copyWith(fontWeight: FontWeight.w600),
          titleMedium: heading.copyWith(fontWeight: FontWeight.w600),
        );
    final textTheme = _withWeightAxis(headingsApplied);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: 'SpaceGrotesk',
          fontSize: 22,
          fontWeight: FontWeight.w700,
          fontVariations: _wght(FontWeight.w700),
          color: scheme.onSurface,
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: BorderSide.none,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
            fontVariations: _wght(FontWeight.w600),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
            fontVariations: _wght(FontWeight.w600),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withOpacity(0.4),
        space: 1,
      ),
    );
  }
}
