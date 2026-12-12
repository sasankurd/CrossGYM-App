import 'package:crossgym/data/meal_prep.dart';
import 'package:crossgym/data/nutrition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every template food exists in the food list', () {
    for (final diet in DietStyle.values) {
      expect(
          () => generateMealPrep(
              days: 7, targetKcal: 2400, proteinG: 140, diet: diet),
          returnsNormally);
    }
  });

  test('days land close to the calorie target', () {
    final p = generateMealPrep(days: 5, targetKcal: 2400, proteinG: 140);
    expect(p.days.length, 5);
    for (final d in p.days) {
      expect(d.kcal, inInclusiveRange(2400 * 0.93, 2400 * 1.2));
    }
    expect(p.avgKcal, closeTo(2400, 250));
  });

  test('grocery list adds up the whole plan', () {
    final p = generateMealPrep(days: 3, targetKcal: 2000, proteinG: 120);
    var planned = 0.0;
    for (final d in p.days) {
      for (final m in d.meals) {
        for (final i in m.items) {
          planned += i.grams;
        }
      }
    }
    expect(p.grocery.fold(0.0, (a, g) => a + g.grams), closeTo(planned, 0.01));
    expect(p.prep, isNotEmpty);
    expect(p.toText(), contains('Grocery list'));
  });

  test('vegetarian plans have no meat or fish', () {
    final p = generateMealPrep(
        days: 7, targetKcal: 2200, proteinG: 120, diet: DietStyle.vegetarian);
    for (final g in p.grocery) {
      expect(g.food.category == FoodCategory.protein && !g.food.name.contains('egg') && !g.food.name.contains('Whey'), isFalse,
          reason: g.food.name);
    }
  });

  test('low protein gets a whey top-up, and no snack option works', () {
    final p = generateMealPrep(
        days: 2, targetKcal: 1800, proteinG: 200, snack: false);
    expect(p.days.first.meals.length, 3);
    expect(p.addedWhey, isTrue);
  });
}
