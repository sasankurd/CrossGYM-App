import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:crossgym/core/theme.dart';
import 'package:crossgym/core/tokens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppPalette.light = false);

  test('colors follow the palette when read', () {
    AppPalette.light = false;
    expect(AppColors.card.toARGB32(), 0xFF0E131D);
    AppPalette.light = true;
    expect(AppColors.card.toARGB32(), 0xFFFFFFFF);
    expect(AppColors.text.toARGB32(), 0xFF0F1722);
    expect(AppColors.volt.toARGB32(), 0xFF4F7A00);
  });

  test('light text is readable on the light card', () {
    AppPalette.light = true;
    double lum(int c) {
      double ch(int v) {
        final x = v / 255;
        return x <= 0.03928 ? x / 12.92 : math.pow((x + 0.055) / 1.055, 2.4).toDouble();
      }

      return 0.2126 * ch((c >> 16) & 255) +
          0.7152 * ch((c >> 8) & 255) +
          0.0722 * ch(c & 255);
    }

    double ratio(Color a, Color b) {
      final l1 = lum(a.toARGB32()), l2 = lum(b.toARGB32());
      final hi = l1 > l2 ? l1 : l2, lo = l1 > l2 ? l2 : l1;
      return (hi + 0.05) / (lo + 0.05);
    }

    expect(ratio(AppColors.text, AppColors.card), greaterThan(7));
    expect(ratio(AppColors.gray300, AppColors.card), greaterThan(4.5));
    expect(ratio(AppColors.canvas, AppColors.volt), greaterThan(4.5));
  });

  test('themes build in both modes', () {
    expect(buildTheme(kAnimeThemes.first).brightness.name, 'dark');
    expect(buildTheme(kAnimeThemes.first, light: true).brightness.name,
        'light');
  });
}

