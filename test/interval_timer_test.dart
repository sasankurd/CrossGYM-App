import 'package:crossgym/data/interval_timer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tabata is 8 rounds with no rest after the last', () {
    final p = tabataPlan();
    final work = p.phases.where((x) => x.kind == PhaseKind.work).length;
    final rest = p.phases.where((x) => x.kind == PhaseKind.rest).length;
    expect(work, 8);
    expect(rest, 7);
    expect(p.totalSeconds, kPrepSeconds + 8 * 20 + 7 * 10);
  });

  test('EMOM has one round per minute; E2MOM one per two', () {
    expect(emomPlan(10).phases.where((x) => x.kind == PhaseKind.work).length, 10);
    final e2 = emomPlan(10, everySeconds: 120);
    expect(e2.phases.where((x) => x.kind == PhaseKind.work).length, 5);
    expect(e2.mode, TimerMode.e2mom);
  });

  test('position moves through phases', () {
    final p = intervalPlan(workSeconds: 30, restSeconds: 15, rounds: 2, prep: 5);
    expect(positionAt(p, 2).phase.kind, PhaseKind.prep);
    expect(positionAt(p, 6).phase.kind, PhaseKind.work);
    expect(positionAt(p, 36).phase.kind, PhaseKind.rest);
    expect(positionAt(p, 36).remaining, closeTo(14, 0.001));
    expect(positionAt(p, 1000).finished, isTrue);
  });

  test('cues: starts, 3-2-1 and finish', () {
    final p = intervalPlan(workSeconds: 10, restSeconds: 5, rounds: 2, prep: 0);
    final first = cuesBetween(p, -1, 0);
    expect(first.single.kind, CueKind.startWork);
    final ticks = cuesBetween(p, 6.5, 8.5);
    expect(ticks.map((c) => c.count), [3, 2]);
    final rest = cuesBetween(p, 9.5, 10.5);
    expect(rest.single.kind, CueKind.startRest);
    final end = cuesBetween(p, 24, 26);
    expect(end.last.kind, CueKind.finish);
    expect(cuesBetween(p, 0.1, 0.9), isEmpty);
  });

  test('for time counts up and has no finish cue', () {
    final p = forTimePlan(capMinutes: 12, prep: 0);
    expect(p.countUp, isTrue);
    expect(p.totalSeconds, 720);
    expect(cuesBetween(p, 718, 721).where((c) => c.kind == CueKind.finish), isEmpty);
  });

  test('work time skips get-ready', () {
    final p = amrapPlan(5);
    expect(workElapsed(p, 70), 60);
    expect(clock(61.2), '01:02');
  });
}
