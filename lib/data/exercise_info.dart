import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Written help for a library exercise.
class ExerciseInfo {
  const ExerciseInfo({
    required this.level,
    required this.steps,
    required this.secondary,
  });

  final String level;
  final List<String> steps;
  final List<String> secondary;
}

Map<String, ExerciseInfo>? _cache;

/// Steps, level and helper muscles for an exercise, or null when there are
/// none (the drawn exercises have no written steps).
Future<ExerciseInfo?> loadExerciseInfo(String slug) async {
  if (_cache == null) {
    try {
      final raw = await rootBundle.loadString('assets/exercise_info.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _cache = {
        for (final e in json.entries)
          e.key: ExerciseInfo(
            level: ((e.value as Map)['l'] as String?) ?? '',
            steps: [for (final s in (e.value as Map)['s'] as List) '$s'],
            secondary: [for (final s in (e.value as Map)['m'] as List) '$s'],
          ),
      };
    } on Object {
      return null;
    }
  }
  return _cache![slug];
}
