import 'dart:convert';

import 'package:crossgym/data/export/plan_pdf.dart';
import 'package:crossgym/data/exercise_catalog.dart';
import 'package:crossgym/data/models.dart';
import 'package:crossgym/data/plan_share.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Program program() {
    final p = Program(id: 'p', name: 'Push Pull');
    final day = p.days.first..type = WorkoutType.gym;
    final a = PlannedExercise(id: 1, exercise: kExercises.first);
    a.sets
      ..clear()
      ..addAll([SetEntry(reps: 10, kg: 40), SetEntry(reps: 10, kg: 40)]);
    final b = PlannedExercise(id: 2, exercise: kExercises[1]);
    b.sets
      ..clear()
      ..addAll([SetEntry(reps: 8, kg: 50), SetEntry(reps: 6, kg: 55)]);
    day.items.addAll([a, b]);
    return p;
  }

  test('sets read as 2 x 10 at 40 kg, or per set when they differ', () {
    final p = program();
    expect(setsText(p.days.first.items[0]), '2 x 10 at 40 kg');
    expect(setsText(p.days.first.items[1]), '8 at 50 kg, 6 at 55 kg');
  });

  test('day and program text', () {
    final p = program();
    final t = dayShareText(p, p.days.first);
    expect(t, contains('Day 1 (Gym) - Push Pull'));
    expect(t, contains('1. ${kExercises.first.name} - 2 x 10 at 40 kg'));
    expect(t, endsWith('Shared from CrossGYM'));
    expect(programShareText(p), contains('Push Pull'));
  });

  test('empty day says so', () {
    final p = Program(id: 'p', name: 'X');
    expect(dayShareText(p, p.days.first), contains('No exercises yet.'));
  });

  test('PDF export makes a real PDF', () async {
    final p = program();
    final bytes = await buildPlanPdf(
        title: p.name, subtitle: '1 day', days: p.days);
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expect(bytes.length, greaterThan(500));
  });
}
