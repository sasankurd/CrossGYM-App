import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';
import 'package:flutter/services.dart';

import '../../core/exercise_art.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/format.dart';
import '../../data/block.dart';
import '../../data/interval_timer.dart';
import '../../data/models.dart';
import '../timers/interval_timer_screen.dart';

/// Run one plan day: edit reps and weight per set, tick sets off, and get a
/// rest countdown after each set. A clock shows the total workout time.
class WorkoutSessionScreen extends StatefulWidget {
  const WorkoutSessionScreen({super.key, required this.dayIndex});

  final int dayIndex;

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  static const _restChoices = [30, 45, 60, 90, 120, 180];

  late final AppState _state;
  late final WorkoutSession _session;
  bool _ready = false;
  bool _paused = false;
  Timer? _ticker;
  DateTime _lastTick = DateTime.now();
  double _acc = 0;
  DateTime? _restEnd;
  bool _restBuzzed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _state = AppScope.of(context);
    final day = _state.activeProgram.days[widget.dayIndex];
    final existing = _state.session;
    if (existing != null &&
        existing.dayId == day.id &&
        existing.programId == _state.activeProgram.id) {
      // A saved workout: it opens paused until the person resumes it.
      _session = existing;
      _paused = true;
    } else {
      // A new workout starts straight away.
      _session = _state.startSession(widget.dayIndex);
      _resume();
    }
    _acc = _session.elapsed.toDouble();
  }

  void _resume() {
    _paused = false;
    _session.active = true;
    _lastTick = DateTime.now();
    _acc = _session.elapsed.toDouble();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _pause() {
    _ticker?.cancel();
    _ticker = null;
    _session.active = false;
    _paused = true;
    _state.saveSession();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    if (_ready && _state.session == _session) {
      // Leaving the screen pauses the workout; it stays saved.
      _session.active = false;
      _state.saveSession();
    }
    super.dispose();
  }

  void _tick() {
    if (!mounted) return;
    final now = DateTime.now();
    _acc += now.difference(_lastTick).inMilliseconds / 1000;
    _lastTick = now;
    final end = _restEnd;
    setState(() {
      _session.elapsed = _acc.floor();
      if (end != null && !_restBuzzed && !end.isAfter(now)) {
        _restBuzzed = true;
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
      }
    });
    _state.saveSession();
  }

  int get _elapsed => _session.elapsed;

  /// Whole seconds of rest left, rounded up. Zero when over or not resting.
  int get _restLeft {
    final end = _restEnd;
    if (end == null) return 0;
    final ms = end.difference(DateTime.now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  void _startRest(int seconds) {
    _restEnd = DateTime.now().add(Duration(seconds: seconds));
    _restBuzzed = false;
  }

  void _toggleSet(String key, int restSeconds) {
    setState(() {
      if (_session.doneSets.remove(key)) {
        _state.saveSession();
        return;
      }
      _session.doneSets.add(key);
      _startRest(restSeconds);
      _state.saveSession();
    });
  }

  int _totalSets(List<PlannedExercise> items) =>
      items.where((p) => !p.isWod).fold(0, (n, p) => n + p.sets.length);

  Future<void> _discard() async {
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard this workout?'),
        content: const Text('Your time and ticked sets will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (ok == true) {
      _ticker?.cancel();
      _state.endSession();
      nav.pop();
    }
  }

  void _finish(AppState state, List<PlannedExercise> items) {
    final messenger = ScaffoldMessenger.of(context);
    final seconds = _session.elapsed;
    var sets = 0;
    var volume = 0.0;
    final logged = <LoggedExercise>[];
    for (final p in items) {
      if (p.isWod) continue;
      final done = <(int, double)>[];
      for (var i = 0; i < p.sets.length; i++) {
        if (_session.doneSets.contains('${p.id}:$i')) {
          sets++;
          volume += p.sets[i].reps * p.sets[i].kg;
          done.add((p.sets[i].reps, p.sets[i].kg));
        }
      }
      if (done.isNotEmpty) {
        logged.add(
            LoggedExercise(p.exercise.slug, p.title ?? p.exercise.name, done));
      }
    }
    _ticker?.cancel();
    final type = state.completeDay(widget.dayIndex,
        durationSec: seconds, exercises: logged);
    state.endSession();
    Navigator.of(context).pop();
    if (type == null) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(
          'Workout logged: ${formatDuration(seconds)}, $sets sets'
          '${volume.round() > 0 ? ', ${volume.round()} kg lifted' : ''}',
        ),
        action: SnackBarAction(label: 'Undo', onPressed: state.undoCompleteDay),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final days = state.activeProgram.days;
    if (widget.dayIndex >= days.length) {
      return const Scaffold(body: Center(child: Text('This day was removed.')));
    }
    final day = days[widget.dayIndex];
    final items = day.items;
    final rest = state.restSeconds;
    final text = Theme.of(context).textTheme;
    final restLeft = _restLeft;
    final resting = _restEnd != null;
    final total = _totalSets(items);
    final progress = _session.doneSets.length + _session.doneWod.length;

    return Stack(
      children: [        Scaffold(
        appBar: AppBar(
          title: Text(day.name),
          actions: [
            IconButton(
              tooltip: tr(context, 'Pause workout'),
              onPressed: () => setState(_pause),
              icon: const Icon(Icons.pause_circle_outline),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Semantics(
                  label: 'Workout time ${formatDuration(_elapsed)}',
                  child: Text(formatDuration(_elapsed),
                      style: mono(size: 18, weight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  NeoCard(
                    radius: 20,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('Rest between sets',
                                  style: text.titleMedium),
                            ),
                            IconButton.outlined(
                              tooltip: tr(context, 'Less rest'),
                              onPressed: () =>
                                  state.setRestSeconds(rest - 15),
                              icon: const Icon(Icons.remove),
                            ),
                            SizedBox(
                              width: 64,
                              child: Text(formatDuration(rest),
                                  textAlign: TextAlign.center,
                                  style: mono(size: 16, weight: FontWeight.w700)),
                            ),
                            IconButton.outlined(
                              tooltip: tr(context, 'More rest'),
                              onPressed: () =>
                                  state.setRestSeconds(rest + 15),
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final s in _restChoices)
                              ChoiceChip(
                                label: Text('${s}s'),
                                selected: rest == s,
                                onSelected: (_) => state.setRestSeconds(s),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final p in items) ...[
                    _ExerciseBlock(
                      planned: p,
                      done: _session.doneSets,
                      wodDone: _session.doneWod.contains(p.id),
                      onToggleSet: (key) => _toggleSet(key, rest),
                      onToggleWod: () => setState(() {
                        if (!_session.doneWod.remove(p.id)) {
                          _session.doneWod.add(p.id);
                        }
                        _state.saveSession();
                      }),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            if (resting)
              _RestBar(
                left: restLeft,
                onAdd: () => setState(() => _restEnd =
                    (_restEnd ?? DateTime.now()).add(const Duration(seconds: 15))),
                onSkip: () => setState(() => _restEnd = null),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _finish(state, items),
                    icon: const Icon(Icons.flag),
                    label: Text('Finish workout  ($progress/'
                        '${total + items.where((p) => p.isWod).length} done)'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
        if (_paused)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.78),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: NeoCard(
                    radius: 24,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.pause_circle_outline,
                            size: 44, color: AppColors.gray300),
                        const SizedBox(height: 8),
                        Text('Workout paused', style: text.titleLarge),
                        const SizedBox(height: 4),
                        Text(formatDuration(_elapsed),
                            style: mono(size: 30, weight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                          'The clock is stopped until you resume.',
                          textAlign: TextAlign.center,
                          style: text.bodySmall
                              ?.copyWith(color: AppColors.gray400),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => setState(_resume),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Resume workout'),
                        ),
                        TextButton(
                          onPressed: _discard,
                          child: const Text('Discard workout'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RestBar extends StatelessWidget {
  const _RestBar({required this.left, required this.onAdd, required this.onSkip});

  final int left;
  final VoidCallback onAdd;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final over = left <= 0;
    final color = over ? AppColors.emerald : Theme.of(context).colorScheme.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.container,
        border: Border(top: BorderSide(color: color.withValues(alpha: 0.6))),
      ),
      child: Row(
        children: [
          Icon(over ? Icons.check_circle : Icons.timer_outlined, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                over ? 'Rest over. Next set.' : 'Rest  ${formatDuration(left)}',
                style: mono(size: 18, weight: FontWeight.w700, color: color),
              ),
            ),
          ),
          if (!over)
            TextButton(onPressed: onAdd, child: const Text('+15s')),
          TextButton(onPressed: onSkip, child: Text(over ? 'Dismiss' : 'Skip')),
        ],
      ),
    );
  }
}

class _ExerciseBlock extends StatelessWidget {
  const _ExerciseBlock({
    required this.planned,
    required this.done,
    required this.wodDone,
    required this.onToggleSet,
    required this.onToggleWod,
  });

  final PlannedExercise planned;
  final Set<String> done;
  final bool wodDone;
  final ValueChanged<String> onToggleSet;
  final VoidCallback onToggleWod;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final e = planned.exercise;
    return NeoCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExerciseArt(slug: e.slug, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Text(planned.title ?? e.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium),
              ),
              if (planned.isWod)
                Checkbox(value: wodDone, onChanged: (_) => onToggleWod()),
            ],
          ),
          const SizedBox(height: 8),
          if (planned.isWod)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(planned.note!,
                    style: text.bodyMedium?.copyWith(height: 1.5)),
                if (planned.blockMode != null)
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => IntervalTimerScreen(
                                initialMode:
                                    planned.blockMode == BlockMode.emom.name
                                        ? TimerMode.emom
                                        : TimerMode.amrap,
                                initialMinutes: planned.blockMinutes))),
                    icon: const Icon(Icons.timer_outlined, size: 18),
                    label: const Text('Start timer'),
                  ),
              ],
            )
          else ...[
            for (var i = 0; i < planned.sets.length; i++)
              _SessionSet(
                index: i,
                set: planned.sets[i],
                done: done.contains('${planned.id}:$i'),
                onToggle: () => onToggleSet('${planned.id}:$i'),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => state.addSet(planned),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add set'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SessionSet extends StatelessWidget {
  const _SessionSet({
    required this.index,
    required this.set,
    required this.done,
    required this.onToggle,
  });

  final int index;
  final SetEntry set;
  final bool done;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final kg = set.kg == set.kg.roundToDouble()
        ? set.kg.toStringAsFixed(0)
        : set.kg.toStringAsFixed(1);
    return Opacity(
      opacity: done ? 0.55 : 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Text('${index + 1}',
                  style: mono(size: 12, color: AppColors.gray400)),
            ),
            Expanded(
              child: _Step(
                label: 'reps',
                value: '${set.reps}',
                onMinus: () => state.adjustReps(set, -1),
                onPlus: () => state.adjustReps(set, 1),
              ),
            ),
            Expanded(
              child: _Step(
                label: 'kg',
                value: kg,
                onMinus: () => state.adjustKg(set, -2.5),
                onPlus: () => state.adjustKg(set, 2.5),
              ),
            ),
            IconButton(
              tooltip: tr(context, done ? 'Set ${index + 1} done' : 'Mark set ${index + 1} done'),
              onPressed: onToggle,
              icon: Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                color: done ? AppColors.emerald : AppColors.gray400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: tr(context, 'Less $label'),
            visualDensity: VisualDensity.compact,
            onPressed: onMinus,
            icon: const Icon(Icons.remove, size: 18),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value, style: mono(size: 15, weight: FontWeight.w700)),
              Text(label,
                  style: const TextStyle(fontSize: 11, color: AppColors.gray400)),
            ],
          ),
          IconButton(
            tooltip: tr(context, 'More $label'),
            visualDensity: VisualDensity.compact,
            onPressed: onPlus,
            icon: const Icon(Icons.add, size: 18),
          ),
        ],
      );
}
