/// Meal-prep plan and grocery list from the food list, sized to a calorie
/// and protein target. Fixed meal templates and arithmetic, not AI: it is a
/// starting point to edit, not a diet prescription.
library;

import 'food_catalog.dart';
import 'nutrition.dart';

enum DietStyle {
  any('Anything'),
  vegetarian('Vegetarian'),
  kurdish('Kurdish and Iraqi style');

  const DietStyle(this.label);
  final String label;
}

class _Template {
  const _Template(this.parts, {this.veg = false, this.kurdish = false});

  /// (food name, share of the meal's calories)
  final List<(String, double)> parts;
  final bool veg;
  final bool kurdish;
}

const _breakfasts = [
  _Template([('Oatmeal, cooked', 0.45), ('Boiled egg', 0.35), ('Banana', 0.20)],
      veg: true),
  _Template(
      [('Greek yogurt, plain', 0.45), ('Oats, dry', 0.30), ('Banana', 0.25)],
      veg: true),
  _Template([
    ('Boiled egg', 0.35),
    ('Kurdish nan / tanoor bread', 0.35),
    ('Kurdish white cheese', 0.20),
    ('Cucumber', 0.10),
  ], veg: true, kurdish: true),
];

const _lunches = [
  _Template([
    ('Chicken breast, cooked', 0.40),
    ('Brown rice, cooked', 0.40),
    ('Broccoli, cooked', 0.20),
  ]),
  _Template([
    ('Lean ground beef, cooked', 0.35),
    ('Bulgur, cooked', 0.40),
    ('Tomato', 0.25),
  ], kurdish: true),
  _Template([
    ('Lentils, cooked', 0.40),
    ('Brown rice, cooked', 0.35),
    ('Spinach, cooked', 0.15),
    ('Olive oil', 0.10),
  ], veg: true, kurdish: true),
  _Template([
    ('Chicken tikka / shish tawook', 0.40),
    ('Timman (rice with oil)', 0.35),
    ('Tabbouleh', 0.25),
  ], kurdish: true),
];

const _dinners = [
  _Template([
    ('Salmon, cooked', 0.40),
    ('Sweet potato, baked', 0.40),
    ('Zucchini', 0.20),
  ]),
  _Template([
    ('Turkey breast', 0.40),
    ('Quinoa, cooked', 0.40),
    ('Zucchini', 0.20),
  ]),
  _Template([
    ('Chickpeas, cooked', 0.45),
    ('Couscous, cooked', 0.30),
    ('Eggplant, cooked', 0.15),
    ('Olive oil', 0.10),
  ], veg: true, kurdish: true),
  _Template([
    ('Kurdish kebab (grilled minced lamb)', 0.40),
    ('Bulgur, cooked', 0.30),
    ('Fattoush', 0.30),
  ], kurdish: true),
];

const _snacks = [
  _Template([('Apple', 0.40), ('Almonds', 0.35), ('Greek yogurt, plain', 0.25)],
      veg: true),
  _Template([
    ('Dates (Medjool)', 0.40),
    ('Walnuts', 0.30),
    ('Mast (Kurdish yogurt)', 0.30),
  ], veg: true, kurdish: true),
];

FoodItem foodNamed(String name) =>
    kFoods.firstWhere((f) => f.name == name);

/// One food and its weight in a meal.
class PlanItem {
  const PlanItem(this.food, this.grams);

  final FoodItem food;
  final double grams;

  Macros get macros => food.forGrams(grams);
}

class PlanMeal {
  const PlanMeal(this.meal, this.items);

  final Meal meal;
  final List<PlanItem> items;

  int get kcal => items.fold(0, (a, i) => a + i.macros.kcal);
  double get protein => items.fold(0.0, (a, i) => a + i.macros.protein);
}

class PlanDayMeals {
  const PlanDayMeals(this.meals);

  final List<PlanMeal> meals;

  int get kcal => meals.fold(0, (a, m) => a + m.kcal);
  double get protein => meals.fold(0.0, (a, m) => a + m.protein);
}

class GroceryLine {
  const GroceryLine(this.food, this.grams);

  final FoodItem food;
  final double grams;

  /// Rough shopping hint, because the list is in cooked weights.
  String? get buyHint {
    final n = food.name;
    if (n.contains('rice') ||
        n.contains('Bulgur') ||
        n.contains('Quinoa') ||
        n.contains('Couscous') ||
        n.contains('Lentils') ||
        n.contains('Chickpeas')) {
      return 'about ${_round(grams / 2.5)} g dry';
    }
    if (n.contains('Oatmeal')) return 'about ${_round(grams / 6)} g dry oats';
    if (n.contains('cooked') ||
        n.contains('Turkey') ||
        n.contains('tikka') ||
        n.contains('kebab')) {
      return 'about ${_round(grams / 0.75)} g raw';
    }
    return null;
  }
}

double _round(double g) => g < 50 ? g.roundToDouble() : (g / 10).round() * 10.0;

class MealPrepPlan {
  const MealPrepPlan({
    required this.days,
    required this.grocery,
    required this.prep,
    required this.avgKcal,
    required this.avgProtein,
    required this.addedWhey,
  });

  final List<PlanDayMeals> days;
  final List<GroceryLine> grocery;
  final List<String> prep;
  final int avgKcal;
  final double avgProtein;
  final bool addedWhey;

  String toText() {
    final b = StringBuffer('Grocery list\n');
    for (final g in grocery) {
      b.writeln('- ${g.food.name}: ${_round(g.grams).round()} g'
          '${g.buyHint == null ? '' : ' (${g.buyHint})'}');
    }
    b
      ..writeln('\nPrep')
      ..writeAll(prep.map((s) => '- $s\n'));
    return b.toString();
  }
}

List<_Template> _pool(List<_Template> all, DietStyle diet) {
  final f = switch (diet) {
    DietStyle.any => all,
    DietStyle.vegetarian => all.where((t) => t.veg).toList(),
    DietStyle.kurdish => all.where((t) => t.kurdish).toList(),
  };
  return f.isEmpty ? all : f;
}

double _g(double g) => g < 20 ? g.roundToDouble() : (g / 5).round() * 5.0;

PlanMeal _build(Meal meal, _Template t, int kcal) => PlanMeal(meal, [
      for (final (name, share) in t.parts)
        () {
          final f = foodNamed(name);
          return PlanItem(f, _g(kcal * share / f.kcal * 100));
        }(),
    ]);

/// Builds [days] days of meals that land close to [targetKcal] and
/// [proteinG], plus the combined grocery list and a prep plan.
MealPrepPlan generateMealPrep({
  required int days,
  required int targetKcal,
  required int proteinG,
  DietStyle diet = DietStyle.any,
  bool snack = true,
}) {
  final n = days.clamp(1, 7);
  final b = _pool(_breakfasts, diet);
  final l = _pool(_lunches, diet);
  final d = _pool(_dinners, diet);
  final s = _pool(_snacks, diet);
  final split = snack
      ? {Meal.breakfast: .25, Meal.lunch: .35, Meal.dinner: .30, Meal.snack: .10}
      : {Meal.breakfast: .28, Meal.lunch: .38, Meal.dinner: .34};
  final out = <PlanDayMeals>[];
  var whey = false;
  for (var i = 0; i < n; i++) {
    final meals = [
      _build(Meal.breakfast, b[(i ~/ 3) % b.length],
          (targetKcal * split[Meal.breakfast]!).round()),
      // Same lunch and dinner for two days in a row: cook once, eat twice.
      _build(Meal.lunch, l[(i ~/ 2) % l.length],
          (targetKcal * split[Meal.lunch]!).round()),
      _build(Meal.dinner, d[((i + 1) ~/ 2) % d.length],
          (targetKcal * split[Meal.dinner]!).round()),
      if (snack)
        _build(Meal.snack, s[(i ~/ 2) % s.length],
            (targetKcal * split[Meal.snack]!).round()),
    ];
    var day = PlanDayMeals(meals);
    final missing = proteinG * 0.9 - day.protein;
    if (missing > 5) {
      final w = foodNamed('Whey protein');
      final grams = _g((missing / w.protein * 100).clamp(10, 60));
      final last = meals.removeLast();
      meals.add(PlanMeal(last.meal, [...last.items, PlanItem(w, grams)]));
      day = PlanDayMeals(meals);
      whey = true;
    }
    out.add(day);
  }

  final totals = <FoodItem, double>{};
  for (final day in out) {
    for (final m in day.meals) {
      for (final it in m.items) {
        totals[it.food] = (totals[it.food] ?? 0) + it.grams;
      }
    }
  }
  const order = [
    FoodCategory.protein,
    FoodCategory.kurdish,
    FoodCategory.dairy,
    FoodCategory.grains,
    FoodCategory.legumes,
    FoodCategory.veg,
    FoodCategory.fruit,
    FoodCategory.nuts,
  ];
  final grocery = [
    for (final e in totals.entries) GroceryLine(e.key, e.value),
  ]..sort((a, c) {
      final x = order.indexOf(a.food.category);
      final y = order.indexOf(c.food.category);
      return x != y ? x.compareTo(y) : a.food.name.compareTo(c.food.name);
    });

  final cook = [
    for (final g in grocery)
      if (g.food.category == FoodCategory.protein ||
          g.food.category == FoodCategory.grains ||
          g.food.category == FoodCategory.legumes ||
          g.food.category == FoodCategory.kurdish)
        if (g.food.name.contains('cooked') ||
            g.food.name.contains('baked') ||
            g.food.name.contains('Chicken tikka') ||
            g.food.name.contains('kebab') ||
            g.food.name.contains('Timman'))
          g,
  ];
  final prep = <String>[
    for (final g in cook)
      'Cook ${g.food.name.replaceAll(', cooked', '')}: '
          '${_round(g.grams).round()} g cooked weight'
          '${g.buyHint == null ? '' : ' (${g.buyHint})'}. Split into '
          'portions.',
    'Wash and chop the vegetables and fruit you need for the first 3 days.',
    'Fill containers for each lunch and dinner. Keep days 1 to 3 in the '
        'fridge (cooked food keeps about 3 to 4 days).',
    if (n > 3)
      'Freeze the containers for day 4 onward and thaw them in the fridge '
          'the night before.',
    if (whey)
      'Protein was a little low, so a scoop of whey protein was added to the '
          'last meal of some days. Swap for any protein food you prefer.',
  ];

  var kcal = 0;
  var protein = 0.0;
  for (final day in out) {
    kcal += day.kcal;
    protein += day.protein;
  }
  return MealPrepPlan(
    days: out,
    grocery: grocery,
    prep: prep,
    avgKcal: (kcal / n).round(),
    avgProtein: protein / n,
    addedWhey: whey,
  );
}
