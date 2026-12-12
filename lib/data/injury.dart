/// Injury and pain swaps: flag a sore area and the app suggests, for each
/// planned exercise that loads that area, a different exercise for the same
/// muscle that loads it less.
///
/// This is a rule table made by hand from general training knowledge. It is
/// not medical advice and cannot diagnose anything. Sharp or sudden pain,
/// swelling, numbness, pain after a fall, or pain that does not settle should
/// be checked by a doctor or physiotherapist.
library;

import 'exercise_catalog.dart';
import 'models.dart';

enum BodyArea {
  neck('Neck'),
  shoulder('Shoulder'),
  elbow('Elbow'),
  wrist('Wrist'),
  lowerBack('Lower back'),
  hip('Hip'),
  knee('Knee'),
  ankle('Ankle');

  const BodyArea(this.label);
  final String label;
}

enum PainSide {
  left('Left'),
  right('Right'),
  both('Both / middle');

  const PainSide(this.label);
  final String label;
}

enum Muscle {
  quads('Quads'),
  hamstrings('Hamstrings'),
  glutes('Glutes'),
  chest('Chest'),
  back('Back'),
  shoulders('Shoulders'),
  biceps('Biceps'),
  triceps('Triceps'),
  core('Core'),
  calves('Calves'),
  cardio('Conditioning');

  const Muscle(this.label);
  final String label;
}

/// What an exercise trains and which joints it loads noticeably.
class MoveInfo {
  const MoveInfo(this.muscle, this.strain, {this.note});

  final Muscle muscle;
  final Set<BodyArea> strain;

  /// Advice when this exercise is suggested as a swap.
  final String? note;
}

/// Order inside each muscle is the order swaps are offered in: the gentlest,
/// most common choices first.
const Map<String, MoveInfo> kMoveInfo = {
  'wall-sit': MoveInfo(Muscle.quads, <BodyArea>{}, note: 'Hold only at a depth that is pain-free. Isometric: no movement through the joint.'),
  'leg-press': MoveInfo(Muscle.quads, {BodyArea.knee, BodyArea.hip}, note: 'Short, controlled range. Stop before pain.'),
  'belt-squat': MoveInfo(Muscle.quads, {BodyArea.knee}, note: 'Takes load off the spine.'),
  'goblet-squat': MoveInfo(Muscle.quads, {BodyArea.knee, BodyArea.hip}),
  'bodyweight-squat': MoveInfo(Muscle.quads, {BodyArea.knee}),
  'leg-extension': MoveInfo(Muscle.quads, {BodyArea.knee}, note: 'Light weight, slow.'),
  'squat': MoveInfo(Muscle.quads, {BodyArea.knee, BodyArea.hip, BodyArea.lowerBack}),
  'front-squat': MoveInfo(Muscle.quads, {BodyArea.knee, BodyArea.wrist, BodyArea.lowerBack}),
  'overhead-squat': MoveInfo(Muscle.quads, {BodyArea.shoulder, BodyArea.wrist, BodyArea.knee, BodyArea.lowerBack}),
  'pistol-squat': MoveInfo(Muscle.quads, {BodyArea.knee, BodyArea.ankle, BodyArea.hip}),
  'jump-squat': MoveInfo(Muscle.quads, {BodyArea.knee, BodyArea.ankle, BodyArea.hip}),
  'walking-lunge': MoveInfo(Muscle.quads, {BodyArea.knee, BodyArea.hip}),
  'lying-leg-curl': MoveInfo(Muscle.hamstrings, <BodyArea>{}),
  'seated-leg-curl': MoveInfo(Muscle.hamstrings, <BodyArea>{}),
  'stability-ball-hamstring-curl': MoveInfo(Muscle.hamstrings, <BodyArea>{}),
  'towel-hamstring-curl': MoveInfo(Muscle.hamstrings, <BodyArea>{}, note: 'Slide slowly, hips up.'),
  'dumbbell-romanian-deadlift': MoveInfo(Muscle.hamstrings, {BodyArea.lowerBack, BodyArea.hip}),
  'romanian-deadlift': MoveInfo(Muscle.hamstrings, {BodyArea.lowerBack, BodyArea.hip}),
  'kettlebell-swing': MoveInfo(Muscle.hamstrings, {BodyArea.lowerBack, BodyArea.hip}),
  'deadlift': MoveInfo(Muscle.hamstrings, {BodyArea.lowerBack, BodyArea.hip}),
  'good-morning': MoveInfo(Muscle.hamstrings, {BodyArea.lowerBack}),
  'nordic-hamstring-curl': MoveInfo(Muscle.hamstrings, {BodyArea.knee}),
  'glute-bridge': MoveInfo(Muscle.glutes, <BodyArea>{}),
  'single-leg-glute-bridge': MoveInfo(Muscle.glutes, <BodyArea>{}),
  'banded-glute-bridge': MoveInfo(Muscle.glutes, <BodyArea>{}),
  'clamshell': MoveInfo(Muscle.glutes, <BodyArea>{}),
  'side-lying-hip-abduction': MoveInfo(Muscle.glutes, <BodyArea>{}),
  'banded-lateral-walk': MoveInfo(Muscle.glutes, <BodyArea>{}),
  'donkey-kick': MoveInfo(Muscle.glutes, {BodyArea.wrist}),
  'hip-thrust': MoveInfo(Muscle.glutes, {BodyArea.hip}),
  'machine-chest-press': MoveInfo(Muscle.chest, <BodyArea>{}, note: 'Limited range: stop before the painful angle.'),
  'dumbbell-bench-press': MoveInfo(Muscle.chest, {BodyArea.shoulder}, note: 'Neutral (palms facing) grip is often kinder.'),
  'incline-push-up': MoveInfo(Muscle.chest, {BodyArea.wrist, BodyArea.shoulder}),
  'pec-deck': MoveInfo(Muscle.chest, {BodyArea.shoulder}, note: 'Stay in front of the body.'),
  'cable-fly': MoveInfo(Muscle.chest, {BodyArea.shoulder}),
  'knee-push-up': MoveInfo(Muscle.chest, {BodyArea.wrist, BodyArea.shoulder}),
  'bench-press': MoveInfo(Muscle.chest, {BodyArea.shoulder, BodyArea.elbow, BodyArea.wrist}),
  'push-up': MoveInfo(Muscle.chest, {BodyArea.shoulder, BodyArea.wrist}),
  'dip': MoveInfo(Muscle.chest, {BodyArea.shoulder, BodyArea.elbow}),
  'chest-supported-row': MoveInfo(Muscle.back, <BodyArea>{}, note: 'Back stays supported.'),
  'seated-row': MoveInfo(Muscle.back, <BodyArea>{}),
  'machine-row': MoveInfo(Muscle.back, <BodyArea>{}),
  'lat-pulldown': MoveInfo(Muscle.back, <BodyArea>{}, note: 'Lighter weight, stay in a pain-free range.'),
  'single-arm-cable-row': MoveInfo(Muscle.back, <BodyArea>{}),
  'band-pull-apart': MoveInfo(Muscle.back, <BodyArea>{}, note: 'Light band.'),
  'one-arm-dumbbell-row': MoveInfo(Muscle.back, <BodyArea>{}),
  'straight-arm-pulldown': MoveInfo(Muscle.back, {BodyArea.shoulder}),
  'barbell-row': MoveInfo(Muscle.back, {BodyArea.lowerBack, BodyArea.elbow}),
  'dumbbell-bent-over-row': MoveInfo(Muscle.back, {BodyArea.lowerBack}),
  'inverted-row': MoveInfo(Muscle.back, {BodyArea.shoulder, BodyArea.elbow}),
  'pull-up': MoveInfo(Muscle.back, {BodyArea.shoulder, BodyArea.elbow}),
  'chin-up': MoveInfo(Muscle.back, {BodyArea.shoulder, BodyArea.elbow}),
  'landmine-press': MoveInfo(Muscle.shoulders, <BodyArea>{}, note: 'Angled push is often kinder on the shoulder.'),
  'face-pull': MoveInfo(Muscle.shoulders, <BodyArea>{}, note: 'Light, slow.'),
  'band-reverse-fly': MoveInfo(Muscle.shoulders, <BodyArea>{}),
  'machine-shoulder-press': MoveInfo(Muscle.shoulders, {BodyArea.shoulder}),
  'lateral-raise': MoveInfo(Muscle.shoulders, {BodyArea.shoulder}),
  'overhead-press': MoveInfo(Muscle.shoulders, {BodyArea.shoulder, BodyArea.lowerBack}),
  'standing-dumbbell-press': MoveInfo(Muscle.shoulders, {BodyArea.shoulder}),
  'pike-push-up': MoveInfo(Muscle.shoulders, {BodyArea.shoulder, BodyArea.wrist}),
  'handstand-push-up': MoveInfo(Muscle.shoulders, {BodyArea.shoulder, BodyArea.wrist, BodyArea.neck}),
  'wall-walk': MoveInfo(Muscle.shoulders, {BodyArea.shoulder, BodyArea.wrist}),
  'band-biceps-curl': MoveInfo(Muscle.biceps, <BodyArea>{}, note: 'Light band, slow.'),
  'machine-biceps-curl': MoveInfo(Muscle.biceps, {BodyArea.elbow}),
  'cable-curl': MoveInfo(Muscle.biceps, {BodyArea.elbow}),
  'hammer-curl': MoveInfo(Muscle.biceps, {BodyArea.elbow, BodyArea.wrist}),
  'bicep-curl': MoveInfo(Muscle.biceps, {BodyArea.elbow}),
  'rope-tricep-pushdown': MoveInfo(Muscle.triceps, {BodyArea.elbow}),
  'tricep-pushdown': MoveInfo(Muscle.triceps, {BodyArea.elbow}),
  'overhead-tricep-extension': MoveInfo(Muscle.triceps, {BodyArea.elbow, BodyArea.shoulder}),
  'tricep-kickback': MoveInfo(Muscle.triceps, {BodyArea.elbow}),
  'bench-dip': MoveInfo(Muscle.triceps, {BodyArea.shoulder, BodyArea.wrist, BodyArea.elbow}),
  'dead-bug': MoveInfo(Muscle.core, <BodyArea>{}),
  'pallof-press': MoveInfo(Muscle.core, <BodyArea>{}, note: 'Anti-rotation, no spinal movement.'),
  'half-kneeling-pallof-press': MoveInfo(Muscle.core, <BodyArea>{}),
  'cable-pallof-hold': MoveInfo(Muscle.core, <BodyArea>{}),
  'banded-dead-bug': MoveInfo(Muscle.core, <BodyArea>{}),
  'plank': MoveInfo(Muscle.core, {BodyArea.wrist, BodyArea.shoulder}, note: 'On forearms if wrists are fine.'),
  'side-plank': MoveInfo(Muscle.core, {BodyArea.wrist, BodyArea.shoulder}),
  'bird-dog': MoveInfo(Muscle.core, {BodyArea.wrist, BodyArea.knee}),
  'bicycle-crunch': MoveInfo(Muscle.core, {BodyArea.neck, BodyArea.lowerBack}),
  'reverse-crunch': MoveInfo(Muscle.core, {BodyArea.lowerBack}),
  'hanging-leg-raise': MoveInfo(Muscle.core, {BodyArea.shoulder, BodyArea.elbow}),
  'ab-wheel': MoveInfo(Muscle.core, {BodyArea.shoulder, BodyArea.lowerBack}),
  'seated-calf-raise': MoveInfo(Muscle.calves, <BodyArea>{}),
  'leg-press-calf-raise': MoveInfo(Muscle.calves, <BodyArea>{}),
  'band-calf-raise': MoveInfo(Muscle.calves, <BodyArea>{}),
  'standing-calf-raise': MoveInfo(Muscle.calves, {BodyArea.ankle}),
  'single-leg-calf-raise': MoveInfo(Muscle.calves, {BodyArea.ankle}),
  'cycling': MoveInfo(Muscle.cardio, <BodyArea>{}),
  'elliptical': MoveInfo(Muscle.cardio, <BodyArea>{}),
  'walking': MoveInfo(Muscle.cardio, <BodyArea>{}),
  'treadmill-incline-walk': MoveInfo(Muscle.cardio, <BodyArea>{}),
  'assault-bike': MoveInfo(Muscle.cardio, <BodyArea>{}, note: 'Legs only if the arms are the problem.'),
  'swimming': MoveInfo(Muscle.cardio, {BodyArea.shoulder}),
  'rowing': MoveInfo(Muscle.cardio, {BodyArea.lowerBack}),
  'stair-climber': MoveInfo(Muscle.cardio, {BodyArea.knee}),
  'running': MoveInfo(Muscle.cardio, {BodyArea.knee, BodyArea.hip, BodyArea.ankle}),
  'jump-rope': MoveInfo(Muscle.cardio, {BodyArea.ankle, BodyArea.knee}),
  'high-knees': MoveInfo(Muscle.cardio, {BodyArea.knee, BodyArea.hip, BodyArea.ankle}),
  'burpee': MoveInfo(Muscle.cardio, {BodyArea.wrist, BodyArea.shoulder, BodyArea.knee, BodyArea.lowerBack}),
  'mountain-climber': MoveInfo(Muscle.cardio, {BodyArea.wrist, BodyArea.shoulder, BodyArea.hip}),
  'battle-ropes': MoveInfo(Muscle.cardio, {BodyArea.shoulder, BodyArea.elbow, BodyArea.lowerBack}),
  'skierg': MoveInfo(Muscle.cardio, {BodyArea.shoulder, BodyArea.lowerBack}),
};

/// One flagged sore spot.
class PainFlag {
  const PainFlag(this.area, this.side);

  final BodyArea area;
  final PainSide side;

  String get label => '${side == PainSide.both ? '' : '${side.label} '}'
      '${area.label.toLowerCase()}';

  Map<String, dynamic> toJson() => {'a': area.name, 's': side.name};

  static PainFlag? fromJson(Object? j) {
    if (j is! Map) return null;
    final a = BodyArea.values.asNameMap()[j['a']];
    final s = PainSide.values.asNameMap()[j['s']];
    if (a == null) return null;
    return PainFlag(a, s ?? PainSide.both);
  }
}

/// Whether [slug] loads any of [areas].
bool aggravates(String slug, Set<BodyArea> areas) {
  final info = kMoveInfo[slug];
  if (info == null) return false;
  return info.strain.any(areas.contains);
}

/// A suggested change for one planned exercise.
class Swap {
  const Swap({
    required this.itemId,
    required this.fromName,
    required this.because,
    required this.muscle,
    this.to,
    this.note,
  });

  final int itemId;
  final String fromName;

  /// Flagged areas the original exercise loads.
  final List<BodyArea> because;
  final Muscle muscle;

  /// The replacement, or null when nothing in the app fits.
  final Exercise? to;
  final String? note;
}

/// Swaps for the exercises in [items] given the sore [areas]. Exercises that
/// do not load a sore area are left alone. Generated WODs are never changed.
List<Swap> suggestSwaps(List<PlannedExercise> items, Set<BodyArea> areas) {
  if (areas.isEmpty) return const [];
  final used = {for (final p in items) p.exercise.slug};
  final out = <Swap>[];
  for (final p in items) {
    if (p.isWod) continue;
    final info = kMoveInfo[p.exercise.slug];
    if (info == null || !info.strain.any(areas.contains)) continue;
    Exercise? pick;
    String? note;
    for (final e in kMoveInfo.entries) {
      if (e.value.muscle != info.muscle) continue;
      if (e.key == p.exercise.slug || used.contains(e.key)) continue;
      if (e.value.strain.any(areas.contains)) continue;
      final ex = exerciseBySlug(e.key);
      if (ex == null) continue;
      pick = ex;
      note = e.value.note;
      break;
    }
    if (pick != null) used.add(pick.slug);
    out.add(Swap(
      itemId: p.id,
      fromName: p.title ?? p.exercise.name,
      because: [
        for (final a in BodyArea.values)
          if (info.strain.contains(a) && areas.contains(a)) a,
      ],
      muscle: info.muscle,
      to: pick,
      note: note,
    ));
  }
  return out;
}
