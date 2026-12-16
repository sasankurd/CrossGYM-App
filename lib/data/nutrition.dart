import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import 'models.dart';

export 'food_catalog.dart';

enum Sex {
  male('Male'),
  female('Female');

  const Sex(this.label);
  final String label;
}

enum Goal {
  cut(
    'Lose weight',
    'Eat about 20% less than you burn.',
    -0.20,
    Icons.trending_down,
  ),
  maintain(
    'Maintain weight',
    'Eat about what you burn.',
    0,
    Icons.trending_flat,
  ),
  gain(
    'Gain weight',
    'Eat about 10% more than you burn.',
    0.10,
    Icons.trending_up,
  );

  const Goal(this.label, this.description, this.adjust, this.icon);
  final String label;
  final String description;

  /// Share added to (or removed from) daily calories burned.
  final double adjust;
  final IconData icon;
}

enum Meal {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner'),
  snack('Snacks');

  const Meal(this.label);
  final String label;

  /// The meal that fits the time of day.
  static Meal forTime(DateTime t) {
    final minutes = t.hour * 60 + t.minute;
    if (minutes < 10 * 60 + 30) return Meal.breakfast;
    if (minutes < 15 * 60) return Meal.lunch;
    if (minutes < 21 * 60) return Meal.dinner;
    return Meal.snack;
  }
}

/// What the person told us in the first-run questions, plus the calorie maths.
///
/// Calories use the Mifflin-St Jeor estimate of resting burn, multiplied by an
/// activity factor taken from weekly training hours. Results are estimates,
/// not medical advice.
class HealthProfile {
  const HealthProfile({
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.sessionsPerWeek,
    required this.minutesPerSession,
    required this.types,
    required this.goal,
  });

  final Sex sex;
  final int age;
  final int heightCm;
  final double weightKg;
  final int sessionsPerWeek;
  final int minutesPerSession;
  final Set<WorkoutType> types;
  final Goal goal;

  /// Calories burned at rest per day.
  double get bmr =>
      10 * weightKg +
      6.25 * heightCm -
      5 * age +
      (sex == Sex.male ? 5 : -161);

  double get weeklyHours => sessionsPerWeek * minutesPerSession / 60;

  double get activityFactor {
    final h = weeklyHours;
    if (h < 1) return 1.2;
    if (h < 3) return 1.375;
    if (h < 5) return 1.55;
    if (h < 8) return 1.725;
    return 1.9;
  }

  /// Calories burned per day including training and daily movement.
  double get tdee => bmr * activityFactor;

  double get _rawTarget => tdee * (1 + goal.adjust);

  int get _floorKcal => sex == Sex.male ? 1500 : 1200;

  /// True when a weight-loss target was raised to the minimum safe level.
  bool get hitFloor => goal == Goal.cut && _rawTarget < _floorKcal;

  /// Daily calorie target, rounded to the nearest 10.
  int get targetKcal =>
      hitFloor ? _floorKcal : (_rawTarget / 10).round() * 10;

  int get proteinG => (weightKg *
          switch (goal) {
            Goal.cut => 2.0,
            Goal.maintain => 1.6,
            Goal.gain => 1.8,
          })
      .round();

  int get fatG => (targetKcal * 0.25 / 9).round();

  int get carbsG {
    final left = targetKcal - proteinG * 4 - fatG * 9;
    return left <= 0 ? 0 : (left / 4).round();
  }

  HealthProfile copyGoal(Goal newGoal) => HealthProfile(
        sex: sex,
        age: age,
        heightCm: heightCm,
        weightKg: weightKg,
        sessionsPerWeek: sessionsPerWeek,
        minutesPerSession: minutesPerSession,
        types: types,
        goal: newGoal,
      );

  Map<String, dynamic> toJson() => {
        'sex': sex.name,
        'age': age,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'sessions': sessionsPerWeek,
        'minutes': minutesPerSession,
        'types': [for (final t in types) t.name],
        'goal': goal.name,
      };

  factory HealthProfile.fromJson(Map<String, dynamic> j) => HealthProfile(
        sex: Sex.values.byName(j['sex'] as String),
        age: j['age'] as int,
        heightCm: j['heightCm'] as int,
        weightKg: (j['weightKg'] as num).toDouble(),
        sessionsPerWeek: j['sessions'] as int,
        minutesPerSession: j['minutes'] as int,
        types: {
          for (final n in j['types'] as List<dynamic>)
            WorkoutType.values.byName(n as String),
        },
        goal: Goal.values.byName(j['goal'] as String),
      );
}

/// One logged food.
class FoodEntry {
  const FoodEntry({
    required this.id,
    required this.name,
    required this.kcal,
    required this.meal,
    required this.at,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.emoji,
    this.food,
  });

  final String id;

  /// Name in the food list, used to find its photo.
  final String? food;

  /// Picture of the food, when it came from the food list.
  final String? emoji;
  final String name;
  final int kcal;
  final double protein;
  final double carbs;
  final double fat;
  final Meal meal;
  final DateTime at;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kcal': kcal,
        'p': protein,
        'c': carbs,
        'f': fat,
        'meal': meal.name,
        'at': at.toIso8601String(),
        if (emoji != null) 'e': emoji,
        if (food != null) 'fn': food,
      };

  factory FoodEntry.fromJson(Map<String, dynamic> j) => FoodEntry(
        id: j['id'] as String,
        name: j['name'] as String,
        kcal: j['kcal'] as int,
        protein: (j['p'] as num).toDouble(),
        carbs: (j['c'] as num).toDouble(),
        fat: (j['f'] as num).toDouble(),
        meal: Meal.values.byName(j['meal'] as String),
        at: DateTime.parse(j['at'] as String),
        emoji: j['e'] as String?,
        food: j['fn'] as String?,
      );
}

/// 2450 -> "2,450".
String formatInt(int n) => n.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
