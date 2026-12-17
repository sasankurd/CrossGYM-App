import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/export/audio_cues.dart' as audio;
import '../../data/interval_timer.dart';
import '../../data/models.dart';

/// Pick a timer type and its settings, then start it.
/// [initial] opens a ready-made plan (from the WOD generator).
class IntervalTimerScreen extends StatefulWidget {
  const IntervalTimerScreen({super.key, this.initialMode, this.initialMinutes});

  final TimerMode? initialMode;
  final int? initialMinutes;

  @override
  State<IntervalTimerScreen> createState() => _IntervalTimerScreenState();
}

class _IntervalTimerScreenState extends State<IntervalTimerScreen> {
  late TimerMode _mode = widget.initialMode ?? TimerMode.amrap;
  late int _minutes = widget.initialMinutes ?? 12;
  int _capMinutes = 0;
  int _work = 40;
  int _rest = 20;
  int _rounds = 8;
  bool _sound = true;
  bool _voice = true;

  TimerPlan get _plan => switch (_mode) {
        TimerMode.amrap => amrapPlan(_minutes),
        TimerMode.emom => emomPlan(_minutes),
        TimerMode.e2mom => emomPlan(_minutes, everySeconds: 120),
        TimerMode.tabata => tabataPlan(),
        TimerMode.intervals =>
          intervalPlan(workSeconds: _work, restSeconds: _rest, rounds: _rounds),
        TimerMode.forTime => forTimePlan(capMinutes: _capMinutes),
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final plan = _plan;
    return Scaffold(
      appBar: AppBar(title: const Text('Workout timer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SafetyNote('Warm up first and scale to your level. Stop if you '
              'feel pain, dizziness or unwell.'),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in TimerMode.values)
                ChoiceChip(
                  label: Text(m.label),
                  selected: _mode == m,
                  onSelected: (_) => setState(() => _mode = m),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(_mode.description,
              style: text.bodySmall?.copyWith(color: AppColors.gray400)),
          const SizedBox(height: 16),
          NeoCard(
            child: Column(children: [
              if (_mode == TimerMode.amrap ||
                  _mode == TimerMode.emom ||
                  _mode == TimerMode.e2mom)
                _Stepper(
                  label: 'Minutes',
                  value: _minutes,
                  step: _mode == TimerMode.e2mom ? 2 : 1,
                  min: _mode == TimerMode.e2mom ? 2 : 1,
                  max: 90,
                  onChanged: (v) => setState(() => _minutes = v),
                ),
              if (_mode == TimerMode.forTime)
                _Stepper(
                  label: 'Time cap (0 = none)',
                  value: _capMinutes,
                  min: 0,
                  max: 90,
                  onChanged: (v) => setState(() => _capMinutes = v),
                ),
              if (_mode == TimerMode.intervals) ...[
                _Stepper(
                    label: 'Work (seconds)',
                    value: _work,
                    step: 5,
                    min: 5,
                    max: 600,
                    onChanged: (v) => setState(() => _work = v)),
                _Stepper(
                    label: 'Rest (seconds)',
                    value: _rest,
                    step: 5,
                    min: 0,
                    max: 600,
                    onChanged: (v) => setState(() => _rest = v)),
                _Stepper(
                    label: 'Rounds',
                    value: _rounds,
                    min: 1,
                    max: 100,
                    onChanged: (v) => setState(() => _rounds = v)),
              ],
              if (_mode == TimerMode.tabata)
                Text('8 rounds: 20 seconds work, 10 seconds rest (4 minutes).',
                    style: text.bodyMedium),
              const Divider(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Beeps'),
                subtitle: const Text('Countdown and start of each round'),
                value: _sound,
                onChanged: (v) => setState(() => _sound = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Voice'),
                subtitle: Text(audio.canSpeak
                    ? 'Says "Go", "Rest" and the minute'
                    : 'Not available in this browser'),
                value: _voice && audio.canSpeak,
                onChanged: audio.canSpeak
                    ? (v) => setState(() => _voice = v)
                    : null,
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Text(
            '${plan.name}  -  ${clock(plan.totalSeconds.toDouble())} in total'
            '${plan.phases.first.kind == PhaseKind.prep ? ' (includes $kPrepSeconds s get ready)' : ''}',
            style: text.bodySmall?.copyWith(color: AppColors.gray300),
          ),
          if (!audio.canBeep)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Sound is only available in the web app. The timer still shows '
                'the time.',
                style: text.bodySmall?.copyWith(color: AppColors.amber),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => TimerRunScreen(
                  plan: plan, sound: _sound, voice: _voice && audio.canSpeak),
            )),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start timer'),
          ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: Text(label)),
      IconButton(
        tooltip: tr(context, 'Less $label'),
        onPressed: value - step < min ? null : () => onChanged(value - step),
        icon: const Icon(Icons.remove_circle_outline),
      ),
      SizedBox(
        width: 48,
        child: Text('$value',
            textAlign: TextAlign.center,
            style: mono(size: 18, weight: FontWeight.w700)),
      ),
      IconButton(
        tooltip: tr(context, 'More $label'),
        onPressed: value + step > max ? null : () => onChanged(value + step),
        icon: const Icon(Icons.add_circle_outline),
      ),
    ]);
  }
}

/// The running timer: big clock, round counter, pause, sounds.
class TimerRunScreen extends StatefulWidget {
  const TimerRunScreen({
    super.key,
    required this.plan,
    this.sound = true,
    this.voice = false,
  });

  final TimerPlan plan;
  final bool sound;
  final bool voice;

  @override
  State<TimerRunScreen> createState() => _TimerRunScreenState();
}

class _TimerRunScreenState extends State<TimerRunScreen> {
  Timer? _ticker;
  double _elapsed = 0;
  DateTime? _last;
  bool _running = false;
  bool _done = false;
  int _rounds = 0;

  TimerPlan get _plan => widget.plan;

  @override
  void initState() {
    super.initState();
    // Starts at once: the person just tapped Start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    audio.keepAwake(false);
    super.dispose();
  }

  void _start() {
    _last = DateTime.now();
    _running = true;
    audio.keepAwake(true);
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
    _tick(initial: _elapsed == 0);
  }

  void _pause() {
    _tick();
    _ticker?.cancel();
    _running = false;
    audio.keepAwake(false);
  }

  void _tick({bool initial = false}) {
    final now = DateTime.now();
    final dt = now.difference(_last ?? now).inMilliseconds / 1000.0;
    _last = now;
    final prev = initial ? -1.0 : _elapsed;
    final next = initial ? 0.0 : _elapsed + dt;
    final cap = _plan.totalSeconds.toDouble();
    final clamped = next > cap ? cap : next;
    for (final c in cuesBetween(_plan, prev, clamped)) {
      _play(c);
    }
    var finished = false;
    if (clamped >= cap) {
      finished = true;
      _ticker?.cancel();
      _running = false;
      audio.keepAwake(false);
    }
    if (!mounted) return;
    setState(() {
      _elapsed = clamped;
      if (finished) _done = true;
    });
  }

  void _play(Cue c) {
    if (widget.sound) {
      switch (c.kind) {
        case CueKind.countdown:
          audio.beep(hz: 660, ms: 120);
        case CueKind.startPrep:
          audio.beep(hz: 520, ms: 120);
        case CueKind.startWork:
          audio.beep(hz: 1100, ms: 380, volume: 0.4);
        case CueKind.startRest:
          audio.beep(hz: 440, ms: 300);
        case CueKind.finish:
          audio.beep(hz: 880, ms: 200);
          Future<void>.delayed(
              const Duration(milliseconds: 300), () => audio.beep(hz: 880, ms: 200));
          Future<void>.delayed(const Duration(milliseconds: 600),
              () => audio.beep(hz: 1200, ms: 500, volume: 0.4));
      }
    }
    if (widget.voice) {
      switch (c.kind) {
        case CueKind.startWork:
          final p = c.phase;
          audio.speak(p != null &&
                  (p.label.startsWith('Minute') || p.label.startsWith('Round'))
              ? p.label
              : 'Go');
        case CueKind.startRest:
          audio.speak('Rest');
        case CueKind.finish:
          audio.speak('Time. Well done.');
        case CueKind.startPrep:
          audio.speak('Get ready');
        case CueKind.countdown:
          break;
      }
    }
  }

  void _reset() {
    _ticker?.cancel();
    setState(() {
      _elapsed = 0;
      _done = false;
      _rounds = 0;
      _running = false;
    });
    _start();
  }

  void _skip() {
    final pos = positionAt(_plan, _elapsed);
    if (pos.finished) return;
    final target = _elapsed + pos.remaining + 0.001;
    for (final c in cuesBetween(_plan, _elapsed, target)) {
      if (c.kind != CueKind.countdown) _play(c);
    }
    setState(() => _elapsed = target.clamp(0, _plan.totalSeconds.toDouble()));
    if (_elapsed >= _plan.totalSeconds) _tick();
  }

  void _finishEarly() {
    _ticker?.cancel();
    audio.keepAwake(false);
    setState(() {
      _running = false;
      _done = true;
    });
  }

  String get _result {
    final work = workElapsed(_plan, _elapsed);
    final time = clock(work);
    return switch (_plan.mode) {
      TimerMode.amrap =>
        '${_plan.name}: $_rounds round${_rounds == 1 ? '' : 's'}',
      TimerMode.forTime => '${_plan.name}: finished in $time',
      _ => '${_plan.name}: $time of work',
    };
  }

  void _log() {
    final state = AppScope.of(context);
    state.logWorkout(
      WorkoutType.crossfit,
      title: _result,
      durationSec: workElapsed(_plan, _elapsed).round(),
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Workout logged')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pos = positionAt(_plan, _elapsed);
    final phase = pos.phase;
    final isPrep = phase.kind == PhaseKind.prep;
    final showUp = _plan.countUp && !isPrep;
    final shown = showUp
        ? clock(workElapsed(_plan, _elapsed))
        : clock(pos.remaining);
    final color = switch (phase.kind) {
      PhaseKind.prep => AppColors.amber,
      PhaseKind.work => AppColors.volt,
      PhaseKind.rest => AppColors.cyan,
    };
    final progress = phase.seconds == 0 ? 0.0 : pos.inPhase / phase.seconds;
    final subtitle = _done
        ? 'Finished'
        : isPrep
            ? 'Get ready'
            : phase.rounds > 0
                ? '${phase.label}  -  round ${phase.round} of ${phase.rounds}'
                : phase.label;
    return Scaffold(
      appBar: AppBar(title: Text(_plan.name)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Spacer(),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(color: color)),
              const SizedBox(height: 12),
              Text(
                shown,
                style: mono(size: 88, weight: FontWeight.w700, color: color),
              ),
              if (_plan.mode != TimerMode.forTime && !_plan.countUp)
                Text(
                  'Total left ${clock(_plan.totalSeconds - _elapsed)}',
                  style: text.bodyMedium?.copyWith(color: AppColors.gray400),
                ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 10,
                  color: color,
                  backgroundColor: AppColors.container,
                ),
              ),
              if (_plan.mode == TimerMode.amrap && !_done && !isPrep) ...[
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.outlined(
                      tooltip: tr(context, 'Remove a round'),
                      onPressed:
                          _rounds == 0 ? null : () => setState(() => _rounds--),
                      icon: const Icon(Icons.remove),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(children: [
                        Text('$_rounds',
                            style: mono(size: 40, weight: FontWeight.w700)),
                        Text('rounds done',
                            style: text.bodySmall
                                ?.copyWith(color: AppColors.gray400)),
                      ]),
                    ),
                    IconButton.filled(
                      tooltip: tr(context, 'Count a round'),
                      iconSize: 32,
                      onPressed: () => setState(() => _rounds++),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ],
              const Spacer(),
              if (_done) ...[
                Text(_result,
                    textAlign: TextAlign.center, style: text.titleMedium),
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50)),
                  onPressed: _log,
                  icon: const Icon(Icons.check),
                  label: const Text('Log this workout'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50)),
                  onPressed: _reset,
                  child: const Text('Run again'),
                ),
              ] else
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54)),
                      onPressed: () => _running ? _pause() : _start(),
                      icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                      label: Text(_running ? 'Pause' : 'Resume'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: tr(context, 'Skip to next'),
                    onPressed: _skip,
                    icon: const Icon(Icons.skip_next),
                  ),
                  const SizedBox(width: 4),
                  IconButton.outlined(
                    tooltip: tr(context, 'Restart'),
                    onPressed: _reset,
                    icon: const Icon(Icons.restart_alt),
                  ),
                  const SizedBox(width: 4),
                  if (_plan.countUp)
                    IconButton.filled(
                      tooltip: tr(context, 'Finish'),
                      onPressed: _finishEarly,
                      icon: const Icon(Icons.flag),
                    )
                  else
                    IconButton.outlined(
                      tooltip: tr(context, 'End now'),
                      onPressed: _finishEarly,
                      icon: const Icon(Icons.stop),
                    ),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}
