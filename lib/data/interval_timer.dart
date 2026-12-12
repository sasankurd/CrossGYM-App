/// Workout timers: AMRAP, EMOM, Tabata, custom intervals and For time.
/// Pure logic (no clock, no sound) so it can be tested; the screen feeds it
/// the elapsed seconds and plays the cues it returns.
library;

enum TimerMode {
  amrap('AMRAP', 'As many rounds as possible before the clock ends.'),
  emom('EMOM', 'Every minute on the minute: start a new round each minute.'),
  e2mom('E2MOM', 'Every 2 minutes: start a new round every 2 minutes.'),
  tabata('Tabata', '8 rounds of 20 seconds work and 10 seconds rest.'),
  intervals('Intervals', 'Your own work and rest times and number of rounds.'),
  forTime('For time', 'Stopwatch counting up, with an optional time cap.');

  const TimerMode(this.label, this.description);
  final String label;
  final String description;
}

enum PhaseKind { prep, work, rest }

class TimerPhase {
  const TimerPhase(this.kind, this.label, this.seconds,
      {this.round = 0, this.rounds = 0});

  final PhaseKind kind;
  final String label;
  final int seconds;

  /// 1-based round number and the total, or 0 when rounds do not apply.
  final int round;
  final int rounds;
}

class TimerPlan {
  TimerPlan(this.mode, this.name, this.phases, {this.countUp = false})
      : totalSeconds = phases.fold(0, (a, p) => a + p.seconds);

  final TimerMode mode;
  final String name;
  final List<TimerPhase> phases;

  /// For time: show elapsed time rising instead of time left.
  final bool countUp;
  final int totalSeconds;
}

const int kPrepSeconds = 10;

List<TimerPhase> _prep(int prep) => [
      if (prep > 0) TimerPhase(PhaseKind.prep, 'Get ready', prep),
    ];

TimerPlan amrapPlan(int minutes, {int prep = kPrepSeconds}) => TimerPlan(
      TimerMode.amrap,
      'AMRAP $minutes min',
      [..._prep(prep), TimerPhase(PhaseKind.work, 'Work', minutes * 60)],
    );

TimerPlan emomPlan(int minutes, {int everySeconds = 60, int prep = kPrepSeconds}) {
  final rounds = (minutes * 60 / everySeconds).floor().clamp(1, 999);
  final every = everySeconds == 60 ? 'EMOM' : 'E${everySeconds ~/ 60}MOM';
  return TimerPlan(
    everySeconds == 60 ? TimerMode.emom : TimerMode.e2mom,
    '$every $minutes min',
    [
      ..._prep(prep),
      for (var i = 1; i <= rounds; i++)
        TimerPhase(PhaseKind.work, everySeconds == 60 ? 'Minute $i' : 'Round $i',
            everySeconds,
            round: i, rounds: rounds),
    ],
  );
}

TimerPlan intervalPlan({
  required int workSeconds,
  required int restSeconds,
  required int rounds,
  TimerMode mode = TimerMode.intervals,
  String? name,
  int prep = kPrepSeconds,
}) =>
    TimerPlan(
      mode,
      name ?? '$rounds x ${workSeconds}s on / ${restSeconds}s off',
      [
        ..._prep(prep),
        for (var i = 1; i <= rounds; i++) ...[
          TimerPhase(PhaseKind.work, 'Work', workSeconds,
              round: i, rounds: rounds),
          // No rest after the last round.
          if (restSeconds > 0 && i < rounds)
            TimerPhase(PhaseKind.rest, 'Rest', restSeconds,
                round: i, rounds: rounds),
        ],
      ],
    );

TimerPlan tabataPlan({int rounds = 8, int work = 20, int rest = 10}) =>
    intervalPlan(
      workSeconds: work,
      restSeconds: rest,
      rounds: rounds,
      mode: TimerMode.tabata,
      name: 'Tabata $rounds x ${work}s/${rest}s',
    );

/// Stopwatch with a cap. A cap of 0 means no cap (runs up to 3 hours).
TimerPlan forTimePlan({int capMinutes = 0, int prep = kPrepSeconds}) {
  final cap = capMinutes <= 0 ? 3 * 3600 : capMinutes * 60;
  return TimerPlan(
    TimerMode.forTime,
    capMinutes <= 0 ? 'For time' : 'For time, cap $capMinutes min',
    [..._prep(prep), TimerPhase(PhaseKind.work, 'Go', cap)],
    countUp: true,
  );
}

/// Where the clock is.
class TimerPosition {
  const TimerPosition({
    required this.index,
    required this.phase,
    required this.remaining,
    required this.inPhase,
    required this.finished,
  });

  final int index;
  final TimerPhase phase;

  /// Seconds left in the current phase.
  final double remaining;

  /// Seconds spent in the current phase.
  final double inPhase;
  final bool finished;
}

/// Position after [elapsed] seconds of running.
TimerPosition positionAt(TimerPlan plan, double elapsed) {
  var start = 0.0;
  for (var i = 0; i < plan.phases.length; i++) {
    final p = plan.phases[i];
    final end = start + p.seconds;
    if (elapsed < end) {
      return TimerPosition(
        index: i,
        phase: p,
        remaining: end - elapsed,
        inPhase: elapsed - start,
        finished: false,
      );
    }
    start = end;
  }
  return TimerPosition(
    index: plan.phases.length - 1,
    phase: plan.phases.last,
    remaining: 0,
    inPhase: plan.phases.last.seconds.toDouble(),
    finished: true,
  );
}

/// Seconds of work (not counting get-ready) done after [elapsed].
double workElapsed(TimerPlan plan, double elapsed) {
  var start = 0.0;
  var done = 0.0;
  for (final p in plan.phases) {
    final end = start + p.seconds;
    if (p.kind != PhaseKind.prep) {
      done += (elapsed.clamp(start, end) - start);
    }
    start = end;
  }
  return done;
}

enum CueKind { countdown, startPrep, startWork, startRest, finish }

class Cue {
  const Cue(this.kind, {this.count = 0, this.phase});

  final CueKind kind;

  /// For countdown: 3, 2 or 1.
  final int count;
  final TimerPhase? phase;

  @override
  String toString() => 'Cue($kind, $count)';
}

/// Sounds due between [from] and [to] seconds of elapsed time. Pass
/// `from < 0` for the very first call so the opening cue plays.
List<Cue> cuesBetween(TimerPlan plan, double from, double to) {
  final out = <Cue>[];
  var start = 0.0;
  for (var i = 0; i < plan.phases.length; i++) {
    final p = plan.phases[i];
    final end = start + p.seconds;
    if (from < start && to >= start) {
      out.add(Cue(
        switch (p.kind) {
          PhaseKind.prep => CueKind.startPrep,
          PhaseKind.work => CueKind.startWork,
          PhaseKind.rest => CueKind.startRest,
        },
        phase: p,
      ));
    }
    // Count down the last 3 seconds of short phases and of get-ready.
    if (!plan.countUp || p.kind == PhaseKind.prep) {
      for (var k = 3; k >= 1; k--) {
        final t = end - k;
        if (p.seconds > k && from < t && to >= t) {
          out.add(Cue(CueKind.countdown, count: k, phase: p));
        }
      }
    }
    start = end;
  }
  if (from < start && to >= start && !plan.countUp) {
    out.add(const Cue(CueKind.finish));
  }
  return out;
}

String clock(double seconds) {
  final s = seconds.ceil().clamp(0, 359999);
  final m = s ~/ 60;
  final r = s % 60;
  return '${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}';
}
