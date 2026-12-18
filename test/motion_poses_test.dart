import 'package:crossgym/data/exercise_catalog.dart';
import 'package:crossgym/data/motion_poses.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every exercise gets a motion with sane poses', () {
    for (final e in kAllExercises) {
      final key = motionKeyFor(e);
      expect(kMotions.containsKey(key), isTrue, reason: '${e.slug} -> $key');
      final m = motionFor(e);
      for (final pose in [m.a, m.b, blendPose(m.a, m.b, .5)]) {
        final s = skeletonOf(pose);
        for (final p in s.all) {
          expect(p.$1.isFinite && p.$2.isFinite, isTrue, reason: e.slug);
          expect(p.$1.abs() < 120 && p.$2.abs() < 120, isTrue,
              reason: '${e.slug} out of range');
        }
      }
    }
  });

  test('common exercises map to the right movement', () {
    String key(String slug) => motionKeyFor(exerciseBySlug(slug)!);
    expect(key('x-barbell-bench-press-medium-grip'), 'bench');
    expect(key('x-pullups'), 'pullup');
  });
}
