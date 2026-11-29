/// Real food photos from Wikipedia, fetched when a food is shown.
///
/// The app asks Wikipedia's summary service for the page picture of a food
/// (for example "Dolma"). Pictures come from Wikipedia and Wikimedia Commons
/// under their own free licenses. When a food has no page, the lookup fails,
/// or the person is offline, the app shows the emoji instead.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

/// A picture found for a food.
class FoodPhoto {
  const FoodPhoto({required this.url, required this.page});

  /// Picture address (a small thumbnail).
  final String url;

  /// The Wikipedia page the picture comes from.
  final String page;
}

/// Wikipedia page titles that differ from the food's own name. Foods not
/// listed use their name up to the first comma, bracket or slash.
const Map<String, String> kFoodWiki = {
  'Dolma (stuffed vine leaves)': 'Dolma',
  'Kubba (fried)': 'Kibbeh',
  'Kurdish kebab (grilled minced lamb)': 'Kebab',
  'Chicken tikka / shish tawook': 'Shish taouk',
  'Lamb tikka': 'Tikka',
  'Kurdish nan / tanoor bread': 'Naan',
  'Samoon (Iraqi bread)': 'Samoon',
  'Lahmajun': 'Lahmacun',
  'Kunafa': 'Knafeh',
  'Zalabia': 'Zlebia',
  'Halawa (tahini halva)': 'Halva',
  'Gaz (nougat)': 'Gaz (confection)',
  'Chay with sugar': 'Tea',
  'Mast (Kurdish yogurt)': 'Yogurt',
  'Dew / doogh (yogurt drink)': 'Doogh',
  'Jajik (cucumber yogurt)': 'Cacık',
  'Qaymar (clotted cream)': 'Kaymak',
  'Mulberries (toot)': 'Mulberry',
  'Shawarma wrap, chicken': 'Shawarma',
  'Beef steak, cooked': 'Steak',
  'Lean ground beef, cooked': 'Ground beef',
  'Lamb, cooked': 'Lamb and mutton',
  'Turkey breast': 'Turkey as food',
  'Salmon, cooked': 'Salmon as food',
  'Tuna in water': 'Tuna',
  'Sardines, canned': 'Sardine',
  'Shrimp, cooked': 'Shrimp and prawn as food',
  'Beef liver': 'Liver (food)',
  'Whole milk': 'Milk',
  'Skim milk': 'Skimmed milk',
  'Greek yogurt, plain': 'Strained yogurt',
  'Yogurt, plain whole': 'Yogurt',
  'Feta cheese': 'Feta',
  'Whole wheat bread': 'Whole-wheat bread',
  'Pita bread': 'Pita',
  'Tortilla wrap': 'Tortilla',
  'Cornflakes': 'Corn flakes',
  'Potato, baked': 'Baked potato',
  'Potato, boiled': 'Boiled potato',
  'Oats, dry': 'Oat',
  'Lentils, cooked': 'Lentil',
  'Chickpeas, cooked': 'Chickpea',
  'Kidney beans, cooked': 'Kidney bean',
  'White beans, cooked': 'Navy bean',
  'Broad beans (fava), cooked': 'Vicia faba',
  'Green peas, cooked': 'Pea',
  'Grapes': 'Grape',
  'Dates (Medjool)': 'Medjool',
  'Figs, fresh': 'Ficus carica',
  'Figs, dried': 'Ficus carica',
  'Strawberries': 'Strawberry',
  'Raisins': 'Raisin',
  'Kiwi': 'Kiwifruit',
  'Corn, cooked': 'Sweet corn',
  'Mushrooms': 'Edible mushroom',
  'Olives': 'Olive',
  'Almonds': 'Almond',
  'Walnuts': 'Walnut',
  'Pistachios': 'Pistachio',
  'Peanuts': 'Peanut',
  'Cashews': 'Cashew',
  'Sunflower seeds': 'Sunflower seed',
  'Chia seeds': 'Chia',
  'Milk chocolate bar': 'Milk chocolate',
  'Cake slice': 'Cake',
  'Donut': 'Doughnut',
  'Potato chips': 'Potato chip',
  'Pizza, cheese': 'Pizza',
  'Chicken nuggets': 'Chicken nugget',
  'Tea, no sugar': 'Tea',
  'Coffee, black': 'Coffee',
  'Coffee with milk and sugar': 'Coffee',
  'Fruit smoothie': 'Smoothie',
  'Eggplant, cooked': 'Eggplant',
  'Okra, cooked': 'Okra',
  'Spinach, cooked': 'Spinach',
  'Broccoli, cooked': 'Broccoli',
  'Cauliflower, cooked': 'Cauliflower',
  'Pomegranate seeds': 'Pomegranate',
};

/// The Wikipedia page to look up for [foodName].
String wikiTitleFor(String foodName) {
  final override = kFoodWiki[foodName];
  if (override != null) return override;
  return foodName.split(RegExp(r',| \(| /')).first.trim();
}

class FoodPhotoService {
  /// A service that asks Wikipedia through [client]. With a null client it
  /// never looks anything up (used in tests and offline builds).
  FoodPhotoService({this.client});

  static FoodPhotoService instance = FoodPhotoService(client: http.Client());

  final http.Client? client;
  final Map<String, Future<FoodPhoto?>> _cache = {};

  /// The picture for [foodName], or null when there is none.
  Future<FoodPhoto?> lookup(String foodName) {
    if (client == null) return Future.value();
    final title = wikiTitleFor(foodName);
    return _cache.putIfAbsent(title, () => _fetch(title));
  }

  Future<FoodPhoto?> _fetch(String title) async {
    try {
      final uri = Uri.parse(
        'https://en.wikipedia.org/api/rest_v1/page/summary/'
        '${Uri.encodeComponent(title.replaceAll(' ', '_'))}',
      );
      final r = await client!.get(uri).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return null;
      return parseSummary(utf8.decode(r.bodyBytes));
    } on Object {
      return null;
    }
  }

  /// Reads a Wikipedia summary reply. Returns null for pages without a
  /// picture and for disambiguation pages.
  static FoodPhoto? parseSummary(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      if (j['type'] != 'standard') return null;
      final url = (j['thumbnail'] as Map<String, dynamic>?)?['source'];
      if (url is! String || !url.startsWith('https://')) return null;
      final page = (((j['content_urls'] as Map<String, dynamic>?)?['desktop']
              as Map<String, dynamic>?)?['page'] as String?) ??
          'https://en.wikipedia.org';
      return FoodPhoto(url: url, page: page);
    } on Object {
      return null;
    }
  }
}
