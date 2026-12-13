/// A group of exercises done as one AMRAP or EMOM block inside a plan day.
library;

enum BlockMode {
  amrap('AMRAP', 'As many rounds as possible in the time.'),
  emom('EMOM', 'Every minute on the minute.');

  const BlockMode(this.label, this.description);
  final String label;
  final String description;
}

String blockTitle(BlockMode mode, int minutes) =>
    '${mode.label} $minutes min';

/// The instructions printed on the plan card.
String blockNote(BlockMode mode, int minutes, List<(String, int)> moves) {
  final b = StringBuffer();
  switch (mode) {
    case BlockMode.amrap:
      b.writeln('${mode.label} $minutes min. Repeat this round and count '
          'your rounds:');
      for (final (name, reps) in moves) {
        b.writeln('- $reps $name');
      }
      b.write('Score: rounds plus extra reps.');
    case BlockMode.emom:
      if (moves.length == 1) {
        b.writeln('${mode.label} $minutes min. Every minute, start:');
        b.writeln('- ${moves.first.$2} ${moves.first.$1}');
      } else {
        b.writeln('${mode.label} $minutes min. Take turns, one move each '
            'minute, then start over:');
        for (var i = 0; i < moves.length; i++) {
          b.writeln('- Minute ${i + 1}: ${moves[i].$2} ${moves[i].$1}');
        }
      }
      b.write('Rest what is left of each minute.');
  }
  return b.toString();
}
