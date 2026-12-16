import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/exercise_art.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../watch/heart_widgets.dart';
import 'exercise_picker.dart';
import 'program_picker.dart';
import '../../data/format.dart';
import 'share_plan_sheet.dart';
import '../timers/interval_timer_screen.dart';
import 'pain_sheet.dart';
import 'block_builder_sheet.dart';
import '../../data/block.dart';
import '../../data/interval_timer.dart';
import '../../data/injury.dart';
import 'wod_screen.dart';
import 'workout_session_screen.dart';

class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  int _day = 0;
  bool _showExercises = false;
  String _programId = '';
  int _lastNext = -1;

  /// Opens the workout screen. A workout already in progress on another day
  /// has to be resumed or discarded first.
  Future<void> _start(AppState state) async {
    final other = state.sessionDayIndex;
    final navigator = Navigator.of(context);
    if (other != null && other != _day) {
      final otherName = state.activeProgram.days[other].name;
      final choice = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('A workout is in progress'),
          content: Text('$otherName is paused. Resume it, or discard it '
              'and start ${state.activeProgram.days[_day].name}.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('discard'),
              child: const Text('Discard and start'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop('resume'),
              child: Text('Resume $otherName'),
            ),
          ],
        ),
      );
      if (choice == null) return;
      if (choice == 'resume') {
        setState(() => _day = other);
        await navigator.push(MaterialPageRoute<void>(
            builder: (_) => WorkoutSessionScreen(dayIndex: other)));
        if (mounted) setState(() {});
        return;
      }
      state.endSession();
    } else if (state.session != null && other == null) {
      // The saved workout belongs to a program or day that is gone.
      state.endSession();
    }
    await navigator.push(MaterialPageRoute<void>(
        builder: (_) => WorkoutSessionScreen(dayIndex: _day)));
    // The workout may have been paused or finished: refresh the button.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final program = state.activeProgram;
    // Follow "up next" when it changes (after Complete, or from quick launch).
    if (program.id != _programId || program.nextDay != _lastNext) {
      _programId = program.id;
      _lastNext = program.nextDay;
      _day = program.nextDay;
    }
    if (_day >= program.days.length) _day = program.days.length - 1;
    final day = program.days[_day];
    final items = state.planFor(_day);

    return ListView(
      padding: EdgeInsets.fromLTRB(16, contentTop(context), 16, 24),
      children: [
        const TabHeader(
          kicker: 'PROGRAMS AND TRAINING DAYS',
          title: 'Training studio',
          trailing: [HeartRatePill()],
        ),
        Text(
          'Tap the star on an exercise to open and edit its sets.',
          style: text.bodySmall?.copyWith(color: AppColors.gray400),
        ),
        const SizedBox(height: 16),
        NeoCard(
          accent: true,
          radius: 20,
          padding: const EdgeInsets.all(16),
          onTap: () => showProgramPicker(context),
          child: Row(
            children: [
              Icon(Icons.layers_outlined,
                  color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('Active program'),
                    const SizedBox(height: 2),
                    Text(
                      state.activeProgram.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    Text(
                      '${state.activeProgram.exerciseCount} exercises - '
                      '${state.activeProgram.trainingDays} days',
                      style: mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: AppColors.gray400,
                      ),
                    ),
                  ],
                ),
              ),
              const Pill('CHANGE', icon: Icons.swap_horiz),
              IconButton(
                tooltip: tr(context, 'Share this program'),
                onPressed: () => shareProgram(context, state.activeProgram),
                icon: const Icon(Icons.ios_share, color: AppColors.gray300),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        NeoCard(
          radius: 20,
          padding: const EdgeInsets.all(16),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => WodGeneratorScreen(initialDay: _day))),
          child: Row(
            children: [
              const Icon(Icons.bolt, color: AppColors.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('WOD generator', style: text.titleMedium),
                    Text(
                      'Pick your equipment and a format (AMRAP, EMOM and more) '
                      'and get a CrossFit workout.',
                      style: text.bodySmall?.copyWith(color: AppColors.gray400),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.gray400),
            ],
          ),
        ),
        const SizedBox(height: 12),
        NeoCard(
          radius: 20,
          padding: const EdgeInsets.all(16),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const IntervalTimerScreen())),
          child: Row(
            children: [
              const Icon(Icons.timer_outlined, color: AppColors.cyan),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Workout timers', style: text.titleMedium),
                    Text(
                      'AMRAP, EMOM, Tabata, intervals and For time, with beeps '
                      'and voice.',
                      style: text.bodySmall?.copyWith(color: AppColors.gray400),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.gray400),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _LastWeekCard(logs: state.lastWeekLogs),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < program.days.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: SizedBox(
                    width: 92,
                    child: _DayChip(
                      label: program.days[i].name,
                      count: program.days[i].items.length,
                      selected: i == _day,
                      upNext: i == program.nextDay,
                      onTap: () => setState(() {
                        _day = i;
                        _showExercises = false;
                      }),
                    ),
                  ),
                ),
              SizedBox(
                width: 56,
                child: _DayChip(
                  label: 'ADD',
                  count: -1,
                  selected: false,
                  upNext: false,
                  onTap: () => setState(() {
                    _day = state.addDay();
                    _showExercises = false;
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _DayHeader(dayIndex: _day, day: day, isNext: _day == program.nextDay),
        const SizedBox(height: 8),
        _PainBar(dayIndex: _day),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: items.isEmpty ? null : () => _start(state),
          icon: const Icon(Icons.play_arrow),
          label: Text(
            state.sessionDayIndex == _day
                ? 'Resume workout (${formatDuration(state.session!.elapsed)})'
                : 'Start workout',
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => showExercisePicker(
                  context,
                  onPick: (e) {
                    state.addToPlan(_day, e);
                    setState(() => _showExercises = true);
                  },
                ),
                icon: const Icon(Icons.add),
                label: const Text('Add exercise'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: tr(context, 'Group exercises into an AMRAP or EMOM'),
              onPressed: () async {
                await showBlockBuilder(context, _day);
                if (mounted) setState(() => _showExercises = true);
              },
              icon: const Icon(Icons.view_agenda_outlined),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.emerald,
                  side: BorderSide(
                    color: items.isEmpty
                        ? AppColors.hairline
                        : AppColors.emerald.withValues(alpha: 0.5),
                  ),
                ),
                onPressed: items.isEmpty
                    ? null
                    : () {
                        final type = state.completeDay(_day);
                        if (type != null) {
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: Text('${type.label} session logged'),
                                action: SnackBarAction(
                                  label: 'Undo',
                                  onPressed: state.undoCompleteDay,
                                ),
                              ),
                            );
                        }
                      },
                icon: const Icon(Icons.check),
                label: const Text('Complete'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          NeoCard(
            radius: 20,
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.event_available, color: AppColors.gray400),
                const SizedBox(height: 8),
                Text(
                  'Nothing planned for ${day.name}',
                  style: text.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Add an exercise to start building this day.',
                  style: text.bodySmall?.copyWith(color: AppColors.gray400),
                ),
              ],
            ),
          )
        else ...[
          OutlinedButton.icon(
            onPressed: () => setState(() => _showExercises = !_showExercises),
            icon: Icon(_showExercises ? Icons.expand_less : Icons.expand_more),
            label: Text(_showExercises
                ? 'Hide exercises'
                : 'Show exercises (${items.length})'),
          ),
          const SizedBox(height: 10),
          if (_showExercises)
            for (final p in items) ...[
              _PlannedCard(day: _day, planned: p),
              const SizedBox(height: 10),
            ],
        ],
      ],
    );
  }
}

/// Shows flagged sore spots and opens the swap tool.
class _PainBar extends StatelessWidget {
  const _PainBar({required this.dayIndex});

  final int dayIndex;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final flags = state.painFlags;
    final hits = suggestSwaps(state.planFor(dayIndex), state.painAreas).length;
    return NeoCard(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      onTap: () => showPainSheet(context, dayIndex),
      child: Row(children: [
        Icon(Icons.healing,
            size: 20, color: flags.isEmpty ? AppColors.gray400 : AppColors.amber),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            flags.isEmpty
                ? 'Sore or injured? Flag it and swap exercises'
                : '${flags.map((f) => f.label).join(', ')}'
                    '${hits == 0 ? '' : ' - $hits exercise${hits == 1 ? '' : 's'} to swap'}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: flags.isEmpty ? AppColors.gray300 : AppColors.amber),
          ),
        ),
        const Icon(Icons.chevron_right, color: AppColors.gray400),
      ]),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.upNext,
    required this.onTap,
  });

  final String label;

  /// Number of exercises, or -1 to show a plus sign.
  final int count;
  final bool selected;
  final bool upNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      selected: selected,
      label: count < 0
          ? 'Add a day'
          : '$label, $count exercises${upNext ? ', up next' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? primary.withValues(alpha: 0.14) : AppColors.glassFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? primary : AppColors.hairline),
          boxShadow: selected
              ? [BoxShadow(color: primary.withValues(alpha: 0.35), blurRadius: 12)]
              : null,
        ),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: mono(
                size: 10,
                color: selected ? primary : AppColors.gray300,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              count < 0 ? '+' : upNext ? '$count - NEXT' : '$count',
              style: mono(
                size: 14,
                weight: FontWeight.w700,
                color: count == 0 ? AppColors.gray400 : AppColors.text,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _PlannedCard extends StatelessWidget {
  const _PlannedCard({required this.day, required this.planned});

  final int day;
  final PlannedExercise planned;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final e = planned.exercise;
    return NeoCard(
      padding: const EdgeInsets.all(12),
      selected: planned.open,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.glassFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Center(child: ExerciseArt(slug: e.slug, size: 46)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(planned.title ?? e.name, style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      planned.isWod
                          ? 'CrossFit - generated workout'
                          : '${e.type.label} - ${planned.sets.length} sets',
                      style: mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: AppColors.gray400,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: tr(context, planned.open ? 'Hide details' : 'Show details'),
                onPressed: () => state.toggleOpen(planned),
                icon: Icon(
                  planned.open ? Icons.star : Icons.star_border,
                  color: AppColors.amber,
                ),
              ),
              IconButton(
                tooltip: tr(context, 'Remove'),
                onPressed: () {
                  final index = state.planFor(day).indexOf(planned);
                  state.removeFromPlan(day, planned);
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(SnackBar(
                      content: Text('Removed ${planned.title ?? e.name}'),
                      action: SnackBarAction(
                        label: 'Undo',
                        onPressed: () =>
                            state.restoreToPlan(day, index, planned),
                      ),
                    ));
                },
                icon: const Icon(Icons.delete_outline, color: AppColors.rose),
              ),
            ],
          ),
          if (planned.open && planned.isWod) ...[
            const SizedBox(height: 10),
            const Divider(),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(planned.note!,
                  style: text.bodyMedium?.copyWith(height: 1.5)),
            ),
            if (planned.blockMode != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => IntervalTimerScreen(
                              initialMode: planned.blockMode ==
                                      BlockMode.emom.name
                                  ? TimerMode.emom
                                  : TimerMode.amrap,
                              initialMinutes: planned.blockMinutes))),
                  icon: const Icon(Icons.timer_outlined, size: 18),
                  label: const Text('Start timer'),
                ),
              ),
          ] else if (planned.open) ...[
            const SizedBox(height: 10),
            const Divider(),
            const SizedBox(height: 6),
            for (var i = 0; i < planned.sets.length; i++)
              _SetRow(planned: planned, index: i),
            const SizedBox(height: 6),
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

class _SetRow extends StatelessWidget {
  const _SetRow({required this.planned, required this.index});

  final PlannedExercise planned;
  final int index;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final set = planned.sets[index];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              '${index + 1}',
              style: mono(size: 12, color: AppColors.gray400),
            ),
          ),
          Expanded(
            child: _Stepper(
              unit: 'REPS',
              value: '${set.reps}',
              onMinus: () => state.adjustReps(set, -1),
              onPlus: () => state.adjustReps(set, 1),
            ),
          ),
          Expanded(
            child: _Stepper(
              unit: 'KG',
              value: set.kg == set.kg.roundToDouble()
                  ? set.kg.toStringAsFixed(0)
                  : set.kg.toStringAsFixed(1),
              onMinus: () => state.adjustKg(set, -2.5),
              onPlus: () => state.adjustKg(set, 2.5),
            ),
          ),
          IconButton(
            tooltip: tr(context, 'Remove set'),
            visualDensity: VisualDensity.compact,
            onPressed: planned.sets.length > 1
                ? () => state.removeSet(planned, index)
                : null,
            icon: const Icon(Icons.close, size: 16, color: AppColors.gray400),
          ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.unit,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String unit;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, VoidCallback onTap) => InkResponse(
          onTap: onTap,
          radius: 16,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 16, color: AppColors.gray300),
          ),
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        button(Icons.remove, onMinus),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: mono(size: 15, weight: FontWeight.w700)),
            Text(
              unit,
              style: mono(
                size: 8,
                weight: FontWeight.w500,
                color: AppColors.gray400,
              ),
            ),
          ],
        ),
        button(Icons.add, onPlus),
      ],
    );
  }
}

/// Name, type and "up next" controls for the selected day.
class _DayHeader extends StatelessWidget {
  const _DayHeader({
    required this.dayIndex,
    required this.day,
    required this.isNext,
  });

  final int dayIndex;
  final PlanDay day;
  final bool isNext;

  Future<void> _rename(BuildContext context) async {
    final state = AppScope.of(context);
    final controller = TextEditingController(text: day.name);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename day'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Day name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null) state.renameDay(dayIndex, name);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final canDelete = state.activeProgram.days.length > 1;
    return NeoCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(day.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge),
              ),
              if (isNext)
                const Pill('UP NEXT', color: AppColors.emerald)
              else
                TextButton(
                  onPressed: () => state.setNextDay(dayIndex),
                  child: const Text('Do this next'),
                ),
              IconButton(
                tooltip: tr(context, 'Share this day'),
                onPressed: () =>
                    sharePlanDay(context, state.activeProgram, day),
                icon: const Icon(Icons.ios_share, color: AppColors.gray300),
              ),
              IconButton(
                tooltip: tr(context, 'Rename day'),
                onPressed: () => _rename(context),
                icon: const Icon(Icons.edit_outlined, color: AppColors.gray300),
              ),
              if (canDelete)
                IconButton(
                  tooltip: tr(context, 'Delete day'),
                  onPressed: () async {
                    if (day.items.isEmpty) {
                      state.removeDay(dayIndex);
                      return;
                    }
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: Text('Delete ${day.name}?'),
                        content: Text(
                          'Its ${day.items.length} exercises will be removed.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: AppColors.rose),
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) state.removeDay(dayIndex);
                  },
                  icon: const Icon(Icons.delete_outline, color: AppColors.rose),
                ),
            ],
          ),
          const SizedBox(height: 2),
          PopupMenuButton<WorkoutType?>(
            tooltip: tr(context, 'Change type of session'),
            onSelected: (t) => state.setDayType(dayIndex, t),
            itemBuilder: (_) => [
              CheckedPopupMenuItem<WorkoutType?>(
                value: null,
                checked: day.type == null,
                child: const Text('Auto'),
              ),
              for (final t in WorkoutType.values)
                CheckedPopupMenuItem<WorkoutType?>(
                  value: t,
                  checked: day.type == t,
                  child: Text(t.label),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${day.effectiveType.label}${day.type == null ? ' (auto)' : ''}',
                    style: text.bodyMedium?.copyWith(
                        color: typeColor(context, day.effectiveType)),
                  ),
                  const Icon(Icons.arrow_drop_down,
                      size: 20, color: AppColors.gray400),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What you did in the previous calendar week.
class _LastWeekCard extends StatelessWidget {
  const _LastWeekCard({required this.logs});

  final List<WorkoutLog> logs;

  static const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final counts = <WorkoutType, int>{};
    for (final l in logs) {
      counts[l.type] = (counts[l.type] ?? 0) + 1;
    }
    return NeoCard(
      radius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Last week'),
          const SizedBox(height: 6),
          if (logs.isEmpty)
            Text('No sessions logged last week.',
                style: text.bodyMedium?.copyWith(color: AppColors.gray300))
          else ...[
            Text(
              '${logs.length} session${logs.length == 1 ? '' : 's'}',
              style: text.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final e in counts.entries)
                Pill('${e.key.label} ${e.value}',
                    color: typeColor(context, e.key)),
            ]),
            const SizedBox(height: 8),
            for (final l in logs.take(4))
              Text(
                '${_wd[l.at.weekday - 1]}: ${l.title ?? l.type.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(color: AppColors.gray300),
              ),
            if (logs.length > 4)
              Text('and ${logs.length - 4} more',
                  style: text.bodySmall?.copyWith(color: AppColors.gray400)),
          ],
        ],
      ),
    );
  }
}
