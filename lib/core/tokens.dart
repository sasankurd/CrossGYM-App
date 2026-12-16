import 'dart:ui' show ColorSpace;

import 'package:flutter/material.dart' hide Text;

/// Fixed colors of the "CrossGym OS" look: a near-black void, flat dark
/// cards with a faint white edge, and four signal colors. The accent pair
/// (primary and secondary) comes from the selected [AnimeTheme]; by default
/// primary is volt (lime) and secondary is cyan.
/// Whether the light palette is active. Set once before the app builds and
/// again when the person changes the appearance.
class AppPalette {
  AppPalette._();
  static bool light = false;
}

/// How the app picks its look: always dark, always light, or the phone's.
enum AppearanceMode {
  dark,
  light,
  system;

  static AppearanceMode fromName(String? n) => AppearanceMode.values
      .firstWhere((m) => m.name == n, orElse: () => AppearanceMode.dark);
}

/// A color that has a dark and a light version and picks one when it is read,
/// so the same `AppColors.card` works in both themes (even inside `const`).
class ThemedColor extends Color {
  const ThemedColor(this.dark, this.light) : super(0);

  final Color dark;
  final Color light;

  Color get _now => AppPalette.light ? light : dark;

  @override
  double get a => _now.a;
  @override
  double get r => _now.r;
  @override
  double get g => _now.g;
  @override
  double get b => _now.b;
  @override
  ColorSpace get colorSpace => _now.colorSpace;
}

/// Fixed colors of the "CrossGym OS" look. Dark: a near-black void, flat
/// cards with a faint white edge and four signal colors. Light: a soft grey
/// canvas with white cards and deeper signal colors that stay readable.
/// The accent pair (primary and secondary) comes from the selected
/// [AnimeTheme].
class AppColors {
  AppColors._();

  static const Color canvas = ThemedColor(Color(0xFF06080D), Color(0xFFF4F6FA));
  static const Color header = ThemedColor(Color(0xF006080D), Color(0xF0F4F6FA));
  static const Color card = ThemedColor(Color(0xFF0E131D), Color(0xFFFFFFFF));
  static const Color container =
      ThemedColor(Color(0xFF151C2B), Color(0xFFEBEFF5));
  static const Color input = ThemedColor(Color(0xFF151C2B), Color(0xFFEBEFF5));
  static const Color inputRaised =
      ThemedColor(Color(0xFF151C2B), Color(0xFFE4E9F1));

  static const Color glassFill =
      ThemedColor(Color(0xFF151C2B), Color(0xFFEBEFF5)); // nested tiles
  static const Color sheet =
      ThemedColor(Color(0xFF0E131D), Color(0xFFFFFFFF)); // bottom sheets

  static const Color volt =
      ThemedColor(Color(0xFFC8FF00), Color(0xFF4F7A00)); // primary action, gym
  static const Color cyan =
      ThemedColor(Color(0xFF00F0FF), Color(0xFF007C95)); // telemetry, running
  static const Color coral =
      ThemedColor(Color(0xFFFF3366), Color(0xFFD91E4A)); // heart rate
  static const Color violet =
      ThemedColor(Color(0xFF8B5CF6), Color(0xFF6D3FD8)); // marketplace

  static const Color emerald = volt; // readiness, completion
  static const Color amber =
      ThemedColor(Color(0xFFFFB020), Color(0xFFB36B00)); // CrossFit, PRs
  static const Color orange =
      ThemedColor(Color(0xFFFF7A1A), Color(0xFFC2410C)); // streaks
  static const Color rose = coral; // likes, delete, errors

  static const Color text = ThemedColor(Color(0xFFF4F7FB), Color(0xFF0F1722));
  static const Color gray300 =
      ThemedColor(Color(0xFF8A95A5), Color(0xFF556070)); // secondary text
  static const Color gray400 =
      ThemedColor(Color(0xFF6F7B8C), Color(0xFF6B7686)); // muted text

  static const Color hairline =
      ThemedColor(Color(0x14FFFFFF), Color(0x1A0F1722)); // 8% / 10%
  static const Color hairlineStrong =
      ThemedColor(Color(0x29FFFFFF), Color(0x330F1722)); // 16% / 20%
}

/// A swappable primary and secondary accent pair.
class AnimeTheme {
  const AnimeTheme(this.name, this.primary, this.secondary);

  final String name;
  final Color primary;
  final Color secondary;

  /// Soft outer glow used behind selected items and the brand mark.
  Color get glow => primary.withValues(alpha: 0.35);
}

const List<AnimeTheme> kAnimeThemes = [
  AnimeTheme('Volt Cyan', AppColors.volt, AppColors.cyan),
  AnimeTheme('Sakura Voltage', Color(0xFFF04FAD), Color(0xFF00F0FF)),
  AnimeTheme('Naruto', Color(0xFFFF7A1A), Color(0xFF2F6BFF)),
  AnimeTheme('One Piece', Color(0xFFE63946), Color(0xFFFFC53D)),
  AnimeTheme('Dragon Ball', Color(0xFFFF9F1C), Color(0xFF3BA7FF)),
  AnimeTheme('Demon Slayer', Color(0xFF22C55E), Color(0xFF14B8A6)),
  AnimeTheme('Jujutsu Kaisen', Color(0xFF7C5CFF), Color(0xFF38BDF8)),
];
