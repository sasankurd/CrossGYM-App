import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../data/interval_timer.dart';
import '../timers/interval_timer_screen.dart';
import 'package:flutter/services.dart';

import '../../core/exercise_art.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/wod.dart';
import '../records/records_widgets.dart';

/// Pick equipment and a format, then get a CrossFit workout (WOD).
class WodGeneratorScreen extends StatefulWidget {
  const WodGeneratorScreen({super.key, this.initialDay = 0});

  final int initialDay;

  @override
  State<WodGeneratorScreen> createState() => _WodGeneratorScreenState();
}

class _WodGeneratorScreenState extends State<WodGeneratorScreen> {
  static const _durations = [8, 10, 12, 15, 20, 30];

  WodType _type = WodType.amrap;
  WodLevel _level = WodLevel.intermediate;
  int _minutes = 15;
  final Set<Equipment> _equipment = {};
  Wod? _wod;
  late int _day = widget.initialDay;

  void _generate() => setState(() => _wod = generateWod(
        type: _type,
        equipment: _equipment,
        minutes: _minutes,
        level: _level,
      ));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final wod = _wod;
    final days = AppScope.of(context).activeProgram.days;
    if (_day >= days.length) _day = 0;
    return Scaffold(
      appBar: AppBar(title: const Text('WOD generator')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
          const SafetyNote('Warm up first and scale to your level. Stop if you '
              'feel pain, dizziness or unwell.'),
          const SizedBox(height: 14),
              const SectionLabel('Format'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in WodType.values)
                  FilterChipButton(
                    label: t.label,
                    selected: _type == t,
                    onTap: () => setState(() => _type = t),
                  ),
              ]),
              const SizedBox(height: 6),
              Text(_type.description,
                  style: text.bodySmall?.copyWith(color: AppColors.gray400)),
              const SizedBox(height: 16),
              const SectionLabel('Time'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in _durations)
                  FilterChipButton(
                    label: '$m min',
                    selected: _minutes == m,
                    onTap: () => setState(() => _minutes = m),
                  ),
              ]),
              const SizedBox(height: 16),
              const SectionLabel('Level'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final l in WodLevel.values)
                  FilterChipButton(
                    label: l.label,
                    selected: _level == l,
                    onTap: () => setState(() => _level = l),
                  ),
              ]),
              const SizedBox(height: 16),
              const SectionLabel('Equipment you have'),
              const SizedBox(height: 4),
              Text('Bodyweight moves are always included.',
                  style: text.bodySmall?.copyWith(color: AppColors.gray400)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in Equipment.values)
                  FilterChipButton(
                    label: e.label,
                    selected: _equipment.contains(e),
                    onTap: () => setState(() => _equipment.contains(e)
                        ? _equipment.remove(e)
                        : _equipment.add(e)),
                  ),
              ]),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _generate,
                icon: const Icon(Icons.bolt),
                label: Text(wod == null ? 'Generate WOD' : 'New WOD'),
              ),
              if (wod != null) ...[
                const SizedBox(height: 20),
                _WodCard(wod: wod),
                const SizedBox(height: 16),
                const SectionLabel('Add to day'),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var i = 0; i < days.length; i++)
                    FilterChipButton(
                      label: days[i].name,
                      selected: _day == i,
                      onTap: () => setState(() => _day = i),
                    ),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        AppScope.of(context).addWodToPlan(_day, wod);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('Added to ${days[_day].name}')));
                      },
                      child: Text('Add to ${days[_day].name}'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: wod.toText()));
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Workout copied')));
                    },
                    child: const Text('Copy text'),
                  ),
                ]),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => IntervalTimerScreen(
                              initialMode: switch (wod.type) {
                                WodType.amrap => TimerMode.amrap,
                                WodType.emom => TimerMode.emom,
                                WodType.tabata => TimerMode.tabata,
                                _ => TimerMode.forTime,
                              },
                              initialMinutes: wod.minutes))),
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Start timer for this WOD'),
                ),
                const SizedBox(height: 12),
                Text(
                  'Weights are common starting points, not advice for your '
                  'body. Pick loads you can move with good form.',
                  style: text.bodySmall?.copyWith(color: AppColors.gray400),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WodCard extends StatelessWidget {
  const _WodCard({required this.wod});

  final Wod wod;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return NeoCard(
      radius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Pill(wod.type.label),
          const SizedBox(height: 8),
          Text(wod.format, style: text.titleLarge),
          const SizedBox(height: 12),
          for (final i in wod.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                if (i.move.slug != null)
                  ExerciseArt(slug: i.move.slug!, size: 56)
                else
                  const SizedBox(width: 56, height: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i.quantity} ${i.move.name}',
                          style: text.titleMedium),
                      if (i.when != null || i.load != null)
                        Text(
                          [if (i.when != null) i.when!, if (i.load != null) i.load!]
                              .join(' - '),
                          style: text.bodySmall
                              ?.copyWith(color: AppColors.gray400),
                        ),
                    ],
                  ),
                ),
              ]),
            ),
          Text(wod.scoring,
              style: text.bodySmall?.copyWith(color: AppColors.gray300)),
        ],
      ),
    );
  }
}
