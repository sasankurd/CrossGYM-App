import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/exercise_art.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/block.dart';
import '../../data/exercise_catalog.dart';
import '../../data/models.dart';

/// Pick several exercises and group them as an AMRAP or EMOM in [dayIndex].
Future<void> showBlockBuilder(BuildContext context, int dayIndex) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => FractionallySizedBox(
          heightFactor: 0.95, child: BlockBuilder(dayIndex: dayIndex)),
    );

class BlockBuilder extends StatefulWidget {
  const BlockBuilder({super.key, required this.dayIndex});

  final int dayIndex;

  @override
  State<BlockBuilder> createState() => _BlockBuilderState();
}

class _BlockBuilderState extends State<BlockBuilder> {
  BlockMode _mode = BlockMode.amrap;
  int _minutes = 12;
  WorkoutType? _type = WorkoutType.crossfit;
  final _search = TextEditingController();
  final List<Exercise> _picked = [];
  final Map<String, int> _reps = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(Exercise e) => setState(() {
        if (_picked.any((p) => p.slug == e.slug)) {
          _picked.removeWhere((p) => p.slug == e.slug);
        } else {
          _picked.add(e);
          _reps.putIfAbsent(e.slug, () => 10);
        }
      });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final q = _search.text.trim().toLowerCase();
    final items = [
      for (final e in (_type == null ? kAllExercises : exercisesFor(_type!)))
        if (q.isEmpty ||
            e.name.toLowerCase().contains(q) ||
            e.sub.toLowerCase().contains(q))
          e,
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, 12 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text('Build a block', style: text.titleLarge)),
            IconButton(
              tooltip: tr(context, 'Close'),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ]),
          Row(children: [
            for (final m in BlockMode.values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(m.label),
                  selected: _mode == m,
                  onSelected: (_) => setState(() => _mode = m),
                ),
              ),
          ]),
          Row(children: [
            const Expanded(child: Text('Length')),
            IconButton(
              tooltip: tr(context, 'Fewer minutes'),
              onPressed:
                  _minutes <= 1 ? null : () => setState(() => _minutes--),
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text('$_minutes min',
                style: mono(size: 14, weight: FontWeight.w700)),
            IconButton(
              tooltip: tr(context, 'More minutes'),
              onPressed:
                  _minutes >= 60 ? null : () => setState(() => _minutes++),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ]),
          Text(_mode.description,
              style: text.bodySmall?.copyWith(color: AppColors.gray400)),
          const SizedBox(height: 8),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration:  InputDecoration(
              hintText: tr(context, 'Search exercises'),
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('All'),
                  selected: _type == null,
                  onSelected: (_) => setState(() => _type = null),
                ),
              ),
              for (final t in WorkoutType.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(t.label),
                    selected: _type == t,
                    onSelected: (_) => setState(() => _type = t),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 110,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.8,
              ),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final e = items[i];
                final on = _picked.any((p) => p.slug == e.slug);
                return NeoCard(
                  radius: 14,
                  padding: const EdgeInsets.all(6),
                  selected: on,
                  onTap: () => _toggle(e),
                  child: Column(children: [
                    Expanded(
                      child: Stack(children: [
                        Center(child: ExerciseArt(slug: e.slug, size: 60)),
                        if (on)
                          const Positioned(
                            top: 0,
                            right: 0,
                            child: Icon(Icons.check_circle,
                                size: 18, color: AppColors.volt),
                          ),
                      ]),
                    ),
                    Text(e.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 10, height: 1.2)),
                  ]),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          if (_picked.isEmpty)
            Text('Tap exercises to put them in the block.',
                style: text.bodySmall?.copyWith(color: AppColors.gray400))
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 150),
              child: ListView(shrinkWrap: true, children: [
                for (final e in _picked)
                  Row(children: [
                    Expanded(
                        child: Text(e.name,
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                    IconButton(
                      tooltip: tr(context, 'Fewer reps for ${e.name}'),
                      visualDensity: VisualDensity.compact,
                      onPressed: (_reps[e.slug] ?? 10) <= 1
                          ? null
                          : () => setState(() => _reps[e.slug] = _reps[e.slug]! - 1),
                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                    ),
                    SizedBox(
                      width: 56,
                      child: Text('${_reps[e.slug] ?? 10} reps',
                          textAlign: TextAlign.center,
                          style: mono(size: 12)),
                    ),
                    IconButton(
                      tooltip: tr(context, 'More reps for ${e.name}'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(
                          () => _reps[e.slug] = (_reps[e.slug] ?? 10) + 1),
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                    ),
                    IconButton(
                      tooltip: tr(context, 'Remove ${e.name}'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _toggle(e),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ]),
              ]),
            ),
          const SizedBox(height: 8),
          FilledButton(
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: _picked.isEmpty
                ? null
                : () {
                    final state = AppScope.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    state.addBlockToPlan(widget.dayIndex, _mode, _minutes, [
                      for (final e in _picked) (e, _reps[e.slug] ?? 10),
                    ]);
                    Navigator.of(context).pop();
                    messenger.showSnackBar(SnackBar(
                        content: Text(
                            '${blockTitle(_mode, _minutes)} added to the day')));
                  },
            child: Text(_picked.isEmpty
                ? 'Add block'
                : 'Add ${blockTitle(_mode, _minutes)} with ${_picked.length} '
                    'exercise${_picked.length == 1 ? '' : 's'}'),
          ),
        ],
      ),
    );
  }
}
