/// The food list for the calorie tracker. Every value is per 100 g and
/// approximate: real dishes vary by recipe and cook. Use the Custom tab for
/// exact numbers from a label.
library;

enum FoodCategory {
  kurdish('Kurdish and Iraqi'),
  protein('Meat, fish, eggs'),
  dairy('Dairy'),
  grains('Grains and bread'),
  legumes('Beans and lentils'),
  fruit('Fruit'),
  veg('Vegetables'),
  nuts('Nuts, oils, spreads'),
  sweets('Sweets and snacks'),
  fast('Fast food'),
  drinks('Drinks');

  const FoodCategory(this.label);
  final String label;
}

/// Plate sizes: a regular plate is the food's [FoodItem.plateG].
enum PlateSize {
  small('Small', 0.7),
  regular('Regular', 1.0),
  large('Large', 1.4);

  const PlateSize(this.label, this.factor);
  final String label;
  final double factor;
}

/// Calories and macros for one portion.
class Macros {
  const Macros(this.grams, this.kcal, this.protein, this.carbs, this.fat);

  final double grams;
  final int kcal;
  final double protein;
  final double carbs;
  final double fat;
}

class FoodItem {
  const FoodItem(
    this.name,
    this.emoji,
    this.category,
    this.kcal,
    this.protein,
    this.carbs,
    this.fat, {
    this.unit,
    this.unitG,
    this.plateG,
  });

  final String name;

  /// Picture shown next to the food.
  final String emoji;
  final FoodCategory category;

  /// Per 100 g.
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  /// Countable unit ("egg", "slice", "glass") and the grams in one.
  final String? unit;
  final double? unitG;

  /// Grams on a regular plate or bowl, for dishes.
  final double? plateG;

  bool get hasPlate => plateG != null;
  bool get hasQuantity => unit != null && unitG != null;

  Macros forGrams(double g) => Macros(
        g,
        (kcal * g / 100).round(),
        protein * g / 100,
        carbs * g / 100,
        fat * g / 100,
      );

  Macros forPlate(PlateSize size) => forGrams(plateG! * size.factor);

  Macros forQuantity(double count) => forGrams(unitG! * count);
}

const List<FoodItem> kFoods = [
  FoodItem('Dolma (stuffed vine leaves)', '🥬', FoodCategory.kurdish, 150, 5, 17, 7, unit: 'piece', unitG: 35, plateG: 300),
  FoodItem('Kubba (fried)', '🧆', FoodCategory.kurdish, 250, 11, 25, 12, unit: 'piece', unitG: 90),
  FoodItem('Kubba hamuth (kubba in sour soup)', '🍲', FoodCategory.kurdish, 110, 6, 12, 4),
  FoodItem('Biryani, Iraqi', '🍛', FoodCategory.kurdish, 170, 7, 25, 4.5),
  FoodItem('Timman (rice with oil)', '🍚', FoodCategory.kurdish, 160, 3, 31, 2.5),
  FoodItem('Maraq bamya (okra stew)', '🍲', FoodCategory.kurdish, 70, 3, 7, 3.5),
  FoodItem('Maraq fasolia (white bean stew)', '🍲', FoodCategory.kurdish, 90, 5, 12, 2.5),
  FoodItem('Maraq (vegetable and meat stew)', '🍲', FoodCategory.kurdish, 80, 5, 6, 4),
  FoodItem('Tepsi baytinjan (eggplant bake)', '🍆', FoodCategory.kurdish, 110, 4, 8, 7),
  FoodItem('Kurdish kebab (grilled minced lamb)', '🍢', FoodCategory.kurdish, 250, 18, 2, 19, unit: 'skewer', unitG: 100, plateG: 250),
  FoodItem('Chicken tikka / shish tawook', '🍗', FoodCategory.kurdish, 165, 25, 2, 6, unit: 'skewer', unitG: 90, plateG: 250),
  FoodItem('Lamb tikka', '🍖', FoodCategory.kurdish, 230, 24, 1, 15, unit: 'skewer', unitG: 100, plateG: 250),
  FoodItem('Kebab in samoon bread', '🥙', FoodCategory.kurdish, 250, 13, 25, 11, unit: 'wrap', unitG: 250),
  FoodItem('Tashreeb (bread in lamb stew)', '🍲', FoodCategory.kurdish, 150, 8, 16, 6),
  FoodItem('Quzi (lamb on rice)', '🍛', FoodCategory.kurdish, 200, 12, 22, 7),
  FoodItem('Pacha (head and trotter soup)', '🍲', FoodCategory.kurdish, 120, 12, 1, 8),
  FoodItem('Lentil soup (shorba)', '🥣', FoodCategory.kurdish, 55, 3.5, 8, 1, unit: 'bowl', unitG: 300, plateG: 300),
  FoodItem('Kurdish white cheese', '🧀', FoodCategory.kurdish, 270, 17, 2, 21, unit: 'slice', unitG: 30),
  FoodItem('Mast (Kurdish yogurt)', '🥛', FoodCategory.kurdish, 61, 3.5, 4.7, 3.3, unit: 'bowl', unitG: 245),
  FoodItem('Dew / doogh (yogurt drink)', '🥛', FoodCategory.kurdish, 35, 2, 3, 1.5, unit: 'glass', unitG: 250),
  FoodItem('Jajik (cucumber yogurt)', '🥒', FoodCategory.kurdish, 60, 3, 4, 3.5, unit: 'bowl', unitG: 150),
  FoodItem('Qaymar (clotted cream)', '🧈', FoodCategory.kurdish, 400, 2, 3, 42, unit: 'tbsp', unitG: 15),
  FoodItem('Kurdish nan / tanoor bread', '🫓', FoodCategory.kurdish, 270, 9, 55, 1.5, unit: 'piece', unitG: 120),
  FoodItem('Samoon (Iraqi bread)', '🥖', FoodCategory.kurdish, 270, 9, 53, 2, unit: 'piece', unitG: 90),
  FoodItem('Lahmajun', '🫓', FoodCategory.kurdish, 230, 11, 27, 8, unit: 'piece', unitG: 120),
  FoodItem('Manti', '🥟', FoodCategory.kurdish, 190, 8, 25, 6, unit: 'piece', unitG: 20, plateG: 250),
  FoodItem('Kullera / klecha (date cookie)', '🍪', FoodCategory.kurdish, 400, 6, 60, 15, unit: 'piece', unitG: 30),
  FoodItem('Baklava', '🥮', FoodCategory.kurdish, 430, 6, 45, 26, unit: 'piece', unitG: 40),
  FoodItem('Kunafa', '🍰', FoodCategory.kurdish, 350, 7, 40, 18, unit: 'piece', unitG: 120, plateG: 150),
  FoodItem('Kahi (syrup pastry)', '🥐', FoodCategory.kurdish, 420, 5, 50, 22, unit: 'piece', unitG: 60),
  FoodItem('Zalabia', '🍩', FoodCategory.kurdish, 380, 4, 55, 16, unit: 'piece', unitG: 40),
  FoodItem('Halawa (tahini halva)', '🍬', FoodCategory.kurdish, 520, 12, 50, 30, unit: 'piece', unitG: 30),
  FoodItem('Gaz (nougat)', '🍬', FoodCategory.kurdish, 400, 5, 72, 10, unit: 'piece', unitG: 25),
  FoodItem('Chay with sugar', '🍵', FoodCategory.kurdish, 25, 0, 6.5, 0, unit: 'glass', unitG: 100),
  FoodItem('Torshi (pickles)', '🥒', FoodCategory.kurdish, 15, 0.5, 3, 0.2),
  FoodItem('Sabzi (fresh herbs)', '🌿', FoodCategory.kurdish, 25, 2, 4, 0.5),
  FoodItem('Mulberries (toot)', '🫐', FoodCategory.kurdish, 43, 1.4, 10, 0.4, unit: 'cup', unitG: 140),
  FoodItem('Falafel', '🧆', FoodCategory.kurdish, 333, 13, 32, 18, unit: 'piece', unitG: 17),
  FoodItem('Shawarma wrap, chicken', '🌯', FoodCategory.kurdish, 215, 14, 20, 9, unit: 'wrap', unitG: 250),
  FoodItem('Hummus', '🥣', FoodCategory.kurdish, 166, 8, 14, 10, unit: 'tbsp', unitG: 15),
  FoodItem('Baba ghanoush', '🍆', FoodCategory.kurdish, 130, 2, 8, 10, unit: 'tbsp', unitG: 15),
  FoodItem('Tabbouleh', '🥗', FoodCategory.kurdish, 90, 2, 9, 6),
  FoodItem('Fattoush', '🥗', FoodCategory.kurdish, 85, 2, 11, 4),
  FoodItem('Tahini', '🥜', FoodCategory.kurdish, 595, 17, 21, 54, unit: 'tbsp', unitG: 15),
  FoodItem('Boiled egg', '🥚', FoodCategory.protein, 155, 13, 1.1, 11, unit: 'egg', unitG: 50),
  FoodItem('Fried egg', '🍳', FoodCategory.protein, 196, 14, 0.8, 15, unit: 'egg', unitG: 46),
  FoodItem('Chicken breast, cooked', '🍗', FoodCategory.protein, 165, 31, 0, 3.6),
  FoodItem('Chicken thigh, cooked', '🍗', FoodCategory.protein, 209, 26, 0, 11),
  FoodItem('Beef steak, cooked', '🥩', FoodCategory.protein, 250, 26, 0, 15),
  FoodItem('Lean ground beef, cooked', '🥩', FoodCategory.protein, 217, 26, 0, 12),
  FoodItem('Lamb, cooked', '🍖', FoodCategory.protein, 294, 25, 0, 21),
  FoodItem('Turkey breast', '🍗', FoodCategory.protein, 135, 30, 0, 1),
  FoodItem('Salmon, cooked', '🐟', FoodCategory.protein, 206, 22, 0, 12, unit: 'fillet', unitG: 150),
  FoodItem('Tuna in water', '🐟', FoodCategory.protein, 116, 26, 0, 1, unit: 'can', unitG: 140),
  FoodItem('Cod, cooked', '🐟', FoodCategory.protein, 105, 23, 0, 0.9),
  FoodItem('Sardines, canned', '🐟', FoodCategory.protein, 208, 25, 0, 11, unit: 'can', unitG: 90),
  FoodItem('Shrimp, cooked', '🍤', FoodCategory.protein, 99, 24, 0.2, 0.3),
  FoodItem('Tofu', '🧈', FoodCategory.protein, 76, 8, 1.9, 4.8),
  FoodItem('Beef liver', '🥩', FoodCategory.protein, 175, 27, 4, 5),
  FoodItem('Whey protein', '🥤', FoodCategory.protein, 400, 80, 10, 5, unit: 'scoop', unitG: 30),
  FoodItem('Whole milk', '🥛', FoodCategory.dairy, 61, 3.2, 4.8, 3.3, unit: 'glass', unitG: 244),
  FoodItem('Skim milk', '🥛', FoodCategory.dairy, 34, 3.4, 5, 0.1, unit: 'glass', unitG: 244),
  FoodItem('Greek yogurt, plain', '🥛', FoodCategory.dairy, 59, 10, 3.6, 0.4, unit: 'cup', unitG: 170),
  FoodItem('Yogurt, plain whole', '🥛', FoodCategory.dairy, 61, 3.5, 4.7, 3.3, unit: 'cup', unitG: 245),
  FoodItem('Cheddar cheese', '🧀', FoodCategory.dairy, 403, 25, 1.3, 33, unit: 'slice', unitG: 28),
  FoodItem('Feta cheese', '🧀', FoodCategory.dairy, 264, 14, 4, 21, unit: 'slice', unitG: 30),
  FoodItem('Mozzarella', '🧀', FoodCategory.dairy, 280, 28, 3, 17, unit: 'slice', unitG: 28),
  FoodItem('Cottage cheese', '🧀', FoodCategory.dairy, 98, 11, 3.4, 4.3, unit: 'cup', unitG: 225),
  FoodItem('Labneh', '🥛', FoodCategory.dairy, 160, 6, 4, 13, unit: 'tbsp', unitG: 20),
  FoodItem('Butter', '🧈', FoodCategory.dairy, 717, 0.9, 0.1, 81, unit: 'tbsp', unitG: 14),
  FoodItem('Ice cream', '🍨', FoodCategory.dairy, 207, 3.5, 24, 11, unit: 'scoop', unitG: 66),
  FoodItem('Kefir', '🥛', FoodCategory.dairy, 41, 3.3, 4.5, 1, unit: 'glass', unitG: 244),
  FoodItem('White rice, cooked', '🍚', FoodCategory.grains, 130, 2.7, 28, 0.3, unit: 'cup', unitG: 158, plateG: 250),
  FoodItem('Brown rice, cooked', '🍚', FoodCategory.grains, 123, 2.7, 26, 1, unit: 'cup', unitG: 195, plateG: 250),
  FoodItem('Bulgur, cooked', '🍚', FoodCategory.grains, 83, 3, 19, 0.2, unit: 'cup', unitG: 182, plateG: 200),
  FoodItem('Pasta, cooked', '🍝', FoodCategory.grains, 158, 5.8, 31, 0.9, unit: 'cup', unitG: 140, plateG: 250),
  FoodItem('Couscous, cooked', '🍚', FoodCategory.grains, 112, 3.8, 23, 0.2, unit: 'cup', unitG: 157, plateG: 200),
  FoodItem('Quinoa, cooked', '🍚', FoodCategory.grains, 120, 4.4, 21, 1.9, unit: 'cup', unitG: 185, plateG: 200),
  FoodItem('Oats, dry', '🥣', FoodCategory.grains, 389, 17, 66, 7, unit: 'serving', unitG: 40),
  FoodItem('Oatmeal, cooked', '🥣', FoodCategory.grains, 71, 2.5, 12, 1.5, unit: 'bowl', unitG: 234),
  FoodItem('White bread', '🍞', FoodCategory.grains, 265, 9, 49, 3.2, unit: 'slice', unitG: 30),
  FoodItem('Whole wheat bread', '🍞', FoodCategory.grains, 247, 13, 41, 3.4, unit: 'slice', unitG: 32),
  FoodItem('Pita bread', '🫓', FoodCategory.grains, 275, 9, 56, 1.2, unit: 'piece', unitG: 60),
  FoodItem('Tortilla wrap', '🫓', FoodCategory.grains, 310, 8, 51, 8, unit: 'piece', unitG: 45),
  FoodItem('Cornflakes', '🥣', FoodCategory.grains, 357, 7, 84, 0.4, unit: 'bowl', unitG: 30),
  FoodItem('Granola', '🥣', FoodCategory.grains, 471, 10, 64, 20, unit: 'serving', unitG: 40),
  FoodItem('Potato, baked', '🥔', FoodCategory.grains, 93, 2.5, 21, 0.1, unit: 'piece', unitG: 173),
  FoodItem('Potato, boiled', '🥔', FoodCategory.grains, 87, 1.9, 20, 0.1, unit: 'piece', unitG: 150),
  FoodItem('Sweet potato, baked', '🍠', FoodCategory.grains, 90, 2, 21, 0.2, unit: 'piece', unitG: 130),
  FoodItem('French fries', '🍟', FoodCategory.grains, 312, 3.4, 41, 15),
  FoodItem('Lentils, cooked', '🫘', FoodCategory.legumes, 116, 9, 20, 0.4, unit: 'cup', unitG: 198, plateG: 250),
  FoodItem('Chickpeas, cooked', '🫘', FoodCategory.legumes, 164, 8.9, 27, 2.6, unit: 'cup', unitG: 164, plateG: 200),
  FoodItem('Kidney beans, cooked', '🫘', FoodCategory.legumes, 127, 8.7, 23, 0.5, unit: 'cup', unitG: 177, plateG: 250),
  FoodItem('White beans, cooked', '🫘', FoodCategory.legumes, 139, 9.7, 25, 0.4, unit: 'cup', unitG: 179, plateG: 250),
  FoodItem('Broad beans (fava), cooked', '🫘', FoodCategory.legumes, 110, 7.6, 19, 0.4, unit: 'cup', unitG: 170, plateG: 250),
  FoodItem('Green peas, cooked', '🫛', FoodCategory.legumes, 84, 5.4, 15, 0.2, unit: 'cup', unitG: 160),
  FoodItem('Apple', '🍎', FoodCategory.fruit, 52, 0.3, 14, 0.2, unit: 'piece', unitG: 182),
  FoodItem('Banana', '🍌', FoodCategory.fruit, 89, 1.1, 23, 0.3, unit: 'piece', unitG: 118),
  FoodItem('Orange', '🍊', FoodCategory.fruit, 47, 0.9, 12, 0.1, unit: 'piece', unitG: 131),
  FoodItem('Grapes', '🍇', FoodCategory.fruit, 69, 0.7, 18, 0.2, unit: 'cup', unitG: 150),
  FoodItem('Watermelon', '🍉', FoodCategory.fruit, 30, 0.6, 7.6, 0.2, unit: 'slice', unitG: 280),
  FoodItem('Melon', '🍈', FoodCategory.fruit, 34, 0.8, 8, 0.2, unit: 'slice', unitG: 200),
  FoodItem('Pomegranate seeds', '🍎', FoodCategory.fruit, 83, 1.7, 19, 1.2, unit: 'cup', unitG: 174),
  FoodItem('Dates (Medjool)', '🌴', FoodCategory.fruit, 277, 1.8, 75, 0.2, unit: 'piece', unitG: 24),
  FoodItem('Figs, fresh', '🍑', FoodCategory.fruit, 74, 0.8, 19, 0.3, unit: 'piece', unitG: 50),
  FoodItem('Figs, dried', '🍑', FoodCategory.fruit, 249, 3.3, 64, 0.9, unit: 'piece', unitG: 19),
  FoodItem('Strawberries', '🍓', FoodCategory.fruit, 32, 0.7, 7.7, 0.3, unit: 'cup', unitG: 150),
  FoodItem('Mango', '🥭', FoodCategory.fruit, 60, 0.8, 15, 0.4, unit: 'cup', unitG: 165),
  FoodItem('Pear', '🍐', FoodCategory.fruit, 57, 0.4, 15, 0.1, unit: 'piece', unitG: 178),
  FoodItem('Peach', '🍑', FoodCategory.fruit, 39, 0.9, 9.5, 0.3, unit: 'piece', unitG: 150),
  FoodItem('Apricot', '🍑', FoodCategory.fruit, 48, 1.4, 11, 0.4, unit: 'piece', unitG: 35),
  FoodItem('Cherries', '🍒', FoodCategory.fruit, 63, 1, 16, 0.2, unit: 'cup', unitG: 138),
  FoodItem('Pineapple', '🍍', FoodCategory.fruit, 50, 0.5, 13, 0.1, unit: 'cup', unitG: 165),
  FoodItem('Raisins', '🍇', FoodCategory.fruit, 299, 3.1, 79, 0.5, unit: 'serving', unitG: 28),
  FoodItem('Avocado', '🥑', FoodCategory.fruit, 160, 2, 9, 15, unit: 'half', unitG: 100),
  FoodItem('Kiwi', '🥝', FoodCategory.fruit, 61, 1.1, 15, 0.5, unit: 'piece', unitG: 75),
  FoodItem('Tomato', '🍅', FoodCategory.veg, 18, 0.9, 3.9, 0.2, unit: 'piece', unitG: 123),
  FoodItem('Cucumber', '🥒', FoodCategory.veg, 15, 0.7, 3.6, 0.1, unit: 'piece', unitG: 200),
  FoodItem('Lettuce', '🥬', FoodCategory.veg, 15, 1.4, 2.9, 0.2, unit: 'bowl', unitG: 72),
  FoodItem('Carrot', '🥕', FoodCategory.veg, 41, 0.9, 10, 0.2, unit: 'piece', unitG: 61),
  FoodItem('Onion', '🧅', FoodCategory.veg, 40, 1.1, 9.3, 0.1, unit: 'piece', unitG: 110),
  FoodItem('Eggplant, cooked', '🍆', FoodCategory.veg, 35, 0.8, 8.7, 0.2, unit: 'cup', unitG: 99),
  FoodItem('Okra, cooked', '🥬', FoodCategory.veg, 22, 1.9, 4.5, 0.2, unit: 'cup', unitG: 160),
  FoodItem('Spinach, cooked', '🥬', FoodCategory.veg, 23, 3, 3.8, 0.3, unit: 'cup', unitG: 180),
  FoodItem('Broccoli, cooked', '🥦', FoodCategory.veg, 35, 2.4, 7.2, 0.4, unit: 'cup', unitG: 156),
  FoodItem('Cauliflower, cooked', '🥦', FoodCategory.veg, 25, 1.9, 5, 0.3, unit: 'cup', unitG: 124),
  FoodItem('Bell pepper', '🫑', FoodCategory.veg, 31, 1, 6, 0.3, unit: 'piece', unitG: 120),
  FoodItem('Zucchini', '🥒', FoodCategory.veg, 17, 1.2, 3.1, 0.3, unit: 'piece', unitG: 196),
  FoodItem('Cabbage', '🥬', FoodCategory.veg, 25, 1.3, 6, 0.1, unit: 'cup', unitG: 89),
  FoodItem('Corn, cooked', '🌽', FoodCategory.veg, 96, 3.4, 21, 1.5, unit: 'piece', unitG: 100),
  FoodItem('Mushrooms', '🍄', FoodCategory.veg, 22, 3.1, 3.3, 0.3, unit: 'cup', unitG: 70),
  FoodItem('Olives', '🫒', FoodCategory.veg, 115, 0.8, 6, 11, unit: 'piece', unitG: 4),
  FoodItem('Almonds', '🥜', FoodCategory.nuts, 579, 21, 22, 50, unit: 'serving', unitG: 28),
  FoodItem('Walnuts', '🥜', FoodCategory.nuts, 654, 15, 14, 65, unit: 'serving', unitG: 28),
  FoodItem('Pistachios', '🥜', FoodCategory.nuts, 560, 20, 28, 45, unit: 'serving', unitG: 28),
  FoodItem('Peanuts', '🥜', FoodCategory.nuts, 567, 26, 16, 49, unit: 'serving', unitG: 28),
  FoodItem('Cashews', '🥜', FoodCategory.nuts, 553, 18, 30, 44, unit: 'serving', unitG: 28),
  FoodItem('Sunflower seeds', '🌻', FoodCategory.nuts, 584, 21, 20, 51, unit: 'serving', unitG: 28),
  FoodItem('Chia seeds', '🌱', FoodCategory.nuts, 486, 17, 42, 31, unit: 'tbsp', unitG: 12),
  FoodItem('Peanut butter', '🥜', FoodCategory.nuts, 588, 25, 20, 50, unit: 'tbsp', unitG: 16),
  FoodItem('Olive oil', '🫒', FoodCategory.nuts, 884, 0, 0, 100, unit: 'tbsp', unitG: 13.5),
  FoodItem('Ghee', '🧈', FoodCategory.nuts, 900, 0, 0, 100, unit: 'tbsp', unitG: 13),
  FoodItem('Honey', '🍯', FoodCategory.nuts, 304, 0.3, 82, 0, unit: 'tbsp', unitG: 21),
  FoodItem('Sugar', '🍬', FoodCategory.nuts, 387, 0, 100, 0, unit: 'tsp', unitG: 4),
  FoodItem('Jam', '🍓', FoodCategory.nuts, 250, 0.4, 65, 0.1, unit: 'tbsp', unitG: 20),
  FoodItem('Chocolate spread', '🍫', FoodCategory.nuts, 540, 6, 58, 31, unit: 'tbsp', unitG: 20),
  FoodItem('Dark chocolate', '🍫', FoodCategory.sweets, 546, 5, 61, 31, unit: 'piece', unitG: 10),
  FoodItem('Milk chocolate bar', '🍫', FoodCategory.sweets, 535, 8, 59, 30, unit: 'piece', unitG: 43),
  FoodItem('Cookie / biscuit', '🍪', FoodCategory.sweets, 480, 6, 65, 22, unit: 'piece', unitG: 12),
  FoodItem('Cake slice', '🍰', FoodCategory.sweets, 350, 4, 50, 15, unit: 'slice', unitG: 80),
  FoodItem('Croissant', '🥐', FoodCategory.sweets, 406, 8, 46, 21, unit: 'piece', unitG: 57),
  FoodItem('Donut', '🍩', FoodCategory.sweets, 452, 5, 51, 25, unit: 'piece', unitG: 60),
  FoodItem('Potato chips', '🥔', FoodCategory.sweets, 536, 7, 53, 35, unit: 'bag', unitG: 28),
  FoodItem('Popcorn', '🍿', FoodCategory.sweets, 387, 13, 78, 4.5, unit: 'cup', unitG: 8),
  FoodItem('Protein bar', '🍫', FoodCategory.sweets, 380, 30, 35, 12, unit: 'piece', unitG: 60),
  FoodItem('Cheeseburger', '🍔', FoodCategory.fast, 250, 13, 30, 9, unit: 'piece', unitG: 119),
  FoodItem('Pizza, cheese', '🍕', FoodCategory.fast, 266, 11, 33, 10, unit: 'slice', unitG: 107),
  FoodItem('Fried chicken', '🍗', FoodCategory.fast, 280, 20, 10, 17, unit: 'piece', unitG: 100),
  FoodItem('Chicken nuggets', '🍗', FoodCategory.fast, 296, 15, 17, 18, unit: 'piece', unitG: 18),
  FoodItem('Doner kebab', '🥙', FoodCategory.fast, 215, 15, 6, 14),
  FoodItem('Hot dog', '🌭', FoodCategory.fast, 290, 10, 18, 20, unit: 'piece', unitG: 100),
  FoodItem('Water', '💧', FoodCategory.drinks, 0, 0, 0, 0, unit: 'glass', unitG: 250),
  FoodItem('Tea, no sugar', '🍵', FoodCategory.drinks, 1, 0, 0.3, 0, unit: 'glass', unitG: 240),
  FoodItem('Coffee, black', '☕', FoodCategory.drinks, 1, 0.1, 0, 0, unit: 'cup', unitG: 240),
  FoodItem('Coffee with milk and sugar', '☕', FoodCategory.drinks, 40, 1.5, 6, 1.2, unit: 'cup', unitG: 200),
  FoodItem('Orange juice', '🧃', FoodCategory.drinks, 45, 0.7, 10, 0.2, unit: 'glass', unitG: 248),
  FoodItem('Cola', '🥤', FoodCategory.drinks, 42, 0, 10.6, 0, unit: 'can', unitG: 330),
  FoodItem('Energy drink', '🥤', FoodCategory.drinks, 45, 0, 11, 0, unit: 'can', unitG: 250),
  FoodItem('Sports drink', '🥤', FoodCategory.drinks, 26, 0, 6.4, 0, unit: 'bottle', unitG: 500),
  FoodItem('Fruit smoothie', '🥤', FoodCategory.drinks, 55, 1, 13, 0.3, unit: 'glass', unitG: 300),
];
