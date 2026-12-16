import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/exercise_art.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/exercise_catalog.dart';
import '../../data/models.dart';
import 'exercise_info_sheet.dart';

/// Three-step picker: discipline, then sub-category, then a photo grid.
Future<void> showExercisePicker(
  BuildContext context, {
  required ValueChanged<Exercise> onPick,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.sheet,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.sizeOf(sheetContext).height * 0.82,
      child: _ExercisePicker(
        onPick: (e) {
          Navigator.of(sheetContext).pop();
          onPick(e);
        },
      ),
    ),
  );
}

class _ExercisePicker extends StatefulWidget {
  const _ExercisePicker({required this.onPick});

  final ValueChanged<Exercise> onPick;

  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  WorkoutType? _type;
  String? _sub; // null means "All"
  String? _equip; // null means any equipment
  static const _equipment = [
    'Bodyweight',
    'Barbell',
    'Dumbbell',
    'Cable',
    'Machine',
    'Kettlebell',
    'Bands',
    'Other',
  ];

  /// Whether [e] passes the equipment filter. "Other" is everything that is
  /// not one of the named kinds, including the drawn exercises.
  bool _passesEquipment(Exercise e) {
    final want = _equip;
    if (want == null) return true;
    final have = e.equipment;
    if (want == 'Other') return have == null || !_equipment.contains(have);
    return have == want;
  }
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final type = _type;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.hairlineStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (type != null)
                  IconButton(
                    onPressed: () => setState(() {
                      _type = null;
                      _sub = null;
                    }),
                    icon: const Icon(Icons.arrow_back),
                    tooltip: tr(context, 'Back'),
                  ),
                Expanded(
                  child: Text(
                    type == null ? 'Choose a discipline' : type.label,
                    style: text.titleLarge,
                  ),
                ),
                Text(
                  type == null ? 'STEP 1/3' : 'STEP 3/3',
                  style: mono(size: 10, color: AppColors.gray400),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: type == null
                    ? 'Search all exercises'
                    : 'Search ${type.label.toLowerCase()} exercises',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: tr(context, 'Clear search'),
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            if (_search.text.trim().isNotEmpty)
              Expanded(child: _results(type))
            else if (type == null)
              Expanded(child: _disciplines())
            else ...[
              _subPills(type),
              const SizedBox(height: 12),
              Expanded(child: _grid(exercisesFor(type).where((e) => (_sub == null || e.sub == _sub) && _passesEquipment(e)).toList())),
            ],
          ],
        ),
      ),
    );
  }

  Widget _disciplines() {
    return ListView(
      children: [
        for (final t in WorkoutType.values) ...[
          NeoCard(
            radius: 20,
            padding: const EdgeInsets.all(14),
            onTap: () => setState(() => _type = t),
            child: Row(
              children: [
                Icon(t.icon, color: typeColor(context, t)),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(t.label,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                Text(
                  '${exercisesFor(t).length}',
                  style: mono(size: 12, color: AppColors.gray400),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: AppColors.gray400),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _subPills(WorkoutType type) {
    final subs = subCategoriesFor(type);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _pill('All', _sub == null, () => setState(() => _sub = null)),
              for (final s in subs)
                _pill(s, _sub == s, () => setState(() => _sub = s)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _equipmentPills(),
      ],
    );
  }

  Widget _equipmentPills() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _pill('Any equipment', _equip == null,
              () => setState(() => _equip = null)),
          for (final q in _equipment)
            _pill(q, _equip == q, () => setState(() => _equip = q)),
        ],
      ),
    );
  }

  Widget _pill(String label, bool selected, VoidCallback onTap) {
    final primary = Theme.of(context).colorScheme.primary;
    Widget pill(String label, bool selected, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected
                    ? primary.withValues(alpha: 0.14)
                    : AppColors.glassFill,
                borderRadius: BorderRadius.circular(999),
                border:
                    Border.all(color: selected ? primary : AppColors.hairline),
              ),
              child: Text(
                label,
                style: mono(
                  size: 12,
                  color: selected ? primary : AppColors.gray300,
                ),
              ),
            ),
          ),
        );
    return pill(label, selected, onTap);
  }

  /// Exercises matching the search, in the open discipline or in all.
  Widget _results(WorkoutType? type) {
    final q = _search.text.trim().toLowerCase();
    final items = [
      for (final e in (type == null ? kAllExercises : exercisesFor(type)))
        if (_passesEquipment(e) &&
            (e.name.toLowerCase().contains(q) ||
            (e.equipment ?? '').toLowerCase().contains(q) ||
            (e.muscle ?? '').toLowerCase().contains(q) ||
            e.sub.toLowerCase().contains(q) ||
            e.type.label.toLowerCase().contains(q)))
          e,
    ];
    if (items.isEmpty) {
      return Center(
        child: Text('No exercise matches "${_search.text.trim()}".',
            style: const TextStyle(color: AppColors.gray400)),
      );
    }
    return _grid(items);
  }

  Widget _grid(List<Exercise> items) {
    if (items.isEmpty) {
      return const Center(
        child: Text('No exercise fits these filters.',
            style: TextStyle(color: AppColors.gray400)),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 140,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.82,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final e = items[i];
        return NeoCard(
          radius: 16,
          padding: const EdgeInsets.all(8),
          onTap: () => widget.onPick(e),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.glassFill,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child:
                          Center(child: ExerciseArt(slug: e.slug, size: 76)),
                    ),
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: IconButton(
                        tooltip: tr(context, 'How to do it'),
                        visualDensity: VisualDensity.compact,
                        iconSize: 18,
                        onPressed: () => showExerciseInfo(context, e,
                            onAdd: () => widget.onPick(e)),
                        icon: const Icon(Icons.info_outline,
                            color: AppColors.gray300),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                e.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, height: 1.2),
              ),
            ],
          ),
        );
      },
    );
  }
}
