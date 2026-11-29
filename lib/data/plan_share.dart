/// Turns plan days into text that can be sent, posted or put in a PDF.
library;

import 'models.dart';

String _kg(double kg) =>
    kg == kg.roundToDouble() ? kg.toStringAsFixed(0) : kg.toStringAsFixed(1);

/// "3 x 10 at 40 kg", or one entry per set when the sets differ.
String setsText(PlannedExercise p) {
  final sets = p.sets;
  if (sets.isEmpty) return '';
  String one(SetEntry s) => s.kg > 0 ? '${s.reps} at ${_kg(s.kg)} kg' : '${s.reps}';
  final first = one(sets.first);
  if (sets.every((s) => one(s) == first)) return '${sets.length} x $first';
  return sets.map(one).join(', ');
}

/// One line per exercise (a generated workout keeps its own text).
String exerciseLine(PlannedExercise p) {
  if (p.isWod) return '${p.title ?? p.exercise.name}\n${p.note}';
  return '${p.exercise.name} - ${setsText(p)}';
}

/// A day as plain text.
String dayShareText(Program program, PlanDay day) {
  final b = StringBuffer()
    ..writeln('${day.name} (${day.effectiveType.label}) - ${program.name}');
  if (day.items.isEmpty) {
    b.writeln('No exercises yet.');
  } else {
    for (var i = 0; i < day.items.length; i++) {
      b.writeln('${i + 1}. ${exerciseLine(day.items[i])}');
    }
  }
  b.write('Shared from CrossGYM');
  return b.toString();
}

/// A whole program as plain text.
String programShareText(Program program) {
  final b = StringBuffer()..writeln(program.name);
  for (final d in program.days) {
    b
      ..writeln()
      ..writeln('${d.name} (${d.effectiveType.label})');
    if (d.items.isEmpty) b.writeln('No exercises yet.');
    for (var i = 0; i < d.items.length; i++) {
      b.writeln('${i + 1}. ${exerciseLine(d.items[i])}');
    }
  }
  b
    ..writeln()
    ..write('Shared from CrossGYM');
  return b.toString();
}
