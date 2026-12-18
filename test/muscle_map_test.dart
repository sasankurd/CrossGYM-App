import 'package:crossgym/data/exercise_library.dart';
import 'package:crossgym/data/body_paths.dart';
import 'package:crossgym/data/exercise_catalog.dart';
import 'package:crossgym/data/muscle_map.dart';
import 'package:crossgym/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final allParts = {...kMaleFront.parts.keys, ...kMaleBack.parts.keys};

  test('every mapped muscle part exists in the body drawing', () {
    for (final e in kMuscleParts.entries) {
      for (final p in e.value) {
        expect(allParts, contains(p), reason: '${e.key} -> $p');
      }
    }
  });

  test('library exercises highlight their main muscle', () {
    for (final e in kLibraryExercises) {
      final h = highlightFor(e);
      expect(h.primary, isNotEmpty, reason: e.slug);
    }
  });

  test('drawn exercises use their group; cardio is whole body', () {
    final bench = exerciseBySlug('bench-press')!;
    expect(highlightFor(bench).primary, contains('chest'));
    final burpee = exerciseBySlug('burpee')!;
    expect(highlightFor(burpee).wholeBody, isTrue);
    final ex = Exercise('x', WorkoutType.gym, 'Chest', muscle: 'Chest');
    final h = highlightFor(ex, helpers: ['Triceps', 'Shoulders', 'Chest']);
    expect(h.secondary, containsAll(['triceps', 'deltoids']));
    expect(h.secondary, isNot(contains('chest')));
  });
}
