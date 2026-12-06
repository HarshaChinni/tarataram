import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/ui.dart';

class CookbookWidth extends StatelessWidget {
  const CookbookWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: child,
        ),
      ),
    );
  }
}

bool matchesRecipe(Recipe recipe, String query) {
  final terms = query.trim().toLowerCase().split(RegExp(r'\s+'));
  final searchable = [
    recipe.name,
    recipe.teluguName,
    recipe.category,
    recipe.story,
    recipe.notes,
    ...recipe.tags,
    ...recipe.lovedBy,
  ].join(' ').toLowerCase();
  return terms.every(searchable.contains);
}

String categoryLabel(BuildContext context, String category) {
  return switch (category.trim().toLowerCase()) {
    'rice' => tr(context, 'Rice', 'అన్నం'),
    'breakfast' => tr(context, 'Breakfast', 'అల్పాహారం'),
    'lunch' => tr(context, 'Lunch', 'మధ్యాహ్న భోజనం'),
    'dinner' => tr(context, 'Dinner', 'రాత్రి భోజనం'),
    'snack' || 'snacks' => tr(context, 'Snacks', 'చిరుతిండి'),
    'main' => tr(context, 'Main', 'ప్రధాన వంటకం'),
    'side' => tr(context, 'Side', 'పక్క వంటకం'),
    'sweet' || 'sweets' => tr(context, 'Sweets', 'తీపి వంటకాలు'),
    'dal' => tr(context, 'Dal', 'పప్పు'),
    'tiffin' => tr(context, 'Tiffin', 'టిఫిన్'),
    _ => category,
  };
}

String roleLabel(BuildContext context, IngredientRole role) => switch (role) {
  IngredientRole.tempering => tr(context, 'Tempering', 'తాలింపు'),
  IngredientRole.masalaBase => tr(context, 'Masala base', 'మసాలా'),
  IngredientRole.main => tr(context, 'Main', 'ప్రధాన పదార్థాలు'),
  IngredientRole.finish => tr(context, 'Finish', 'చివర్లో'),
  IngredientRole.garnish => tr(context, 'Garnish', 'అలంకరణ'),
};

String moodLabel(BuildContext context, Mood mood) => switch (mood) {
  Mood.makeAgain => tr(context, 'Make again', 'మళ్లీ చేయాలి'),
  Mood.tweakFirst => tr(context, 'Tweak first', 'ముందు మార్చాలి'),
  Mood.skip => tr(context, 'Skip', 'వదిలేయండి'),
};

const _fractions = {
  '⅛': 1 / 8,
  '⅙': 1 / 6,
  '⅕': 1 / 5,
  '¼': 1 / 4,
  '⅓': 1 / 3,
  '⅜': 3 / 8,
  '⅖': 2 / 5,
  '½': 1 / 2,
  '⅗': 3 / 5,
  '⅝': 5 / 8,
  '⅔': 2 / 3,
  '¾': 3 / 4,
  '⅘': 4 / 5,
  '⅚': 5 / 6,
  '⅞': 7 / 8,
};

String kitchenQuantity(double value) {
  if (!value.isFinite || value < 0) return '';
  final whole = value.floor();
  final remainder = value - whole;
  if (remainder < .001 || remainder > .999) return value.round().toString();
  for (final entry in _fractions.entries) {
    if ((entry.value - remainder).abs() < .008) {
      return '${whole == 0 ? '' : whole}${entry.key}';
    }
  }
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

String unitLabel(BuildContext context, String unit) {
  return switch (unit.toLowerCase().trim()) {
    'cup' || 'cups' => tr(context, unit, 'కప్పు'),
    'tsp' || 'teaspoon' => tr(context, unit, 'టీ స్పూన్'),
    'tbsp' || 'tablespoon' => tr(context, unit, 'టేబుల్ స్పూన్'),
    'pinch' => tr(context, unit, 'చిటికెడు'),
    'g' || 'gram' || 'grams' => tr(context, unit, 'గ్రా'),
    'ml' => tr(context, unit, 'మి.లీ'),
    _ => unit,
  };
}

String vesselLabel(BuildContext context, String vessel) {
  return switch (vessel.toLowerCase().trim()) {
    'pressure cooker' || 'cooker' => tr(context, vessel, 'ప్రెషర్ కుక్కర్'),
    'kadai' || 'pan' => tr(context, vessel, 'బాణలి'),
    'tadka pan' || 'tempering pan' => tr(context, vessel, 'తాలింపు గరిటె'),
    'mixer jar' => tr(context, vessel, 'మిక్సర్ జార్'),
    'tawa' => tr(context, vessel, 'పెనం'),
    'pot' => tr(context, vessel, 'గిన్నె'),
    _ => vessel,
  };
}

double? parseKitchenAmount(String input) {
  final text = input.trim().replaceAll('⁄', '/');
  final decimal = double.tryParse(text);
  if (decimal != null) {
    return decimal.isFinite && decimal >= 0 ? decimal : null;
  }
  for (final entry in _fractions.entries) {
    if (!text.endsWith(entry.key)) continue;
    final prefix = text.substring(0, text.length - entry.key.length).trim();
    final whole = prefix.isEmpty ? 0 : int.tryParse(prefix);
    return whole == null || whole < 0 ? null : whole + entry.value;
  }
  final fraction = RegExp(r'^(?:(\d+)\s+)?(\d+)\s*/\s*(\d+)$').firstMatch(text);
  if (fraction == null) return null;
  final whole = int.tryParse(fraction[1] ?? '0');
  final numerator = int.tryParse(fraction[2]!);
  final denominator = int.tryParse(fraction[3]!);
  if (whole == null ||
      numerator == null ||
      denominator == null ||
      denominator == 0) {
    return null;
  }
  return whole + numerator / denominator;
}
