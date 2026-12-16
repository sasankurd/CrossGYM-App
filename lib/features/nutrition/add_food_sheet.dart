import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/nutrition.dart';
import '../profile/photo_picker.dart';
import 'food_image.dart';

/// Opens the add-food sheet for [day].
Future<void> showAddFoodSheet(BuildContext context, DateTime day) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => _AddFoodSheet(day: day),
    );

class _AddFoodSheet extends StatefulWidget {
  const _AddFoodSheet({required this.day});

  final DateTime day;

  @override
  State<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends State<_AddFoodSheet> {
  final _search = TextEditingController();
  final _name = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  Meal _meal = Meal.forTime(DateTime.now());
  int _tab = 0;
  FoodCategory? _category;
  String? _error;

  @override
  void dispose() {
    _search.dispose();
    _name.dispose();
    _kcal.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    super.dispose();
  }

  /// Logged time: now for today, midday for another day.
  DateTime get _when {
    final now = DateTime.now();
    final d = widget.day;
    if (DateUtils.isSameDay(d, now)) return now;
    return DateTime(d.year, d.month, d.day, 12);
  }

  Future<void> _pick(FoodItem f) async {
    final messenger = ScaffoldMessenger.of(context);
    final state = AppScope.of(context);
    final added = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => _PortionSheet(food: f, meal: _meal, when: _when, state: state),
    );
    if (added != null) {
      messenger.showSnackBar(SnackBar(
          content: Text('$added added to ${_meal.label.toLowerCase()}')));
    }
  }

  void _addCustom() {
    final kcal = int.tryParse(_kcal.text.trim());
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter a name for the food.');
      return;
    }
    if (kcal == null || kcal <= 0) {
      setState(() => _error = 'Enter calories as a whole number above 0.');
      return;
    }
    AppScope.of(context).addFood(
      name: _name.text,
      kcal: kcal,
      protein: double.tryParse(_protein.text.trim()) ?? 0,
      carbs: double.tryParse(_carbs.text.trim()) ?? 0,
      fat: double.tryParse(_fat.text.trim()) ?? 0,
      meal: _meal,
      at: _when,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final query = _search.text.trim().toLowerCase();
    final foods = [
      for (final f in kFoods)
        if ((_category == null || f.category == _category) &&
            (query.isEmpty || f.name.toLowerCase().contains(query)))
          f,
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + inset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Add food', style: text.titleLarge),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final m in Meal.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(m.label),
                      selected: _meal == m,
                      onSelected: (_) => setState(() => _meal = m),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SubTabs(
            labels: const ['Quick add', 'Custom'],
            index: _tab,
            onChanged: (i) => setState(() {
              _tab = i;
              _error = null;
            }),
          ),
          const SizedBox(height: 12),
          if (_tab == 0) ...[
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration:  InputDecoration(
                hintText: tr(context, 'Search foods'),
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _category == null,
                      onSelected: (_) => setState(() => _category = null),
                    ),
                  ),
                  for (final c in FoodCategory.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c.label),
                        selected: _category == c,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: foods.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No match. Use the Custom tab to enter it yourself.',
                        style: text.bodyMedium
                            ?.copyWith(color: AppColors.gray400),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: foods.length,
                      itemBuilder: (context, i) {
                        final f = foods[i];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: FoodImage(foodName: f.name, emoji: f.emoji),
                          title: Text(f.name),
                          subtitle: Text(_portionHint(f)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('${f.kcal.round()} cal/100 g',
                                  style: mono(size: 11)),
                              IconButton(
                                tooltip: tr(context, 'Add ${f.name}'),
                                onPressed: () => _pick(f),
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                          onTap: () => _pick(f),
                        );
                      },
                    ),
            ),
            Text(
              'Values are approximate averages. Use Custom for exact numbers from '
              'a food label.',
              style: text.bodySmall?.copyWith(color: AppColors.gray400),
            ),
          ] else
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      decoration:
                          const InputDecoration(labelText: 'Food name'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _kcal,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Calories'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final (label, c) in [
                          ('Protein (g)', _protein),
                          ('Carbs (g)', _carbs),
                          ('Fat (g)', _fat),
                        ])
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                  right: label.startsWith('Fat') ? 0 : 8),
                              child: TextField(
                                controller: c,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration:
                                    InputDecoration(labelText: label),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(_error!,
                          style: text.bodySmall
                              ?.copyWith(color: AppColors.rose)),
                    ],
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _addCustom,
                      child: const Text('Add food'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Which ways a food can be measured, for the list subtitle.
String _portionHint(FoodItem f) => [
      'weight',
      if (f.hasPlate) 'plate',
      if (f.hasQuantity) f.unit!,
    ].join(' / ');

enum _Mode {
  weight('Weight'),
  plate('Plate'),
  quantity('Quantity');

  const _Mode(this.label);
  final String label;
}

/// Choose how much you ate: by weight, by plate, or by count.
class _PortionSheet extends StatefulWidget {
  const _PortionSheet({
    required this.food,
    required this.meal,
    required this.when,
    required this.state,
  });

  final FoodItem food;
  final Meal meal;
  final DateTime when;
  final AppState state;

  @override
  State<_PortionSheet> createState() => _PortionSheetState();
}

class _PortionSheetState extends State<_PortionSheet> {
  late final List<_Mode> _modes = [
    if (widget.food.hasPlate) _Mode.plate,
    if (widget.food.hasQuantity) _Mode.quantity,
    _Mode.weight,
  ];
  late _Mode _mode = _modes.first;
  final _grams = TextEditingController(text: '100');
  PlateSize _plate = PlateSize.regular;
  double _qty = 1;

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    final png = await pickPhoto(context, square: true, size: 128);
    if (png != null && mounted) {
      setState(() => widget.state.setFoodPhoto(widget.food.name, png));
    }
  }

  double get _gramsValue => double.tryParse(_grams.text.trim()) ?? 0;

  Macros get _macros => switch (_mode) {
        _Mode.weight => widget.food.forGrams(_gramsValue),
        _Mode.plate => widget.food.forPlate(_plate),
        _Mode.quantity => widget.food.forQuantity(_qty),
      };

  String get _description => switch (_mode) {
        _Mode.weight => '${_gramsValue.round()} g',
        _Mode.plate => '${_plate.label.toLowerCase()} plate, '
            '${_macros.grams.round()} g',
        _Mode.quantity => '${_qtyText(_qty)} x ${widget.food.unit}, '
            '${_macros.grams.round()} g',
      };

  static String _qtyText(double q) =>
      q == q.roundToDouble() ? '${q.round()}' : q.toStringAsFixed(1);

  void _add() {
    final m = _macros;
    if (m.kcal <= 0 || m.grams <= 0) return;
    widget.state.addFood(
      name: '${widget.food.name} ($_description)',
      kcal: m.kcal,
      protein: m.protein,
      carbs: m.carbs,
      fat: m.fat,
      meal: widget.meal,
      emoji: widget.food.emoji,
      food: widget.food.name,
      at: widget.when,
    );
    Navigator.of(context).pop(widget.food.name);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final f = widget.food;
    final m = _macros;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + inset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: _changePhoto,
                  child: Stack(
                    children: [
                      FoodImage(foodName: f.name, emoji: f.emoji, size: 64),
                      const Positioned(
                        right: 0,
                        bottom: 0,
                        child: CircleAvatar(
                          radius: 11,
                          backgroundColor: AppColors.canvas,
                          child: Icon(Icons.photo_camera,
                              size: 13, color: AppColors.text),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(f.name, style: text.titleLarge)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Photos: Wikipedia and Wikimedia Commons. Tap the camera '
                    'to use your own.',
                    style: text.bodySmall?.copyWith(color: AppColors.gray400),
                  ),
                ),
                if (widget.state.foodPhotoOf(f.name) != null)
                  TextButton(
                    onPressed: () =>
                        setState(() => widget.state.setFoodPhoto(f.name, null)),
                    child: const Text('Remove mine'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_modes.length > 1)
              Wrap(
                spacing: 8,
                children: [
                  for (final mode in _modes)
                    ChoiceChip(
                      label: Text(mode.label),
                      selected: _mode == mode,
                      onSelected: (_) => setState(() => _mode = mode),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            switch (_mode) {
              _Mode.weight => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _grams,
                      onChanged: (_) => setState(() {}),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Weight', suffixText: 'g'),
                    ),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: [
                      for (final g in [50, 100, 150, 200, 300])
                        ActionChip(
                          label: Text('$g g'),
                          onPressed: () =>
                              setState(() => _grams.text = '$g'),
                        ),
                    ]),
                  ],
                ),
              _Mode.plate => Wrap(spacing: 8, children: [
                  for (final p in PlateSize.values)
                    ChoiceChip(
                      label: Text(
                          '${p.label} (${(f.plateG! * p.factor).round()} g)'),
                      selected: _plate == p,
                      onSelected: (_) => setState(() => _plate = p),
                    ),
                ]),
              _Mode.quantity => Row(
                  children: [
                    IconButton.outlined(
                      tooltip: tr(context, 'Less'),
                      onPressed: _qty > 0.5
                          ? () => setState(() => _qty -= 0.5)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text('${_qtyText(_qty)} x ${f.unit}',
                          style: text.titleMedium),
                    ),
                    IconButton.outlined(
                      tooltip: tr(context, 'More'),
                      onPressed: _qty < 50
                          ? () => setState(() => _qty += 0.5)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                    const SizedBox(width: 12),
                    Text('${f.unitG!.round()} g each',
                        style: text.bodySmall
                            ?.copyWith(color: AppColors.gray400)),
                  ],
                ),
            },
            const SizedBox(height: 16),
            NeoCard(
              radius: 16,
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${m.kcal} cal', style: text.titleLarge),
                  Text(
                    'P ${m.protein.round()}  C ${m.carbs.round()}  '
                    'F ${m.fat.round()} g',
                    style: mono(
                        size: 12,
                        weight: FontWeight.w500,
                        color: AppColors.gray300),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: m.kcal > 0 ? _add : null,
              child: Text('Add to ${widget.meal.label.toLowerCase()}'),
            ),
          ],
        ),
      ),
    );
  }
}
