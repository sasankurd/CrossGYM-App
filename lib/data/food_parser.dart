import 'food_catalog.dart';
import 'nutrition.dart';

/// Turns a sentence like "two boiled eggs and a plate of rice for lunch"
/// into foods from the catalog. Plain word matching, no AI: it can pick a
/// wrong food, so the app always shows the result for review first.

enum PortionKind { grams, plate, count }

/// How much of a food was said.
class Portion {
  const Portion(this.kind, this.amount, [this.size = PlateSize.regular]);

  final PortionKind kind;

  /// Grams, number of plates, or number of units.
  final double amount;
  final PlateSize size;

  Macros macros(FoodItem f) {
    switch (kind) {
      case PortionKind.grams:
        return f.forGrams(amount);
      case PortionKind.plate:
        return f.hasPlate
            ? f.forGrams(f.plateG! * size.factor * amount)
            : f.forGrams(250 * size.factor * amount);
      case PortionKind.count:
        if (f.hasQuantity) return f.forQuantity(amount);
        if (f.hasPlate) return f.forGrams(f.plateG! * amount);
        return f.forGrams(100 * amount);
    }
  }

  String label(FoodItem f) {
    String n(double v) =>
        v == v.roundToDouble() ? v.round().toString() : v.toString();
    switch (kind) {
      case PortionKind.grams:
        return '${n(amount)} g';
      case PortionKind.plate:
        return '${n(amount)} ${size.label.toLowerCase()} plate'
            '${amount > 1 ? 's' : ''}';
      case PortionKind.count:
        if (f.hasQuantity) {
          return '${n(amount)} ${f.unit}${amount > 1 ? 's' : ''}';
        }
        if (f.hasPlate) return '${n(amount)} regular plate';
        return '${n(amount * 100)} g (standard portion)';
    }
  }
}

/// One food found in the sentence.
class ParsedFood {
  ParsedFood({
    required this.heard,
    required this.food,
    required this.portion,
    required this.alternatives,
  });

  /// The words this food came from.
  final String heard;
  FoodItem food;
  final Portion portion;

  /// Other catalog foods that also fit the words, best first.
  final List<FoodItem> alternatives;

  Macros get macros => portion.macros(food);
  String get portionLabel => portion.label(food);
}

class ParsedMeal {
  const ParsedMeal(this.foods, this.unknown, this.meal);

  final List<ParsedFood> foods;

  /// Pieces of the sentence that matched no food.
  final List<String> unknown;

  /// A meal named in the sentence ("for lunch"), if any.
  final Meal? meal;
}

const _numberWords = <String, double>{
  'a': 1, 'an': 1, 'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
  'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10, 'half': 0.5,
  'couple': 2,
};

const _filler = {
  'i', 'had', 'ate', 'eat', 'eaten', 'have', 'a', 'an', 'the', 'of', 'some',
  'my', 'for', 'breakfast', 'lunch', 'dinner', 'snack', 'snacks', 'today',
  'just', 'small', 'large', 'big', 'regular', 'medium', 'plate', 'bowl',
  'glass', 'cup', 'piece', 'slice', 'gram', 'grams', 'g', 'kg', 'add',
  'log', 'to', 'in', 'me', 'please', 'half', 'couple',
};

List<String> _words(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9. ]'), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map(_stem)
    .toList();

String _stem(String w) {
  if (w.length > 4 && w.endsWith('ies')) return '${w.substring(0, w.length - 3)}y';
  if (w.length > 3 && w.endsWith('es') && (w.endsWith('ches') || w.endsWith('shes') || w.endsWith('oes'))) {
    return w.substring(0, w.length - 2);
  }
  if (w.length > 3 && w.endsWith('s') && !w.endsWith('ss')) {
    return w.substring(0, w.length - 1);
  }
  return w;
}

final Map<FoodItem, List<String>> _coreCache = {};

/// Words of the food's own name, before any bracket.
List<String> _core(FoodItem f) => _coreCache.putIfAbsent(f, () {
      final base = f.name.split('(').first;
      return _words(base.replaceAll('/', ' '))
          .where((w) => !_filler.contains(w) && w != 'cooked')
          .toList();
    });

/// Best catalog matches for [words], best first (empty when none).
List<FoodItem> _match(List<String> words) {
  final set = words.where((w) => !_filler.contains(w)).toSet();
  if (set.isEmpty) return const [];
  final scored = <(FoodItem, int, double)>[];
  for (final f in kFoods) {
    final core = _core(f);
    if (core.isEmpty) continue;
    final hit = core.where(set.contains).length;
    if (hit == 0) continue;
    scored.add((f, hit, hit / core.length));
  }
  scored.sort((a, b) {
    var c = b.$3.compareTo(a.$3);
    if (c != 0) return c;
    c = b.$2.compareTo(a.$2);
    if (c != 0) return c;
    return a.$1.name.length.compareTo(b.$1.name.length);
  });
  return [for (final s in scored.take(6)) s.$1];
}

final _gramRe = RegExp(
    r'(\d+(?:\.\d+)?)\s*(kilograms?|kgs?|grams?|gr|g)\b');

Portion _portionFor(String segment, List<String> words) {
  final gram = _gramRe.firstMatch(segment.toLowerCase());
  if (gram != null) {
    var g = double.parse(gram.group(1)!);
    if (gram.group(2)!.startsWith('k')) g *= 1000;
    return Portion(PortionKind.grams, g);
  }
  double? count;
  for (final raw in segment.toLowerCase().split(RegExp(r'[^a-z0-9.]+'))) {
    final d = double.tryParse(raw);
    if (d != null) {
      count = d;
      break;
    }
    final w = _numberWords[raw];
    if (w != null) {
      count = w;
      break;
    }
  }
  final lower = segment.toLowerCase();
  if (lower.contains('plate') || lower.contains('bowl')) {
    final size = lower.contains('small')
        ? PlateSize.small
        : (lower.contains('large') || lower.contains('big'))
            ? PlateSize.large
            : PlateSize.regular;
    return Portion(PortionKind.plate, count ?? 1, size);
  }
  return Portion(PortionKind.count, count ?? 1);
}

/// Reads [sentence] and returns the foods it mentions.
ParsedMeal parseMeal(String sentence) {
  final lower = sentence.toLowerCase();
  Meal? meal;
  for (final m in Meal.values) {
    final key = m == Meal.snack ? 'snack' : m.name;
    if (lower.contains(key)) meal = m;
  }
  final segments = lower
      .split(RegExp(r'\s*(?:,|;|\band\b|\bwith\b|\bplus\b|\bthen\b)\s*'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty);
  final foods = <ParsedFood>[];
  final unknown = <String>[];
  for (final seg in segments) {
    final words = _words(seg);
    final found = _match(words);
    if (found.isEmpty) {
      if (words.any((w) => !_filler.contains(w) && double.tryParse(w) == null &&
          !_numberWords.containsKey(w))) {
        unknown.add(seg);
      }
      continue;
    }
    foods.add(ParsedFood(
      heard: seg,
      food: found.first,
      portion: _portionFor(seg, words),
      alternatives: found.skip(1).toList(),
    ));
  }
  return ParsedMeal(foods, unknown, meal);
}
