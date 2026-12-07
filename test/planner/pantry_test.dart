import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/features/planner/pantry.dart';

const _rice = Recipe(
  id: 'plain',
  name: 'Plain rice',
  ingredients: [
    Ingredient(name: 'Rice'),
    Ingredient(name: 'Oil'),
    Ingredient(name: 'Water'),
    Ingredient(name: 'Salt'),
  ],
);

const _tomatoRice = Recipe(
  id: 'tomato-rice',
  name: 'Tomato rice',
  ingredients: [
    Ingredient(name: 'Cooked rice'),
    Ingredient(name: 'Tomato'),
    Ingredient(name: 'Tomato'),
    Ingredient(name: 'Onion'),
  ],
);

void main() {
  test(
    'ranks available pantry recipes using bilingual ingredients and staples',
    () {
      final matches = matchPantry([
        _tomatoRice,
        _rice,
      ], 'బియ్యం, fresh tomatoes');
      expect(matches.map((match) => match.recipe.id), ['plain', 'tomato-rice']);
      expect(matches.first.canCook, isTrue);
      expect(matches.first.requiredCount, 1);
      expect(matches.last.missing.map((ingredient) => ingredient.name), [
        'Cooked rice',
        'Onion',
      ]);
      expect(matches.last.requiredCount, 3);
    },
  );

  test(
    'variety counts a food group once per meal within a Monday-first week',
    () {
      final monday = DateTime(2026, 12, 7);
      expect(mondayOf(DateTime(2026, 12, 13)), monday);
      final meals = [
        MealPlanEntry(
          id: 'a',
          recipeId: 'plain',
          day: monday,
          slot: MealSlot.breakfast,
        ),
        MealPlanEntry(
          id: 'b',
          recipeId: 'tomato-rice',
          day: shiftDay(monday, 6),
          slot: MealSlot.snack,
        ),
        MealPlanEntry(
          id: 'c',
          recipeId: 'tomato-rice',
          day: shiftDay(monday, 7),
          slot: MealSlot.dinner,
        ),
      ];
      final variety = weekVariety(
        meals: meals,
        recipes: [_rice, _tomatoRice],
        week: monday,
      );
      expect(variety[FoodGroup.grains], 2);
      expect(variety[FoodGroup.vegetables], 1);
      expect(variety[FoodGroup.fruit], 0);
    },
  );
}
