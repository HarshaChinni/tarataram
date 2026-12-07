import 'package:tarataram/core/models.dart';

class NutritionPreview {
  const NutritionPreview({
    required this.protein,
    required this.carbohydrates,
    required this.fat,
    required this.known,
    required this.unknown,
  });

  final double protein;
  final double carbohydrates;
  final double fat;
  final int known;
  final List<Ingredient> unknown;
}

NutritionPreview nutritionFor(Recipe recipe) {
  var protein = 0.0;
  var carbs = 0.0;
  var fat = 0.0;
  var known = 0;
  final unknown = <Ingredient>[];
  for (final ingredient in recipe.ingredients) {
    final name = ingredient.name.toLowerCase().trim();
    if (name == 'water' || name == 'salt') {
      known++;
      continue;
    }
    final profile = _lookup[name];
    final unit = ingredient.unit.toLowerCase().trim();
    final amount = ingredient.amount;
    final grams = switch (unit) {
      'g' || 'gram' || 'grams' => 1.0,
      'kg' => 1000.0,
      'cup' || 'cups' => profile?.gramsPerCup,
      _ => null,
    };
    if (amount == null ||
        !amount.isFinite ||
        amount < 0 ||
        profile == null ||
        grams == null) {
      unknown.add(ingredient);
      continue;
    }
    final portion = amount * grams / 100 / recipe.servings.clamp(1, 999);
    protein += profile.protein * portion;
    carbs += profile.carbs * portion;
    fat += profile.fat * portion;
    known++;
  }
  return NutritionPreview(
    protein: protein,
    carbohydrates: carbs,
    fat: fat,
    known: known,
    unknown: unknown,
  );
}

class _Food {
  const _Food(this.protein, this.carbs, this.fat, [this.gramsPerCup]);

  final double protein;
  final double carbs;
  final double fat;
  final double? gramsPerCup;
}

// Rounded generic estimates per 100 g from USDA FoodData Central SR Legacy.
// Plain dry rice 169756, cooked rice 168878, semolina 168933,
// whole-milk plain yogurt 171284, raw tomato 170457.
const _dryRice = _Food(7.13, 79.95, .66, 185);
const _cookedRice = _Food(2.69, 28.17, .28, 158);
const _semolina = _Food(12.68, 72.83, 1.05, 167);
const _yogurt = _Food(3.47, 4.66, 3.25, 245);
const _tomato = _Food(.88, 3.89, .2, 180);

const _lookup = {
  'rice': _dryRice,
  'raw rice': _dryRice,
  'white rice': _dryRice,
  'sona masoori rice': _dryRice,
  'cooked rice': _cookedRice,
  'cooked white rice': _cookedRice,
  'semolina': _semolina,
  'rava': _semolina,
  'sooji': _semolina,
  'curd': _yogurt,
  'yogurt': _yogurt,
  'plain yogurt': _yogurt,
  'tomato': _tomato,
  'tomatoes': _tomato,
};
