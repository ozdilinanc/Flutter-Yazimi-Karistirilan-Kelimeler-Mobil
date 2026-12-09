import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'palette.dart';
import 'type.dart';

class AppTheme {
  AppTheme._();

  static const double radius = 14;

  static ThemeData get lightTheme => _build(Palette.light, Brightness.light);
  static ThemeData get darkTheme => _build(Palette.dark, Brightness.dark);
  static ThemeData get sariTheme => _build(Palette.sari, Brightness.light);

  /// Border width for outlined surfaces: hairline normally, chunky in Sarı.
  static double stroke(Palette p) => p.bold ? 2 : 1;

  static ThemeData _build(Palette p, Brightness b) {
    final text = AppType.textTheme(p.ink, p.inkMuted);
    final isDark = b == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: p.paper,
      extensions: [p],
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      colorScheme: ColorScheme(
        brightness: b,
        primary: p.ink,
        onPrimary: p.onInk,
        secondary: p.red,
        onSecondary: Colors.white,
        error: p.red,
        onError: Colors.white,
        surface: p.surface,
        onSurface: p.ink,
        surfaceContainerHighest: p.sunken,
        outline: p.hairline,
        outlineVariant: p.hairline,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: p.ink,
        titleTextStyle: text.titleMedium,
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      dividerTheme: DividerThemeData(color: p.hairline, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.bold ? p.accent : p.ink,
          foregroundColor: p.bold ? p.ink : p.onInk,
          disabledBackgroundColor: p.sunken,
          disabledForegroundColor: p.inkFaint,
          minimumSize: const Size.fromHeight(54),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: p.bold ? BorderSide(color: p.ink, width: 2) : BorderSide.none,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          minimumSize: const Size.fromHeight(54),
          side: BorderSide(color: p.hairline, width: stroke(p)),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.ink,
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.sunken,
        hintStyle: text.bodyLarge!.copyWith(color: p.inkFaint),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: p.ink, width: 1.2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.paper,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.bold ? p.tint(3) : p.sunken,
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelSmall!.copyWith(
            letterSpacing: 0.2,
            fontSize: 12,
            color: s.contains(WidgetState.selected) ? p.ink : p.inkMuted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 22,
            color: s.contains(WidgetState.selected) ? p.ink : p.inkMuted,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: p.hairline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius + 4),
          side: p.bold ? BorderSide(color: p.ink, width: 2) : BorderSide.none,
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.ink,
        contentTextStyle: text.bodyMedium!.copyWith(color: p.onInk),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.paper,
        selectedColor: p.bold ? p.accent : p.ink,
        side: BorderSide(color: p.hairline, width: stroke(p)),
        labelStyle: text.bodySmall!.copyWith(color: p.ink),
        secondaryLabelStyle: text.bodySmall!.copyWith(color: p.bold ? p.ink : p.onInk),
        showCheckmark: false,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.ink,
        linearTrackColor: p.bold ? p.sunken : p.hairline,
        circularTrackColor: p.bold ? p.sunken : p.hairline,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.onInk : p.inkFaint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.ink : p.sunken,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }
}
