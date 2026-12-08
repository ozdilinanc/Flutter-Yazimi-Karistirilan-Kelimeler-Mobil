import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography. Words being learned are always set in the serif (Literata),
/// everything else in Inter. Sizes follow a small, fixed scale.
class AppType {
  AppType._();

  /// Serif used for the words themselves and editorial headlines.
  static TextStyle serif({
    double size = 28,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double height = 1.2,
    TextDecoration? decoration,
    Color? decorationColor,
    FontStyle? style,
  }) =>
      GoogleFonts.literata(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: size >= 28 ? -0.4 : -0.1,
        decoration: decoration,
        decorationColor: decorationColor,
        decorationThickness: 2,
        fontStyle: style,
      );

  static TextTheme textTheme(Color ink, Color muted) {
    final base = GoogleFonts.interTextTheme();
    TextStyle s(TextStyle? t, double size, FontWeight w, Color c,
            {double height = 1.4, double spacing = 0}) =>
        t!.copyWith(
          fontSize: size,
          fontWeight: w,
          color: c,
          height: height,
          letterSpacing: spacing,
        );
    return base.copyWith(
      // Page titles ("Bugün", "Öğren")
      headlineMedium: s(base.headlineMedium, 28, FontWeight.w700, ink,
          height: 1.15, spacing: -0.6),
      // Section / card titles
      titleLarge: s(base.titleLarge, 20, FontWeight.w600, ink,
          height: 1.25, spacing: -0.3),
      titleMedium: s(base.titleMedium, 16, FontWeight.w600, ink,
          height: 1.3, spacing: -0.1),
      bodyLarge: s(base.bodyLarge, 16, FontWeight.w400, ink, height: 1.5),
      bodyMedium: s(base.bodyMedium, 14, FontWeight.w400, muted, height: 1.45),
      bodySmall: s(base.bodySmall, 13, FontWeight.w400, muted, height: 1.4),
      // Small caps-style eyebrow labels
      labelSmall: s(base.labelSmall, 11, FontWeight.w600, muted,
          height: 1.2, spacing: 1.1),
      labelLarge: s(base.labelLarge, 15, FontWeight.w600, ink,
          height: 1.2, spacing: 0),
    );
  }
}
