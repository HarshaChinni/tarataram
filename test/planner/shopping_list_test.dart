import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/features/planner/shopping_list.dart';

void main() {
  test(
    'adds repeated quantities within the week and omits pantry ingredients',
    () {
      final day = DateTime(2026, 12, 7);
      const recipe = Recipe(
        id: 'rice',
        name: 'Tomato rice',
        ingredients: [
          Ingredient(name: 'Tomato', amount: 2),
          Ingredient(name: 'Rice', amount: 1.5, unit: 'cup'),
          Ingredient(name: 'Salt'),
          Ingredient(name: 'Coriander'),
        ],
      );
      MealPlanEntry entry(String id, DateTime day) => MealPlanEntry(
        id: id,
        recipeId: 'rice',
        day: day,
        slot: MealSlot.lunch,
      );
      final items = shoppingItems(
        recipes: [recipe],
        week: day,
        pantry: 'rice',
        meals: [
          entry('one', day),
          entry('two', day.add(const Duration(days: 3))),
          entry('next-week', day.add(const Duration(days: 7))),
        ],
      );
      expect(items.map((item) => item.ingredient.name), [
        'Coriander',
        'Tomato',
      ]);
      expect(items.first.unmeasured, isTrue);
      expect(items.last.amount, 4);
    },
  );
}
