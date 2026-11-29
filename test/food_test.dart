import 'dart:typed_data';

import 'package:crossgym/data/app_state.dart';
import 'package:crossgym/data/nutrition.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('food list is large, has Kurdish dishes and unique names', () {
    expect(kFoods.length, greaterThan(150));
    final kurdish =
        kFoods.where((f) => f.category == FoodCategory.kurdish).toList();
    expect(kurdish.length, greaterThan(30));
    expect(kFoods.any((f) => f.name.startsWith('Dolma')), isTrue);
    final names = kFoods.map((f) => f.name).toSet();
    expect(names.length, kFoods.length);
  });

  test('every food has a picture and sane numbers', () {
    for (final f in kFoods) {
      expect(f.emoji, isNotEmpty, reason: f.name);
      expect(f.kcal, inInclusiveRange(0, 900), reason: f.name);
      // Calories should roughly match the macros (4/4/9 rule), within 30%.
      final fromMacros = f.protein * 4 + f.carbs * 4 + f.fat * 9;
      if (f.kcal > 30) {
        expect((fromMacros - f.kcal).abs() / f.kcal, lessThan(0.3),
            reason: '${f.name}: $fromMacros vs ${f.kcal}');
      }
    }
  });

  test('portions scale from per-100 g values', () {
    final egg = kFoods.firstWhere((f) => f.name == 'Boiled egg');
    expect(egg.hasQuantity, isTrue);
    expect(egg.forQuantity(2).grams, 100);
    expect(egg.forQuantity(2).kcal, egg.forGrams(100).kcal);
    final dolma = kFoods.firstWhere((f) => f.name.startsWith('Dolma'));
    expect(dolma.forPlate(PlateSize.large).grams,
        closeTo(dolma.plateG! * 1.4, 0.001));
    expect(dolma.forGrams(0).kcal, 0);
  });

  test('food entry keeps its picture through JSON', () {
    final e = FoodEntry(
        id: 'x',
        name: 'Dolma',
        kcal: 100,
        meal: Meal.lunch,
        at: DateTime(2026, 1, 1),
        emoji: '🥬');
    expect(FoodEntry.fromJson(e.toJson()).emoji, '🥬');
  });

  test('your own food photos are kept per account', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = AppState(prefs: prefs)..continueAsGuest();
    a.setFoodPhoto('Banana', Uint8List.fromList([1, 2, 3]));
    final b = AppState(prefs: prefs);
    expect(b.foodPhotoOf('Banana'), Uint8List.fromList([1, 2, 3]));
    b.setFoodPhoto('Banana', null);
    expect(b.foodPhotoOf('Banana'), isNull);
  });
}
