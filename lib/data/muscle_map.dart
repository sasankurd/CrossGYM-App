import 'models.dart';

/// Which parts of the body diagram to color for an exercise.
class MuscleHighlight {
  const MuscleHighlight({
    required this.primary,
    required this.secondary,
    required this.mainNames,
    required this.helperNames,
    this.wholeBody = false,
  });

  /// Part names of the body drawing (see body_paths.dart) to color strongly.
  final Set<String> primary;

  /// Parts to color lightly: muscles that help.
  final Set<String> secondary;
  final List<String> mainNames;
  final List<String> helperNames;
  final bool wholeBody;
}

/// Body parts that make up each muscle name used by the exercise library.
const Map<String, List<String>> kMuscleParts = {
  'abdominals': ['abs', 'obliques'],
  'abductors': ['gluteal', 'hip-flexors'],
  'adductors': ['adductors'],
  'biceps': ['biceps'],
  'calves': ['calves', 'tibialis'],
  'chest': ['chest'],
  'forearms': ['forearm'],
  'glutes': ['gluteal'],
  'hamstrings': ['hamstring'],
  'lats': ['upper-back'],
  'lower back': ['lower-back'],
  'middle back': ['upper-back'],
  'neck': ['neck'],
  'quadriceps': ['quadriceps'],
  'shoulders': ['deltoids'],
  'traps': ['trapezius'],
  'triceps': ['triceps'],
};

/// Muscle names for the drawn exercises, which only know their group.
const Map<String, List<String>> _groupMuscles = {
  'Chest': ['chest'],
  'Back': ['lats', 'middle back', 'lower back', 'traps'],
  'Shoulders': ['shoulders', 'traps'],
  'Arms': ['biceps', 'triceps', 'forearms'],
  'Core': ['abdominals'],
  'Glutes': ['glutes'],
  'Legs': ['quadriceps', 'hamstrings', 'glutes', 'calves'],
  'Lower body': ['quadriceps', 'hamstrings', 'glutes', 'calves'],
  'Run and walk': ['quadriceps', 'hamstrings', 'glutes', 'calves'],
  'Upper body and spine': ['chest', 'shoulders', 'traps', 'middle back'],
};

String _title(String s) => s
    .split(' ')
    .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');

/// Works out the muscles to show for [e]. [helpers] are the library's
/// secondary muscles (Title Case or lower case), if known.
MuscleHighlight highlightFor(Exercise e, {List<String> helpers = const []}) {
  final mainKeys = <String>[];
  if (e.muscle != null) {
    mainKeys.add(e.muscle!.toLowerCase());
  } else {
    final group = _groupMuscles[e.sub];
    if (group == null) {
      // Cardio, Metcon, Gymnastics, Weightlifting: the whole body works.
      final all = {for (final p in kMuscleParts.values) ...p};
      return MuscleHighlight(
        primary: all,
        secondary: const {},
        mainNames: const [],
        helperNames: const [],
        wholeBody: true,
      );
    }
    mainKeys.addAll(group);
  }
  final helperKeys = [
    for (final h in helpers)
      if (kMuscleParts.containsKey(h.toLowerCase()) &&
          !mainKeys.contains(h.toLowerCase()))
        h.toLowerCase(),
  ];
  return MuscleHighlight(
    primary: {for (final k in mainKeys) ...?kMuscleParts[k]},
    secondary: {
      for (final k in helperKeys) ...?kMuscleParts[k],
    },
    mainNames: [for (final k in mainKeys) _title(k)],
    helperNames: [for (final k in helperKeys) _title(k)],
  );
}
