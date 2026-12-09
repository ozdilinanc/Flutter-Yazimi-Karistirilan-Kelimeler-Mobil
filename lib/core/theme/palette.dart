import 'package:flutter/material.dart';

/// The app's colour system.
///
/// Editorial "proofreader" identity: warm paper, ink text, and a single
/// correction red. Green is reserved for "correct" feedback only.
@immutable
class Palette extends ThemeExtension<Palette> {
  final Color paper; // page background
  final Color surface; // cards, sheets
  final Color sunken; // inputs, quiet fills
  final Color ink; // primary text, primary buttons
  final Color inkMuted; // secondary text
  final Color inkFaint; // tertiary text, disabled
  final Color hairline; // 1px borders and dividers
  final Color onInk; // text on ink-filled surfaces
  final Color red; // brand accent + "wrong"
  final Color redSoft; // tinted background for wrong
  final Color green; // "correct"
  final Color greenSoft; // tinted background for correct
  final Color accent; // fill for primary actions in the bold theme
  final bool bold; // thick outlines and hard shadows (Sarı theme)
  final List<Color> tints; // flat pastel fills, used by index in the bold theme

  const Palette({
    required this.paper,
    required this.surface,
    required this.sunken,
    required this.ink,
    required this.inkMuted,
    required this.inkFaint,
    required this.hairline,
    required this.onInk,
    required this.red,
    required this.redSoft,
    required this.green,
    required this.greenSoft,
    this.accent = const Color(0xFF000000),
    this.bold = false,
    this.tints = const [],
  });

  static const light = Palette(
    paper: Color(0xFFFAF8F3),
    surface: Color(0xFFFFFFFF),
    sunken: Color(0xFFF2EFE8),
    ink: Color(0xFF1C1B19),
    inkMuted: Color(0xFF67635C),
    inkFaint: Color(0xFFA19C93),
    hairline: Color(0xFFE6E1D7),
    onInk: Color(0xFFFAF8F3),
    red: Color(0xFFC8402A),
    redSoft: Color(0xFFFBEDE9),
    green: Color(0xFF2D7A4C),
    greenSoft: Color(0xFFEAF4EE),
  );

  static const dark = Palette(
    paper: Color(0xFF151513),
    surface: Color(0xFF1E1E1B),
    sunken: Color(0xFF262623),
    ink: Color(0xFFEDEAE3),
    inkMuted: Color(0xFFA8A398),
    inkFaint: Color(0xFF6E6A62),
    hairline: Color(0xFF2F2E2A),
    onInk: Color(0xFF151513),
    red: Color(0xFFE8664F),
    redSoft: Color(0xFF3A221D),
    green: Color(0xFF6CC08C),
    greenSoft: Color(0xFF1D3326),
  );

  /// Neo-brutalist yellow: cream paper, black outlines, flat saturated fills.
  static const sari = Palette(
    paper: Color(0xFFF2EDE3),
    surface: Color(0xFFFFFFFF),
    sunken: Color(0xFFFCEFB8),
    ink: Color(0xFF151515),
    inkMuted: Color(0xFF4B4A45),
    inkFaint: Color(0xFF8C887D),
    hairline: Color(0xFF151515),
    onInk: Color(0xFFFFFFFF),
    red: Color(0xFFE23D28),
    redSoft: Color(0xFFFFD6CC),
    green: Color(0xFF14935A),
    greenSoft: Color(0xFFC9EFD7),
    accent: Color(0xFFFBDD7A),
    bold: true,
    tints: [
      Color(0xFFFBDD7A), // yellow
      Color(0xFF9ED8E8), // sky
      Color(0xFFA9E3B8), // mint
      Color(0xFFF7B6CD), // pink
      Color(0xFFCDBBF2), // lilac
    ],
  );

  /// A pastel fill for decoration; quiet [sunken] outside the bold theme.
  Color tint(int i) => bold && tints.isNotEmpty ? tints[i % tints.length] : sunken;

  static Palette of(BuildContext context) =>
      Theme.of(context).extension<Palette>()!;

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) {
    if (other is! Palette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      paper: l(paper, other.paper),
      surface: l(surface, other.surface),
      sunken: l(sunken, other.sunken),
      ink: l(ink, other.ink),
      inkMuted: l(inkMuted, other.inkMuted),
      inkFaint: l(inkFaint, other.inkFaint),
      hairline: l(hairline, other.hairline),
      onInk: l(onInk, other.onInk),
      red: l(red, other.red),
      redSoft: l(redSoft, other.redSoft),
      green: l(green, other.green),
      greenSoft: l(greenSoft, other.greenSoft),
      accent: l(accent, other.accent),
      bold: t < 0.5 ? bold : other.bold,
      tints: t < 0.5 ? tints : other.tints,
    );
  }
}
