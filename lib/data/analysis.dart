import 'models.dart';

/// Progressive-overload analysis of logged strength sets.
///
/// This is plain arithmetic and fixed rules, not a live AI model.
/// volume = sum of reps x kg. Estimated 1RM (the heaviest single you could
/// probably lift) uses the Epley formula: kg x (1 + reps / 30).

/// Estimated one-rep max for a set.
double estimateOneRepMax(int reps, double kg) =>
    reps <= 1 ? kg : kg * (1 + reps / 30);

/// First day of the month containing [d].
DateTime monthStart(DateTime d) => DateTime(d.year, d.month);

DateTime addMonths(DateTime m, int n) => DateTime(m.year, m.month + n);

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String monthLabel(DateTime m) => '${_monthNames[m.month - 1]} ${m.year}';
String monthShort(DateTime m) => _monthNames[m.month - 1];

/// Totals for one calendar month.
class MonthStats {
  const MonthStats({
    required this.month,
    required this.sessions,
    required this.sets,
    required this.reps,
    required this.volume,
    required this.heaviestKg,
    required this.bestOneRepMax,
    this.year = false,
  });

  /// First day of the month (or of the year when [year] is true).
  final DateTime month;
  final bool year;

  String get label => year ? '${month.year}' : monthLabel(month);
  String get shortLabel => year ? '${month.year}' : monthShort(month);
  DateTime get end => year ? DateTime(month.year + 1) : addMonths(month, 1);
  final int sessions;
  final int sets;
  final int reps;
  final double volume;
  final double heaviestKg;
  final double bestOneRepMax;

  bool get isEmpty => sessions == 0;
  double get avgKgPerRep => reps == 0 ? 0 : volume / reps;
  double get volumePerSession => sessions == 0 ? 0 : volume / sessions;
}

/// How one exercise moved between two months.
class LiftChange {
  const LiftChange({
    required this.name,
    required this.slug,
    required this.beforeVolume,
    required this.afterVolume,
    required this.beforeTopKg,
    required this.afterTopKg,
    required this.beforeOneRepMax,
    required this.afterOneRepMax,
  });

  final String name;
  final String slug;
  final double beforeVolume;
  final double afterVolume;
  final double beforeTopKg;
  final double afterTopKg;
  final double beforeOneRepMax;
  final double afterOneRepMax;

  bool get inBoth => beforeVolume > 0 && afterVolume > 0;
  double get volumePct => pctChange(beforeVolume, afterVolume);
  double get weightPct => pctChange(beforeTopKg, afterTopKg);
  double get oneRepMaxPct => pctChange(beforeOneRepMax, afterOneRepMax);

  Overload get verdict {
    if (!inBoth) return Overload.noData;
    // Heavier or stronger is overload; volume alone can also be overload.
    final strength = oneRepMaxPct;
    final vol = volumePct;
    if (strength >= 2 || (vol >= 5 && strength >= -1)) return Overload.up;
    if (strength <= -3 || vol <= -15) return Overload.down;
    return Overload.flat;
  }
}

enum Overload {
  up('Progressing'),
  flat('Holding'),
  down('Slipping'),
  noData('Not enough data');

  const Overload(this.label);
  final String label;
}

/// Percent change from [a] to [b]; 0 when there is no starting point.
double pctChange(double a, double b) => a <= 0 ? 0 : (b - a) / a * 100;

class ExerciseTotals {
  double volume = 0;
  double topKg = 0;
  double oneRm = 0;
  String name = '';
}

Iterable<WorkoutLog> _inMonth(List<WorkoutLog> logs, DateTime month,
    {bool year = false}) {
  final start = year ? DateTime(month.year) : monthStart(month);
  final end = year ? DateTime(month.year + 1) : addMonths(start, 1);
  return logs.where((l) =>
      l.exercises.isNotEmpty && !l.at.isBefore(start) && l.at.isBefore(end));
}

/// Years from the first logged workout with sets up to [now]'s year,
/// oldest first (at least the current and previous year).
List<MonthStats> recentYears(List<WorkoutLog> logs, DateTime now) {
  var first = now.year - 1;
  for (final l in logs) {
    if (l.exercises.isNotEmpty && l.at.year < first) first = l.at.year;
  }
  return [
    for (var y = first; y <= now.year; y++)
      monthStats(logs, DateTime(y), year: true),
  ];
}

/// Totals for [month]. Only workouts finished with sets count.
MonthStats monthStats(List<WorkoutLog> logs, DateTime month,
    {bool year = false}) {
  var sessions = 0, sets = 0, reps = 0;
  var volume = 0.0, top = 0.0, best = 0.0;
  for (final l in _inMonth(logs, month, year: year)) {
    sessions++;
    for (final e in l.exercises) {
      for (final s in e.sets) {
        sets++;
        reps += s.$1;
        volume += s.$1 * s.$2;
        if (s.$2 > top) top = s.$2;
        final rm = estimateOneRepMax(s.$1, s.$2);
        if (rm > best) best = rm;
      }
    }
  }
  return MonthStats(
    month: year ? DateTime(month.year) : monthStart(month),
    year: year,
    sessions: sessions,
    sets: sets,
    reps: reps,
    volume: volume,
    heaviestKg: top,
    bestOneRepMax: best,
  );
}

/// The last [count] months ending with the month of [now], oldest first.
List<MonthStats> recentMonths(List<WorkoutLog> logs, DateTime now,
    {int count = 6}) {
  final cur = monthStart(now);
  return [
    for (var i = count - 1; i >= 0; i--) monthStats(logs, addMonths(cur, -i)),
  ];
}

Map<String, ExerciseTotals> _perExercise(List<WorkoutLog> logs, DateTime m,
    {bool year = false}) {
  final out = <String, ExerciseTotals>{};
  for (final l in _inMonth(logs, m, year: year)) {
    for (final e in l.exercises) {
      final t = out.putIfAbsent(e.slug, ExerciseTotals.new)..name = e.name;
      for (final s in e.sets) {
        t.volume += s.$1 * s.$2;
        if (s.$2 > t.topKg) t.topKg = s.$2;
        final rm = estimateOneRepMax(s.$1, s.$2);
        if (rm > t.oneRm) t.oneRm = rm;
      }
    }
  }
  return out;
}

/// Exercise-by-exercise comparison of [before] and [after], biggest
/// after-month volume first.
List<LiftChange> liftChanges(
    List<WorkoutLog> logs, DateTime before, DateTime after,
    {bool year = false}) {
  final a = _perExercise(logs, before, year: year);
  final b = _perExercise(logs, after, year: year);
  final slugs = {...a.keys, ...b.keys};
  final out = [
    for (final s in slugs)
      LiftChange(
        name: (b[s] ?? a[s])!.name,
        slug: s,
        beforeVolume: a[s]?.volume ?? 0,
        afterVolume: b[s]?.volume ?? 0,
        beforeTopKg: a[s]?.topKg ?? 0,
        afterTopKg: b[s]?.topKg ?? 0,
        beforeOneRepMax: a[s]?.oneRm ?? 0,
        afterOneRepMax: b[s]?.oneRm ?? 0,
      ),
  ];
  out.sort((x, y) {
    final c = y.afterVolume.compareTo(x.afterVolume);
    return c != 0 ? c : y.beforeVolume.compareTo(x.beforeVolume);
  });
  return out;
}

/// Plain-language findings about [after] compared with [before].
/// Fixed rules over the numbers; says so when there is too little data.
List<String> insights(
    MonthStats before, MonthStats after, List<LiftChange> lifts) {
  if (after.isEmpty && before.isEmpty) {
    return const [
      'No strength sets logged in these months yet. Finish a workout with '
          'Start workout and tick your sets to build your history.',
    ];
  }
  if (before.isEmpty) {
    return [
      'There is nothing to compare against in ${before.label}. '
          'In ${after.label} you did ${after.sessions} session'
          '${after.sessions == 1 ? '' : 's'} and ${_kg(after.volume)} of '
          'volume. That is your starting line.',
    ];
  }
  if (after.isEmpty) {
    return [
      'No strength sets in ${after.label} yet, so there is '
          'nothing to compare with ${before.label}.',
    ];
  }
  final out = <String>[];
  final vol = pctChange(before.volume, after.volume);
  final top = pctChange(before.heaviestKg, after.heaviestKg);
  final rm = pctChange(before.bestOneRepMax, after.bestOneRepMax);
  out.add('${_move('Total volume', vol)} '
      '(${_kg(before.volume)} to ${_kg(after.volume)}).');
  if (before.sessions != after.sessions) {
    out.add('You trained ${after.sessions} times against '
        '${before.sessions}, so part of the volume change is simply '
        '${after.sessions > before.sessions ? 'more' : 'fewer'} sessions. '
        'Per session: ${_kg(before.volumePerSession)} to '
        '${_kg(after.volumePerSession)}.');
  }
  out.add('${_move('Heaviest set', top)} '
      '(${before.heaviestKg.toStringAsFixed(1)} to '
      '${after.heaviestKg.toStringAsFixed(1)} kg). '
      '${_move('Best estimated 1RM', rm)}.');
  if (vol > 5 && rm < -1) {
    out.add('Volume rose while your strength estimate fell. That often '
        'means more lighter work. If strength is the goal, add weight to '
        'your main lifts.');
  } else if (vol < -10 && rm > 1) {
    out.add('You did less volume but got stronger. That is a good sign: '
        'fewer, heavier sets are working.');
  }
  final both = lifts.where((l) => l.inBoth).toList();
  final up = both.where((l) => l.verdict == Overload.up).toList();
  final down = both.where((l) => l.verdict == Overload.down).toList();
  if (both.isNotEmpty) {
    out.add('${up.length} of ${both.length} exercises done in both months '
        'are progressing.');
  }
  if (up.isNotEmpty) {
    up.sort((a, b) => b.oneRepMaxPct.compareTo(a.oneRepMaxPct));
    out.add('Best mover: ${up.first.name} (estimated 1RM '
        '${_signed(up.first.oneRepMaxPct)}%).');
  }
  if (down.isNotEmpty) {
    out.add('Watch: ${down.map((l) => l.name).take(3).join(', ')} '
        '${down.length == 1 ? 'is' : 'are'} slipping. Try the same weight '
        'with one more rep, or a small weight jump next session.');
  }
  if (both.isNotEmpty && up.isEmpty && down.isEmpty) {
    out.add('Nothing moved much. To overload, add a rep to each set or '
        'about 2.5 kg when every set felt easy.');
  }
  if (after.sessions < 4) {
    out.add('Only ${after.sessions} session'
        '${after.sessions == 1 ? '' : 's'} in ${after.label}. A few more gives '
        'a more reliable comparison.');
  }
  return out;
}

String _move(String what, double pct) => pct.abs() < 0.5
    ? '$what held steady'
    : '$what ${pct > 0 ? 'rose' : 'fell'} ${pct.abs().toStringAsFixed(0)}%';

String _signed(double v) => '${v >= 0 ? '+' : ''}${v.toStringAsFixed(0)}';

String _kg(double v) =>
    v >= 10000 ? '${(v / 1000).toStringAsFixed(1)} t' : '${v.round()} kg';

/// Made-up history so the section can be previewed. Not real data.
List<WorkoutLog> sampleHistory(DateTime now) {
  final cur = monthStart(now);
  final out = <WorkoutLog>[];
  const lifts = [
    ('back-squat', 'Back Squat', 80.0, 2.5),
    ('bench-press', 'Bench Press', 60.0, 1.5),
    ('deadlift', 'Deadlift', 100.0, 3.0),
  ];
  for (var m = 3; m >= 0; m--) {
    final month = addMonths(cur, -m);
    final lastDay = m == 0 ? now.day : 28;
    final sessions = (6 + (3 - m)).clamp(1, lastDay);
    for (var s = 0; s < sessions; s++) {
      final at = DateTime(month.year, month.month, 1 + s * lastDay ~/ sessions);
      final step = (3 - m) * 4 + s * 0.3;
      out.add(WorkoutLog(WorkoutType.gym, at, id: 'sample$m$s', exercises: [
        for (final l in lifts)
          LoggedExercise(l.$1, l.$2, [
            for (var i = 0; i < 4; i++)
              (i == 3 ? 6 : 8, l.$3 + l.$4 * (3 - m) * 2 + step * 0.2),
          ]),
      ]));
    }
  }
  return out;
}
