import 'package:crossgym/data/analysis.dart';
import 'package:crossgym/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

WorkoutLog log(DateTime at, double kg, {int reps = 5, int sets = 3}) =>
    WorkoutLog(WorkoutType.gym, at, exercises: [
      LoggedExercise('back-squat', 'Back Squat', [
        for (var i = 0; i < sets; i++) (reps, kg),
      ]),
    ]);

void main() {
  test('estimated 1RM uses Epley', () {
    expect(estimateOneRepMax(1, 100), 100);
    expect(estimateOneRepMax(10, 60), closeTo(80, 0.001));
  });

  test('month stats add up volume and heaviest set', () {
    final logs = [log(DateTime(2026, 11, 3), 100), log(DateTime(2026, 11, 9), 110)];
    final m = monthStats(logs, DateTime(2026, 11, 20));
    expect(m.sessions, 2);
    expect(m.sets, 6);
    expect(m.volume, 5 * 100 * 3 + 5 * 110 * 3);
    expect(m.heaviestKg, 110);
    expect(monthStats(logs, DateTime(2026, 10)).isEmpty, isTrue);
  });

  test('lift change flags progress and slipping', () {
    final up = liftChanges(
        [log(DateTime(2026, 10, 5), 100), log(DateTime(2026, 11, 5), 110)],
        DateTime(2026, 10), DateTime(2026, 11));
    expect(up.single.verdict, Overload.up);
    final down = liftChanges(
        [log(DateTime(2026, 10, 5), 100), log(DateTime(2026, 11, 5), 90)],
        DateTime(2026, 10), DateTime(2026, 11));
    expect(down.single.verdict, Overload.down);
    final none = liftChanges([log(DateTime(2026, 11, 5), 90)],
        DateTime(2026, 10), DateTime(2026, 11));
    expect(none.single.verdict, Overload.noData);
  });

  test('insights handle empty history and real comparisons', () {
    final e = monthStats(const [], DateTime(2026, 11));
    expect(insights(e, e, const []).single, contains('Start workout'));
    final logs = [log(DateTime(2026, 10, 5), 100), log(DateTime(2026, 11, 5), 110)];
    final a = monthStats(logs, DateTime(2026, 10));
    final b = monthStats(logs, DateTime(2026, 11));
    final notes = insights(a, b, liftChanges(logs, a.month, b.month));
    expect(notes.first, contains('Total volume rose'));
    expect(notes.join(' '), contains('1 of 1'));
  });

  test('logged sets survive JSON', () {
    final l = log(DateTime(2026, 11, 5), 102.5);
    final back = WorkoutLog.fromJson(l.toJson());
    expect(back.exercises.single.sets.first, (5, 102.5));
    expect(back.exercises.single.name, 'Back Squat');
  });

  test('sample history shows progress', () {
    final months = recentMonths(sampleHistory(DateTime(2026, 11, 28)), DateTime(2026, 11, 28));
    expect(months.last.volume, greaterThan(months[months.length - 2].volume));
  });

  test('years can be compared whole', () {
    final logs = [
      log(DateTime(2025, 3, 5), 100),
      log(DateTime(2025, 9, 5), 100),
      log(DateTime(2026, 2, 5), 110),
    ];
    final y = recentYears(logs, DateTime(2026, 11, 30));
    expect(y.map((e) => e.label), ['2025', '2026']);
    expect(y.first.sessions, 2);
    final lifts = liftChanges(logs, DateTime(2025), DateTime(2026), year: true);
    expect(lifts.single.verdict, Overload.up);
    expect(insights(y.first, y.last, lifts).first, contains('Total volume'));
  });
}
