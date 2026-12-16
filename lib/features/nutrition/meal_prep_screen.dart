import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';
import 'package:flutter/services.dart';

import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/meal_prep.dart';
import '../../data/nutrition.dart';
import 'food_image.dart';

/// Plan a few days of meals from your calorie target, then get the grocery
/// list and a prep plan.
class MealPrepScreen extends StatefulWidget {
  const MealPrepScreen({super.key});

  @override
  State<MealPrepScreen> createState() => _MealPrepScreenState();
}

class _MealPrepScreenState extends State<MealPrepScreen> {
  int _days = 4;
  DietStyle _diet = DietStyle.any;
  bool _snack = true;
  int? _customKcal;
  MealPrepPlan? _plan;
  int _tab = 0;
  final Set<String> _bought = {};

  int _target(AppState s) => _customKcal ?? s.profile?.targetKcal ?? 2200;
  int _protein(AppState s) =>
      s.profile?.proteinG ?? (_target(s) * 0.25 / 4).round();

  void _generate(AppState s) => setState(() {
        _plan = generateMealPrep(
          days: _days,
          targetKcal: _target(s),
          proteinG: _protein(s),
          diet: _diet,
          snack: _snack,
        );
        _bought.clear();
        _tab = 0;
      });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final plan = _plan;
    return Scaffold(
      appBar: AppBar(title: const Text('Grocery list and meal prep')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Expanded(child: Text('Days to plan')),
                  IconButton(
                    tooltip: tr(context, 'Fewer days'),
                    onPressed:
                        _days <= 1 ? null : () => setState(() => _days--),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$_days',
                      style: mono(size: 18, weight: FontWeight.w700)),
                  IconButton(
                    tooltip: tr(context, 'More days'),
                    onPressed:
                        _days >= 7 ? null : () => setState(() => _days++),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ]),
                Row(children: [
                  Expanded(
                    child: Text(
                      'Target ${formatInt(_target(state))} cal a day'
                      '${_customKcal == null && state.profile != null ? ' (yours)' : ''}',
                    ),
                  ),
                  IconButton(
                    tooltip: tr(context, 'Lower calories'),
                    onPressed: () =>
                        setState(() => _customKcal = _target(state) - 100),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  IconButton(
                    tooltip: tr(context, 'Higher calories'),
                    onPressed: () =>
                        setState(() => _customKcal = _target(state) + 100),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ]),
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final d in DietStyle.values)
                    ChoiceChip(
                      label: Text(d.label),
                      selected: _diet == d,
                      onSelected: (_) => setState(() => _diet = d),
                    ),
                ]),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Include a snack'),
                  value: _snack,
                  onChanged: (v) => setState(() => _snack = v),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50)),
                  onPressed: () => _generate(state),
                  icon: const Icon(Icons.restaurant_menu),
                  label: Text(plan == null ? 'Make my plan' : 'Make a new plan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Made from fixed meal ideas and the food list, sized to your '
            'target. It is a starting point to adjust, not a diet '
            'prescription. Weights are cooked weights and approximate.',
            style: text.bodySmall?.copyWith(color: AppColors.gray400),
          ),
          if (plan != null) ...[
            const SizedBox(height: 16),
            SubTabs(
              labels: const ['Meals', 'Grocery', 'Prep'],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: 12),
            if (_tab == 0) ..._meals(plan, state),
            if (_tab == 1) ..._grocery(plan),
            if (_tab == 2) ..._prep(plan),
          ],
        ],
      ),
    );
  }

  List<Widget> _meals(MealPrepPlan plan, AppState state) {
    final text = Theme.of(context).textTheme;
    return [
      Text(
        'Average ${formatInt(plan.avgKcal)} cal and '
        '${plan.avgProtein.round()} g protein a day.',
        style: text.bodyMedium,
      ),
      const SizedBox(height: 8),
      for (var i = 0; i < plan.days.length; i++) ...[
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text('Day ${i + 1}', style: text.titleMedium)),
                Text('${formatInt(plan.days[i].kcal)} cal',
                    style: mono(size: 12, color: AppColors.gray300)),
              ]),
              for (final m in plan.days[i].meals) ...[
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: Text('${m.meal.label}  -  ${m.kcal} cal',
                        style: text.labelLarge
                            ?.copyWith(color: AppColors.volt)),
                  ),
                  TextButton(
                    onPressed: () {
                      for (final it in m.items) {
                        final mac = it.macros;
                        state.addFood(
                          name: '${it.food.name} (${it.grams.round()} g)',
                          kcal: mac.kcal,
                          protein: mac.protein,
                          carbs: mac.carbs,
                          fat: mac.fat,
                          meal: m.meal,
                          emoji: it.food.emoji,
                          food: it.food.name,
                        );
                      }
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text('${m.meal.label} added to today')));
                    },
                    child: const Text('Log to today'),
                  ),
                ]),
                for (final it in m.items)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(children: [
                      FoodImage(
                          foodName: it.food.name,
                          emoji: it.food.emoji,
                          size: 28),
                      const SizedBox(width: 10),
                      Expanded(child: Text(it.food.name)),
                      Text('${it.grams.round()} g',
                          style: mono(size: 12, color: AppColors.gray300)),
                    ]),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }

  List<Widget> _grocery(MealPrepPlan plan) {
    final text = Theme.of(context).textTheme;
    FoodCategory? last;
    return [
      Row(children: [
        Expanded(
          child: Text(
            '${_bought.length} of ${plan.grocery.length} ticked',
            style: text.bodyMedium?.copyWith(color: AppColors.gray300),
          ),
        ),
        TextButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: plan.toText()));
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('List copied')));
          },
          icon: const Icon(Icons.copy, size: 18),
          label: const Text('Copy'),
        ),
      ]),
      for (final g in plan.grocery) ...[
        if (g.food.category != last)
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: SectionLabel((last = g.food.category).label),
          ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _bought.contains(g.food.name),
          onChanged: (v) => setState(() => v == true
              ? _bought.add(g.food.name)
              : _bought.remove(g.food.name)),
          title: Text(
            g.food.name,
            style: TextStyle(
              decoration: _bought.contains(g.food.name)
                  ? TextDecoration.lineThrough
                  : null,
            ),
          ),
          subtitle: g.buyHint == null ? null : Text('Buy ${g.buyHint}'),
          secondary: Text('${(g.grams / 10).round() * 10} g',
              style: mono(size: 13, color: AppColors.gray300)),
        ),
      ],
    ];
  }

  List<Widget> _prep(MealPrepPlan plan) => [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final s in plan.prep)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 6, right: 10),
                        child: Icon(Icons.circle,
                            size: 6, color: AppColors.volt),
                      ),
                      Expanded(
                          child: Text(s,
                              style: const TextStyle(height: 1.4))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ];
}
