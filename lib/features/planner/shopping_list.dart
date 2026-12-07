import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/ui.dart';
import 'package:tarataram/features/cookbook/presentation.dart';

import 'pantry.dart';

class ShoppingItem {
  const ShoppingItem(this.ingredient, this.amount, this.unmeasured);

  final Ingredient ingredient;
  final double? amount;
  final bool unmeasured;
}

List<ShoppingItem> shoppingItems({
  required Iterable<Recipe> recipes,
  required Iterable<MealPlanEntry> meals,
  required DateTime week,
  String pantry = '',
}) {
  final start = mondayOf(week);
  final end = shiftDay(start, 7);
  final matching = {
    for (final match in matchPantry(recipes, pantry)) match.recipe.id: match,
  };
  final grouped = <(String, String), ShoppingItem>{};
  String name(Ingredient item) =>
      (item.name.trim().isEmpty ? item.teluguName : item.name)
          .trim()
          .toLowerCase();
  for (final meal in meals) {
    final day = calendarDay(meal.day);
    if (day.isBefore(start) || !day.isBefore(end)) continue;
    final match = matching[meal.recipeId];
    if (match == null) continue;
    final missing = match.missing.map(name).toSet();
    for (final ingredient in match.recipe.ingredients.where(
      (item) => missing.contains(name(item)),
    )) {
      final key = (name(ingredient), ingredient.unit.trim().toLowerCase());
      final previous = grouped[key];
      final amount = ingredient.amount;
      grouped[key] = ShoppingItem(
        previous?.ingredient ?? ingredient,
        amount == null ? previous?.amount : (previous?.amount ?? 0) + amount,
        amount == null || (previous?.unmeasured ?? false),
      );
    }
  }
  return grouped.values.toList()
    ..sort((a, b) => name(a.ingredient).compareTo(name(b.ingredient)));
}

class ShoppingListPage extends StatelessWidget {
  const ShoppingListPage({super.key, required this.items});
  final List<ShoppingItem> items;

  String _item(BuildContext context, ShoppingItem item) {
    final label = localized(
      context,
      item.ingredient.name,
      item.ingredient.teluguName,
    );
    final parts = [
      if (item.amount != null) kitchenQuantity(item.amount!),
      if (item.ingredient.unit.isNotEmpty && item.amount != null)
        unitLabel(context, item.ingredient.unit),
      label,
    ];
    if (item.unmeasured && item.amount != null) {
      parts.add(tr(context, '+ more to taste', '+ రుచికి సరిపడా'));
    }
    return parts.join(' ');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'Shopping list', 'కొనుగోలు జాబితా')),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (items.isEmpty)
            Text(
              tr(
                context,
                'Your pantry covers this week’s meals.',
                'ఈ వారం వంటలకు కావలసినవి మీ వద్ద ఉన్నాయి.',
              ),
            )
          else ...[
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(
                    text: items
                        .map((item) => '• ${_item(context, item)}')
                        .join('\n'),
                  ),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        tr(
                          context,
                          'Shopping list copied.',
                          'జాబితా కాపీ అయింది.',
                        ),
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.copy_outlined),
              label: Text(tr(context, 'Copy list', 'జాబితాను కాపీ చేయండి')),
            ),
            const SizedBox(height: 8),
            for (final item in items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.circle_outlined, size: 16),
                title: Text(_item(context, item)),
              ),
          ],
        ],
      ),
    ),
  );
}
