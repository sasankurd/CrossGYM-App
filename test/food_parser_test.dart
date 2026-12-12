import 'package:crossgym/data/food_parser.dart';
import 'package:crossgym/data/nutrition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('finds foods, counts and the meal', () {
    final r = parseMeal('I had two boiled eggs and a plate of rice for lunch');
    expect(r.meal, Meal.lunch);
    expect(r.foods.length, 2);
    expect(r.foods[0].food.name, 'Boiled egg');
    expect(r.foods[0].portion.amount, 2);
    expect(r.foods[0].macros.kcal, greaterThan(150));
    expect(r.foods[1].food.name.toLowerCase(), contains('rice'));
    expect(r.foods[1].portion.kind, PortionKind.plate);
  });

  test('grams are read', () {
    final r = parseMeal('250 g chicken breast');
    expect(r.foods.single.food.name, contains('Chicken breast'));
    expect(r.foods.single.portion.kind, PortionKind.grams);
    expect(r.foods.single.macros.grams, 250);
  });

  test('unknown words are reported and nothing is invented', () {
    final r = parseMeal('zzzfood and a boiled egg');
    expect(r.foods.single.food.name, 'Boiled egg');
    expect(r.unknown, ['zzzfood']);
    expect(parseMeal('hello').foods, isEmpty);
  });

  test('alternatives are offered', () {
    final r = parseMeal('rice');
    expect(r.foods.single.alternatives, isNotEmpty);
  });
}
