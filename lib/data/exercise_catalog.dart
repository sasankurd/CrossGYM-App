import 'exercise_library.dart';
import 'models.dart';

/// Every slug here must exist as `assets/art/<slug>.txt`
/// (checked by tool/check_assets.sh).
const List<Exercise> kExercises = [
  // Running and cardio
  Exercise('running', WorkoutType.running, 'Run and walk'),
  Exercise('walking', WorkoutType.running, 'Run and walk'),
  Exercise('treadmill-incline-walk', WorkoutType.running, 'Run and walk'),
  Exercise('cycling', WorkoutType.running, 'Cardio'),
  Exercise('jump-rope', WorkoutType.running, 'Cardio'),
  Exercise('high-knees', WorkoutType.running, 'Cardio'),

  // Gym
  Exercise('squat', WorkoutType.gym, 'Legs'),
  Exercise('goblet-squat', WorkoutType.gym, 'Legs'),
  Exercise('front-squat', WorkoutType.gym, 'Legs'),
  Exercise('romanian-deadlift', WorkoutType.gym, 'Legs'),
  Exercise('bench-press', WorkoutType.gym, 'Chest'),
  Exercise('deadlift', WorkoutType.gym, 'Back'),
  Exercise('pull-up', WorkoutType.gym, 'Back'),
  Exercise('barbell-row', WorkoutType.gym, 'Back'),
  Exercise('hammer-curl', WorkoutType.gym, 'Arms'),
  Exercise('rope-tricep-pushdown', WorkoutType.gym, 'Arms'),

  // CrossFit
  Exercise('burpee', WorkoutType.crossfit, 'Metcon'),
  Exercise('mountain-climber', WorkoutType.crossfit, 'Metcon'),
  Exercise('battle-ropes', WorkoutType.crossfit, 'Metcon'),
  Exercise('rowing', WorkoutType.crossfit, 'Metcon'),
  Exercise('kettlebell-swing', WorkoutType.crossfit, 'Weightlifting'),
  Exercise('overhead-squat', WorkoutType.crossfit, 'Weightlifting'),
  Exercise('wall-walk', WorkoutType.crossfit, 'Gymnastics'),
  Exercise('handstand-push-up', WorkoutType.crossfit, 'Gymnastics'),
  Exercise('pistol-squat', WorkoutType.crossfit, 'Gymnastics'),

  // Pilates
  Exercise('plank', WorkoutType.pilates, 'Core'),
  Exercise('side-plank', WorkoutType.pilates, 'Core'),
  Exercise('dead-bug', WorkoutType.pilates, 'Core'),
  Exercise('bird-dog', WorkoutType.pilates, 'Core'),
  Exercise('bicycle-crunch', WorkoutType.pilates, 'Core'),
  Exercise('reverse-crunch', WorkoutType.pilates, 'Core'),
  Exercise('glute-bridge', WorkoutType.pilates, 'Glutes'),
  Exercise('single-leg-glute-bridge', WorkoutType.pilates, 'Glutes'),
  Exercise('clamshell', WorkoutType.pilates, 'Glutes'),

  // Recovery and mobility
  Exercise('hamstring-stretch', WorkoutType.recovery, 'Lower body'),
  Exercise('kneeling-hip-flexor-stretch', WorkoutType.recovery, 'Lower body'),
  Exercise('standing-quad-stretch', WorkoutType.recovery, 'Lower body'),
  Exercise('wall-calf-stretch', WorkoutType.recovery, 'Lower body'),
  Exercise('butterfly-stretch', WorkoutType.recovery, 'Lower body'),
  Exercise('seated-forward-fold-stretch', WorkoutType.recovery, 'Lower body'),
  Exercise('childs-pose', WorkoutType.recovery, 'Upper body and spine'),
  Exercise('cat-cow-stretch', WorkoutType.recovery, 'Upper body and spine'),
  Exercise('cross-body-shoulder-stretch', WorkoutType.recovery,
      'Upper body and spine'),
  Exercise('doorway-chest-stretch', WorkoutType.recovery,
      'Upper body and spine'),
  Exercise('worlds-greatest-stretch', WorkoutType.recovery, 'Full body'),

  // More strength moves (used by the injury swap tool too)
  Exercise('wall-sit', WorkoutType.gym, 'Legs'),
  Exercise('leg-press', WorkoutType.gym, 'Legs'),
  Exercise('belt-squat', WorkoutType.gym, 'Legs'),
  Exercise('bodyweight-squat', WorkoutType.gym, 'Legs'),
  Exercise('leg-extension', WorkoutType.gym, 'Legs'),
  Exercise('jump-squat', WorkoutType.gym, 'Legs'),
  Exercise('walking-lunge', WorkoutType.gym, 'Legs'),
  Exercise('lying-leg-curl', WorkoutType.gym, 'Legs'),
  Exercise('seated-leg-curl', WorkoutType.gym, 'Legs'),
  Exercise('stability-ball-hamstring-curl', WorkoutType.gym, 'Legs'),
  Exercise('towel-hamstring-curl', WorkoutType.gym, 'Legs'),
  Exercise('dumbbell-romanian-deadlift', WorkoutType.gym, 'Legs'),
  Exercise('good-morning', WorkoutType.gym, 'Legs'),
  Exercise('nordic-hamstring-curl', WorkoutType.gym, 'Legs'),
  Exercise('banded-glute-bridge', WorkoutType.pilates, 'Glutes'),
  Exercise('side-lying-hip-abduction', WorkoutType.pilates, 'Glutes'),
  Exercise('banded-lateral-walk', WorkoutType.pilates, 'Glutes'),
  Exercise('donkey-kick', WorkoutType.pilates, 'Glutes'),
  Exercise('hip-thrust', WorkoutType.gym, 'Legs'),
  Exercise('machine-chest-press', WorkoutType.gym, 'Chest'),
  Exercise('dumbbell-bench-press', WorkoutType.gym, 'Chest'),
  Exercise('incline-push-up', WorkoutType.gym, 'Chest'),
  Exercise('pec-deck', WorkoutType.gym, 'Chest'),
  Exercise('cable-fly', WorkoutType.gym, 'Chest'),
  Exercise('knee-push-up', WorkoutType.gym, 'Chest'),
  Exercise('push-up', WorkoutType.gym, 'Chest'),
  Exercise('dip', WorkoutType.gym, 'Chest'),
  Exercise('chest-supported-row', WorkoutType.gym, 'Back'),
  Exercise('seated-row', WorkoutType.gym, 'Back'),
  Exercise('machine-row', WorkoutType.gym, 'Back'),
  Exercise('lat-pulldown', WorkoutType.gym, 'Back'),
  Exercise('single-arm-cable-row', WorkoutType.gym, 'Back'),
  Exercise('band-pull-apart', WorkoutType.gym, 'Back'),
  Exercise('one-arm-dumbbell-row', WorkoutType.gym, 'Back'),
  Exercise('straight-arm-pulldown', WorkoutType.gym, 'Back'),
  Exercise('dumbbell-bent-over-row', WorkoutType.gym, 'Back'),
  Exercise('inverted-row', WorkoutType.gym, 'Back'),
  Exercise('chin-up', WorkoutType.gym, 'Back'),
  Exercise('landmine-press', WorkoutType.gym, 'Shoulders'),
  Exercise('face-pull', WorkoutType.gym, 'Shoulders'),
  Exercise('band-reverse-fly', WorkoutType.gym, 'Shoulders'),
  Exercise('machine-shoulder-press', WorkoutType.gym, 'Shoulders'),
  Exercise('lateral-raise', WorkoutType.gym, 'Shoulders'),
  Exercise('overhead-press', WorkoutType.gym, 'Shoulders'),
  Exercise('standing-dumbbell-press', WorkoutType.gym, 'Shoulders'),
  Exercise('pike-push-up', WorkoutType.gym, 'Shoulders'),
  Exercise('band-biceps-curl', WorkoutType.gym, 'Arms'),
  Exercise('machine-biceps-curl', WorkoutType.gym, 'Arms'),
  Exercise('cable-curl', WorkoutType.gym, 'Arms'),
  Exercise('bicep-curl', WorkoutType.gym, 'Arms'),
  Exercise('tricep-pushdown', WorkoutType.gym, 'Arms'),
  Exercise('overhead-tricep-extension', WorkoutType.gym, 'Arms'),
  Exercise('tricep-kickback', WorkoutType.gym, 'Arms'),
  Exercise('bench-dip', WorkoutType.gym, 'Arms'),
  Exercise('pallof-press', WorkoutType.gym, 'Core'),
  Exercise('half-kneeling-pallof-press', WorkoutType.gym, 'Core'),
  Exercise('cable-pallof-hold', WorkoutType.gym, 'Core'),
  Exercise('banded-dead-bug', WorkoutType.pilates, 'Core'),
  Exercise('hanging-leg-raise', WorkoutType.gym, 'Core'),
  Exercise('ab-wheel', WorkoutType.gym, 'Core'),
  Exercise('seated-calf-raise', WorkoutType.gym, 'Legs'),
  Exercise('leg-press-calf-raise', WorkoutType.gym, 'Legs'),
  Exercise('band-calf-raise', WorkoutType.gym, 'Legs'),
  Exercise('standing-calf-raise', WorkoutType.gym, 'Legs'),
  Exercise('single-leg-calf-raise', WorkoutType.gym, 'Legs'),
  Exercise('elliptical', WorkoutType.running, 'Cardio'),
  Exercise('assault-bike', WorkoutType.crossfit, 'Metcon'),
  Exercise('swimming', WorkoutType.running, 'Cardio'),
  Exercise('stair-climber', WorkoutType.running, 'Cardio'),
  Exercise('skierg', WorkoutType.crossfit, 'Metcon'),
];

/// The drawn exercises first, then the photo library.
final List<Exercise> kAllExercises = [...kExercises, ...kLibraryExercises];

final Map<String, Exercise> _bySlug = {
  for (final e in kAllExercises) e.slug: e,
};

List<Exercise> exercisesFor(WorkoutType type) =>
    kAllExercises.where((e) => e.type == type).toList();

List<String> subCategoriesFor(WorkoutType type) {
  final subs = <String>[];
  for (final e in kAllExercises) {
    if (e.type == type && !subs.contains(e.sub)) subs.add(e.sub);
  }
  return subs;
}

Exercise? exerciseBySlug(String slug) => _bySlug[slug];
