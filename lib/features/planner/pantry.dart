import 'package:tarataram/core/models.dart';

enum FoodGroup { grains, pulses, vegetables, greens, fruit, dairy, nutsSeeds }

class PantryMatch {
  const PantryMatch({
    required this.recipe,
    required this.requiredCount,
    required this.missing,
  });

  final Recipe recipe;
  final int requiredCount;
  final List<Ingredient> missing;

  bool get canCook => missing.isEmpty;

  double get readiness =>
      requiredCount == 0 ? 1 : (requiredCount - missing.length) / requiredCount;
}

DateTime calendarDay(DateTime date, [int offset = 0]) =>
    DateTime(date.year, date.month, date.day + offset);

DateTime mondayOf(DateTime date) =>
    calendarDay(date, DateTime.monday - date.weekday);

MealSlot mealSlotAt(DateTime now) => switch (now.hour) {
  >= 5 && < 10 => MealSlot.breakfast,
  >= 10 && < 15 => MealSlot.lunch,
  >= 17 && < 22 => MealSlot.dinner,
  _ => MealSlot.snack,
};

List<PantryMatch> matchPantry(Iterable<Recipe> recipes, String text) {
  final pantry = text
      .split(RegExp(r'[,，;،\r\n]+|\band\b|మరియు', caseSensitive: false))
      .map(_key)
      .where((key) => key.isNotEmpty)
      .toSet();

  final matches = <PantryMatch>[];
  for (final recipe in recipes) {
    final requirements = <String, Ingredient>{};
    final names = <String, Set<String>>{};
    for (final ingredient in recipe.ingredients) {
      final english = _key(ingredient.name);
      final telugu = _key(ingredient.teluguName);
      final key = english.isEmpty ? telugu : english;
      if (key.isEmpty ||
          _staples.contains(english) ||
          _staples.contains(telugu)) {
        continue;
      }
      requirements.putIfAbsent(key, () => ingredient);
      names.putIfAbsent(key, () => <String>{}).addAll({
        if (english.isNotEmpty) english,
        if (telugu.isNotEmpty) telugu,
      });
    }
    if (recipe.ingredients.isEmpty) continue;
    matches.add(
      PantryMatch(
        recipe: recipe,
        requiredCount: requirements.length,
        missing: [
          for (final entry in requirements.entries)
            if (!names[entry.key]!.any(pantry.contains)) entry.value,
        ],
      ),
    );
  }

  matches.sort((a, b) {
    final byReadiness = b.readiness.compareTo(a.readiness);
    if (byReadiness != 0) return byReadiness;
    final byMissingCount = a.missing.length.compareTo(b.missing.length);
    if (byMissingCount != 0) return byMissingCount;
    final byName = a.recipe.name.toLowerCase().compareTo(
      b.recipe.name.toLowerCase(),
    );
    return byName == 0 ? a.recipe.id.compareTo(b.recipe.id) : byName;
  });
  return matches;
}

Map<FoodGroup, int> weekVariety({
  required Iterable<MealPlanEntry> meals,
  required Iterable<Recipe> recipes,
  required DateTime week,
}) {
  final start = mondayOf(week);
  final end = calendarDay(start, 7);
  final byId = {for (final recipe in recipes) recipe.id: recipe};
  final counts = {for (final group in FoodGroup.values) group: 0};
  for (final meal in meals) {
    final day = calendarDay(meal.day);
    if (day.isBefore(start) || !day.isBefore(end)) continue;
    final recipe = byId[meal.recipeId];
    if (recipe == null) continue;
    final groups = <FoodGroup>{};
    for (final ingredient in recipe.ingredients) {
      final group =
          _groups[_key(ingredient.name)] ??
          _groups[_key(ingredient.teluguName)];
      if (group != null) groups.add(group);
    }
    for (final group in groups) {
      counts[group] = counts[group]! + 1;
    }
  }
  return counts;
}

String _key(String raw) {
  final normalized = raw
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[-_]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceFirst(
        RegExp(r'^\d+(?:[./]\d+)?\s+(?:(?:g|kg|cups?|tbsp|tsp)\s+)?'),
        '',
      )
      .replaceFirst(
        RegExp(r'^(?:finely |roughly )?(?:chopped|diced|grated|sliced|fresh) '),
        '',
      )
      .replaceFirst(RegExp(r'\s*\([^)]*\)$'), '')
      .trim();
  return _aliases[normalized] ?? normalized;
}

const _staples = {'salt', 'water', 'oil'};

const _aliases = {
  'cooking oil': 'oil',
  'vegetable oil': 'oil',
  'neutral oil': 'oil',
  'canola oil': 'oil',
  'olive oil': 'oil',
  'groundnut oil': 'oil',
  'peanut oil': 'oil',
  'sesame oil': 'oil',
  'sunflower oil': 'oil',
  'coconut oil': 'oil',
  'నూనె': 'oil',
  'warm water': 'water',
  'hot water': 'water',
  'cold water': 'water',
  'నీరు': 'water',
  'నీళ్లు': 'water',
  'sea salt': 'salt',
  'table salt': 'salt',
  'rock salt': 'salt',
  'ఉప్పు': 'salt',
  'basmati rice': 'rice',
  'raw rice': 'rice',
  'బియ్యం': 'rice',
  'white rice': 'rice',
  'అన్నం': 'cooked rice',
  'poha': 'flattened rice',
  'atukulu': 'flattened rice',
  'అటుకులు': 'flattened rice',
  'rava': 'semolina',
  'sooji': 'semolina',
  'suji': 'semolina',
  'రవ్వ': 'semolina',
  'wheat flour': 'wheat',
  'atta': 'wheat',
  'millets': 'millet',
  'ragi flour': 'ragi',
  'రాగి': 'ragi',
  'toor': 'toor dal',
  'pigeon peas': 'toor dal',
  'split pigeon peas': 'toor dal',
  'kandi pappu': 'toor dal',
  'కందిపప్పు': 'toor dal',
  'yellow moong dal': 'moong dal',
  'split moong dal': 'moong dal',
  'green gram': 'mung beans',
  'green moong': 'mung beans',
  'pesara pappu': 'moong dal',
  'పెసరపప్పు': 'moong dal',
  'split chickpeas': 'chana dal',
  'senaga pappu': 'chana dal',
  'శనగపప్పు': 'chana dal',
  'minapa pappu': 'urad dal',
  'మినపప్పు': 'urad dal',
  'chickpea': 'chickpeas',
  'chana': 'chickpeas',
  'peas': 'green peas',
  'బఠానీలు': 'green peas',
  'lentil': 'lentils',
  'beans': 'green beans',
  'kidney bean': 'kidney beans',
  'rajma': 'kidney beans',
  'tomatoes': 'tomato',
  'టమాటా': 'tomato',
  'టమాటాలు': 'tomato',
  'onions': 'onion',
  'ఉల్లిపాయ': 'onion',
  'ఉల్లిపాయలు': 'onion',
  'carrots': 'carrot',
  'క్యారెట్': 'carrot',
  'potatoes': 'potato',
  'బంగాళదుంప': 'potato',
  'capsicum': 'bell pepper',
  'cucumbers': 'cucumber',
  'okra pods': 'okra',
  'lady fingers': 'okra',
  'బెండకాయ': 'okra',
  'aubergine': 'brinjal',
  'eggplant': 'brinjal',
  'వంకాయ': 'brinjal',
  'palak': 'spinach',
  'పాలకూర': 'spinach',
  'thotakura': 'amaranth',
  'తోటకూర': 'amaranth',
  'methi leaves': 'fenugreek leaves',
  'మెంతికూర': 'fenugreek leaves',
  'banana': 'bananas',
  'అరటిపండు': 'bananas',
  'mangoes': 'mango',
  'మామిడిపండు': 'mango',
  'apples': 'apple',
  'pineapples': 'pineapple',
  'oranges': 'orange',
  'curd': 'yogurt',
  'plain curd': 'yogurt',
  'plain yogurt': 'yogurt',
  'yoghurt': 'yogurt',
  'perugu': 'yogurt',
  'పెరుగు': 'yogurt',
  'పాలు': 'milk',
  'మజ్జిగ': 'buttermilk',
  'groundnuts': 'peanuts',
  'పల్లీలు': 'peanuts',
  'జీడిపప్పు': 'cashews',
  'almond': 'almonds',
  'తాజా కొబ్బరి': 'coconut',
  'కొబ్బరి': 'coconut',
  'sesame': 'sesame seeds',
  'నువ్వులు': 'sesame seeds',
  'కరివేపాకు': 'curry leaves',
  'cilantro': 'coriander leaves',
  'కొత్తిమీర': 'coriander leaves',
  'ఆవాలు': 'mustard seeds',
  'జీలకర్ర': 'cumin seeds',
  'green chilies': 'green chili',
  'green chillies': 'green chili',
  'green chilli': 'green chili',
  'పచ్చిమిరపకాయ': 'green chili',
  'పచ్చిమిరపకాయలు': 'green chili',
  'అల్లం': 'ginger',
  'వెల్లుల్లి': 'garlic',
  'పసుపు': 'turmeric',
};

const _groups = {
  'rice': FoodGroup.grains,
  'cooked rice': FoodGroup.grains,
  'brown rice': FoodGroup.grains,
  'flattened rice': FoodGroup.grains,
  'rice flour': FoodGroup.grains,
  'semolina': FoodGroup.grains,
  'oats': FoodGroup.grains,
  'wheat': FoodGroup.grains,
  'millet': FoodGroup.grains,
  'ragi': FoodGroup.grains,
  'lentils': FoodGroup.pulses,
  'toor dal': FoodGroup.pulses,
  'moong dal': FoodGroup.pulses,
  'mung beans': FoodGroup.pulses,
  'chana dal': FoodGroup.pulses,
  'urad dal': FoodGroup.pulses,
  'chickpeas': FoodGroup.pulses,
  'kidney beans': FoodGroup.pulses,
  'green peas': FoodGroup.pulses,
  'tomato': FoodGroup.vegetables,
  'onion': FoodGroup.vegetables,
  'carrot': FoodGroup.vegetables,
  'potato': FoodGroup.vegetables,
  'bell pepper': FoodGroup.vegetables,
  'cucumber': FoodGroup.vegetables,
  'okra': FoodGroup.vegetables,
  'brinjal': FoodGroup.vegetables,
  'green beans': FoodGroup.vegetables,
  'beetroot': FoodGroup.vegetables,
  'cauliflower': FoodGroup.vegetables,
  'pumpkin': FoodGroup.vegetables,
  'spinach': FoodGroup.greens,
  'amaranth': FoodGroup.greens,
  'fenugreek leaves': FoodGroup.greens,
  'cabbage': FoodGroup.greens,
  'sorrel': FoodGroup.greens,
  'gongura': FoodGroup.greens,
  'గోంగూర': FoodGroup.greens,
  'morning glory': FoodGroup.greens,
  'bananas': FoodGroup.fruit,
  'mango': FoodGroup.fruit,
  'apple': FoodGroup.fruit,
  'pineapple': FoodGroup.fruit,
  'orange': FoodGroup.fruit,
  'pomegranate': FoodGroup.fruit,
  'dates': FoodGroup.fruit,
  'yogurt': FoodGroup.dairy,
  'milk': FoodGroup.dairy,
  'paneer': FoodGroup.dairy,
  'buttermilk': FoodGroup.dairy,
  'almonds': FoodGroup.nutsSeeds,
  'peanuts': FoodGroup.nutsSeeds,
  'cashews': FoodGroup.nutsSeeds,
  'coconut': FoodGroup.nutsSeeds,
  'sesame seeds': FoodGroup.nutsSeeds,
  'pumpkin seeds': FoodGroup.nutsSeeds,
  'sunflower seeds': FoodGroup.nutsSeeds,
};
