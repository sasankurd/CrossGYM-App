import 'package:crossgym/data/exercise_catalog.dart';
import 'package:crossgym/data/exercise_library.dart';
import 'package:crossgym/data/models.dart';
import 'package:crossgym/data/exercise_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('library adds hundreds of exercises with unique ids', () {
    expect(kLibraryExercises.length, greaterThan(800));
    final slugs = kAllExercises.map((e) => e.slug).toSet();
    expect(slugs.length, kAllExercises.length);
  });

  test('every library exercise has a name, photo and a known group', () {
    for (final e in kLibraryExercises) {
      expect(e.name, isNotEmpty, reason: e.slug);
      expect(e.photoUrl(0), startsWith('https://'), reason: e.slug);
      expect(subCategoriesFor(e.type), contains(e.sub), reason: e.slug);
    }
  });

  test('lookups find both drawn and library exercises', () {
    expect(exerciseBySlug('squat'), isNotNull);
    final lib = kLibraryExercises.first;
    expect(exerciseBySlug(lib.slug)?.name, lib.name);
  });

  test('every training type still has exercises', () {
    for (final t in WorkoutType.values) {
      expect(exercisesFor(t), isNotEmpty, reason: t.name);
    }
  });

  test('library exercises have written steps; drawn ones do not', () async {
    for (final e in kLibraryExercises.take(40)) {
      final info = await loadExerciseInfo(e.slug);
      expect(info, isNotNull, reason: e.slug);
      expect(info!.steps, isNotEmpty, reason: e.slug);
    }
    expect(await loadExerciseInfo('squat'), isNull);
  });
}
