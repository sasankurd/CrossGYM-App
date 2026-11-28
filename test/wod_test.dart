import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:crossgym/data/wod.dart';

void main() {
  test('every move that has art points to a real file', () {
    for (final m in kWodMoves) {
      if (m.slug != null) {
        expect(File('assets/art/${m.slug}.txt').existsSync(), isTrue,
            reason: m.name);
      }
    }
  });

  test('bodyweight only works for every type and level', () {
    for (final t in WodType.values) {
      for (final l in WodLevel.values) {
        final w = generateWod(
            type: t,
            equipment: {},
            minutes: 12,
            level: l,
            random: Random(1));
        expect(w.items, isNotEmpty);
        for (final i in w.items) {
          expect(i.move.needs, isEmpty, reason: i.move.name);
        }
      }
    }
  });

  test('fuzz: moves only use selected equipment, formats are sane', () {
    final r = Random(7);
    for (var n = 0; n < 400; n++) {
      final eq = {
        for (final e in Equipment.values)
          if (r.nextBool()) e,
      };
      final t = WodType.values[r.nextInt(WodType.values.length)];
      final l = WodLevel.values[r.nextInt(WodLevel.values.length)];
      final mins = [8, 10, 12, 15, 20, 30][r.nextInt(6)];
      final w = generateWod(
          type: t, equipment: eq, minutes: mins, level: l, random: r);
      expect(w.items, isNotEmpty);
      for (final i in w.items) {
        expect(eq.containsAll(i.move.needs), isTrue, reason: i.text);
        expect(i.move.minLevel.index <= l.index, isTrue);
      }
      if (w.type == WodType.emom) {
        final stations = w.items.length;
        expect(mins % stations, 0);
      }
      expect(w.toText(), contains(w.format));
    }
  });

  test('21-15-9 uses two rep moves; scaled uses 15-10-5', () {
    final w = generateWod(
        type: WodType.ladder,
        equipment: {Equipment.kettlebell, Equipment.rower},
        minutes: 10,
        level: WodLevel.scaled,
        random: Random(3));
    expect(w.items.length, 2);
    expect(w.format, contains('15-10-5'));
    for (final i in w.items) {
      expect(i.move.unit, Unit.reps);
    }
    final rx = generateWod(
        type: WodType.ladder,
        equipment: {},
        minutes: 10,
        level: WodLevel.rx,
        random: Random(3));
    expect(rx.format, contains('21-15-9'));
  });

  test('same seed gives the same workout', () {
    String run() => generateWod(
            type: WodType.amrap,
            equipment: {Equipment.dumbbells, Equipment.pullUpBar},
            minutes: 15,
            level: WodLevel.intermediate,
            random: Random(42))
        .toText();
    expect(run(), run());
  });

  test('picked equipment shows up in the workout', () {
    for (var s = 0; s < 30; s++) {
      final w = generateWod(
          type: WodType.amrap,
          equipment: {Equipment.kettlebell},
          minutes: 15,
          level: WodLevel.intermediate,
          random: Random(s));
      expect(w.items.any((i) => i.move.needs.isNotEmpty), isTrue);
    }
  });
}
