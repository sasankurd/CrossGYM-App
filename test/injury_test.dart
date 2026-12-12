import 'package:crossgym/data/exercise_catalog.dart';
import 'package:crossgym/data/injury.dart';
import 'package:crossgym/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

PlannedExercise plan(int id, String slug) =>
    PlannedExercise(id: id, exercise: exerciseBySlug(slug)!);

void main() {
  test('every table entry is a real exercise with a drawing in the catalog', () {
    for (final slug in kMoveInfo.keys) {
      expect(exerciseBySlug(slug), isNotNull, reason: slug);
    }
  });

  test('knee pain swaps a squat for something that spares the knee', () {
    final items = [plan(1, 'squat'), plan(2, 'bench-press')];
    final swaps = suggestSwaps(items, {BodyArea.knee});
    expect(swaps.length, 1);
    expect(swaps.single.itemId, 1);
    expect(swaps.single.muscle, Muscle.quads);
    final to = swaps.single.to!;
    expect(kMoveInfo[to.slug]!.strain.contains(BodyArea.knee), isFalse);
    expect(kMoveInfo[to.slug]!.muscle, Muscle.quads);
  });

  test('shoulder pain moves a bench press to a shoulder-friendly press', () {
    final swaps =
        suggestSwaps([plan(1, 'bench-press')], {BodyArea.shoulder});
    expect(swaps.single.to!.slug, 'machine-chest-press');
  });

  test('swaps do not repeat exercises already in the day', () {
    final swaps = suggestSwaps(
        [plan(1, 'squat'), plan(2, 'front-squat'), plan(3, 'wall-sit')],
        {BodyArea.lowerBack});
    final slugs = swaps.map((s) => s.to!.slug).toList();
    expect(slugs.toSet().length, slugs.length);
    expect(slugs.contains('wall-sit'), isFalse);
  });

  test('no flags, no swaps; nothing fits is reported, not invented', () {
    expect(suggestSwaps([plan(1, 'squat')], {}), isEmpty);
    final s = suggestSwaps([plan(1, 'rope-tricep-pushdown')], {BodyArea.elbow});
    expect(s.single.to, isNull);
  });

  test('pain flags survive JSON', () {
    const f = PainFlag(BodyArea.shoulder, PainSide.left);
    final back = PainFlag.fromJson(f.toJson())!;
    expect(back.label, 'Left shoulder');
  });
}
