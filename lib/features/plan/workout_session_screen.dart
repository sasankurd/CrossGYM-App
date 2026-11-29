import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/exercise_art.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/format.dart';
import '../../data/models.dart';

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

  final _started = DateTime.now();
  final Set<SetEntry> _done = {};
  final Set<int> _doneWod = {};
  Timer? _ticker;
  int _elapsed = 0;
  DateTime? _restEnd;
  bool _restBuzzed = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _tick() {
    if (!mounted) return;
    final end = _restEnd;
    setState(() {
      _elapsed = DateTime.now().difference(_started).inSeconds;
      if (end != null && !_restBuzzed && !end.isAfter(DateTime.now())) {
        _restBuzzed = true;
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
      }
    });
  }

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

  void _toggleSet(SetEntry s, int restSeconds) {
    setState(() {
      if (_done.remove(s)) return;
      _done.add(s);
      _startRest(restSeconds);
    });
  }

  int _totalSets(List<PlannedExercise> items) =>
      items.where((p) => !p.isWod).fold(0, (n, p) => n + p.sets.length);

  Future<bool> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave this workout?'),
        content: const Text('Your ticked sets will not be logged.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep going'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  void _finish(AppState state) {
    final messenger = ScaffoldMessenger.of(context);
    final sets = _done.length;
    final volume =
        _done.fold<double>(0, (v, s) => v + s.reps * s.kg).round();
    final seconds = DateTime.now().difference(_started).inSeconds;
    final type = state.completeDay(widget.dayIndex, durationSec: seconds);
    Navigator.of(context).pop();
    if (type == null) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(
          'Workout logged: ${formatDuration(seconds)}, $sets sets'
          '${volume > 0 ? ', $volume kg lifted' : ''}',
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
    final progress = _done.length + _doneWod.length;

    return PopScope(
      canPop: progress == 0,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmLeave()) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(day.name),
          actions: [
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
                              tooltip: 'Less rest',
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
                              tooltip: 'More rest',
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
                      done: _done,
                      wodDone: _doneWod.contains(p.id),
                      onToggleSet: (s) => _toggleSet(s, rest),
                      onToggleWod: () => setState(() {
                        if (!_doneWod.remove(p.id)) _doneWod.add(p.id);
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
                    onPressed: () => _finish(state),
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
  final Set<SetEntry> done;
  final bool wodDone;
  final ValueChanged<SetEntry> onToggleSet;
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
            Text(planned.note!, style: text.bodyMedium?.copyWith(height: 1.5))
          else ...[
            for (var i = 0; i < planned.sets.length; i++)
              _SessionSet(
                index: i,
                set: planned.sets[i],
                done: done.contains(planned.sets[i]),
                onToggle: () => onToggleSet(planned.sets[i]),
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
              tooltip: done ? 'Set ${index + 1} done' : 'Mark set ${index + 1} done',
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
            tooltip: 'Less $label',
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
            tooltip: 'More $label',
            visualDensity: VisualDensity.compact,
            onPressed: onPlus,
            icon: const Icon(Icons.add, size: 18),
          ),
        ],
      );
}
