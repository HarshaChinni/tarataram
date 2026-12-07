import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:tarataram/core/models.dart';

final _header = RegExp(
  r'(?:^|\b)(ingredients?|method|directions?|instructions?|steps?|servings?|yields?|recipe(?: name)?|title)(?:\s*[:：]|\s*(?=\n|$))|(?:^|\s)(కావలసిన పదార్థాలు|పదార్థాలు|తయారీ విధానం|తయారీ|దశలు|వడ్డింపులు|వంటకం)\s*(?:[:：]|(?=\n|$))',
  caseSensitive: false,
  multiLine: true,
);

final _numerals = RegExp(
  r'(?:^|\s)(?:step\s+|దశ\s+)?\d+[.)]\s+',
  caseSensitive: false,
);
final _telugu = RegExp(r'[\u0c00-\u0c7f]');
final _fractions = <String, double>{
  '¼': 1 / 4,
  '½': 1 / 2,
  '¾': 3 / 4,
  '⅐': 1 / 7,
  '⅑': 1 / 9,
  '⅒': 1 / 10,
  '⅓': 1 / 3,
  '⅔': 2 / 3,
  '⅕': 1 / 5,
  '⅖': 2 / 5,
  '⅗': 3 / 5,
  '⅘': 4 / 5,
  '⅙': 1 / 6,
  '⅚': 5 / 6,
  '⅛': 1 / 8,
  '⅜': 3 / 8,
  '⅝': 5 / 8,
  '⅞': 7 / 8,
};
final _measurement = RegExp(
  r'^(?:(?:(\d+)\s+)?(\d+)\s*[/⁄]\s*(\d+)|(?:(\d+)\s*)?([¼½¾⅐⅑⅒⅓⅔⅕⅖⅗⅘⅙⅚⅛⅜⅝⅞])|(\d+(?:\.\d+)?))',
);
final _unit = RegExp(
  r'^(fluid ounces?|cups?|c\.|tablespoons?|tbsp\.?|tbs\.?|teaspoons?|tsp\.?|millilit(?:ers?|res?)|ml|lit(?:ers?|res?)|l|kilograms?|kg|grams?|g|ounces?|oz|pounds?|lbs?\.?|pinche?s?|handfuls?|కప్పు(?:లు)?|చెంచా(?:లు)?|టీస్పూన్(?:లు)?|టేబుల్\s*స్పూన్(?:లు)?|గ్రాము(?:లు)?|మి\.లీ\.)\s+(?:of\s+)?(.+)$',
  caseSensitive: false,
);

const captureSample = '''
Tomato rasam
Servings: 4
Ingredients:
2 tomatoes
2 cups water
1 tsp rasam powder
½ tsp mustard seeds
Salt to taste
Steps:
1. Mash the tomatoes and simmer with water, rasam powder and salt for 10 minutes in a kadai.
2. Heat oil in a tadka pan. Add mustard seeds and pour the tempering into the rasam.
''';

const captureSampleTelugu = '''
టమాటా రసం
వడ్డింపులు: 4
పదార్థాలు:
2 టమాటాలు
2 కప్పులు నీళ్లు
1 టీస్పూన్ రసం పొడి
½ టీస్పూన్ ఆవాలు
తగినంత ఉప్పు
తయారీ:
1. టమాటాలను మెత్తగా చేసి నీళ్లు, రసం పొడి, ఉప్పుతో 10 నిమిషాలు మరిగించాలి.
2. తాలింపు గిన్నెలో నూనె వేడి చేసి ఆవాలు వేసి రసంలో కలపాలి.
''';

Recipe parseRecipeText(String source, {required String id}) {
  var text = source.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
  if (!_header.hasMatch(text)) {
    final spokenHeading = RegExp(
      r'(\b(?:ingredients|instructions|directions|steps|servings)\b|(?:^|(?<=\s))(?:పదార్థాలు|తయారీ|దశలు|వడ్డింపులు)(?=\s|[.,]))[.,]?\s+',
      caseSensitive: false,
    );
    text = text.replaceAllMapped(spokenHeading, (match) => '${match[1]}: ');
  }
  final sections = _header.allMatches(text).toList();
  final preamble = sections.isEmpty
      ? text
      : text.substring(0, sections.first.start);
  final lines = preamble
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  var title = lines.firstOrNull ?? '';
  if (title.length > 110) {
    final match = RegExp(r'[.!?]\s').firstMatch(title);
    title = title
        .substring(0, match != null && match.start < 110 ? match.start : 110)
        .trim();
  }
  final notes = <String>[
    if (lines.length > 1 && sections.isNotEmpty) lines.skip(1).join('\n'),
  ];
  var servings = 4;
  final ingredients = <Ingredient>[];
  final steps = <RecipeStep>[];
  for (var index = 0; index < sections.length; index++) {
    final section = sections[index];
    final end = index + 1 < sections.length
        ? sections[index + 1].start
        : text.length;
    final heading = (section[1] ?? section[2] ?? '').toLowerCase();
    final content = text.substring(section.end, end).trim();
    if (heading.startsWith('ingredient') || heading.contains('పదార్థాలు')) {
      ingredients.addAll(_ingredients(content).map(parseIngredientLine));
    } else if (heading.startsWith('serving') ||
        heading.startsWith('yield') ||
        heading == 'వడ్డింపులు') {
      servings = _servings(content);
    } else if (heading.startsWith('recipe') ||
        heading == 'title' ||
        heading == 'వంటకం') {
      title = content.split('\n').first.trim();
    } else {
      steps.addAll(_stepLines(content).map(parseStepLine));
    }
  }
  if (sections.isEmpty && lines.length > 1) {
    final unlabelled = lines.skip(1).toList();
    final stepAt = unlabelled.indexWhere(
      (line) => _isInstruction.hasMatch(line),
    );
    if (stepAt == -1) {
      notes.add(unlabelled.join('\n'));
    } else {
      ingredients.addAll(
        unlabelled
            .take(stepAt)
            .map(_stripBullet)
            .where((line) => line.isNotEmpty)
            .map(parseIngredientLine),
      );
      steps.addAll(
        _stepLines(unlabelled.skip(stepAt).join('\n')).map(parseStepLine),
      );
    }
  }

  if (sections.isEmpty && lines.length == 1 && title != lines.first) {
    notes.add(lines.first);
  }
  return Recipe(
    id: id,
    name: title,
    teluguName: _isTelugu(title) ? title : '',
    servings: servings,
    notes: notes.where((note) => note.isNotEmpty).join('\n\n'),
    ingredients: ingredients,
    steps: steps,
  );
}

Recipe parseRecipePage(String source, {required String id}) {
  dynamic json;
  final clean = source.trimLeft();
  if (clean.startsWith('{') || clean.startsWith('[')) {
    json = _decode(clean);
  }
  final document = html.parse(source);
  final roots = [
    ?json,
    for (final script in document.querySelectorAll(
      'script[type="application/ld+json"]',
    ))
      _decode(script.text),
  ];
  Recipe? fallback;
  for (final root in roots) {
    final recipe = _buildSchemaRecipe(_findSchemaRecipe(root), id);
    if (recipe == null) continue;
    if (recipe.ingredients.isNotEmpty && recipe.steps.isNotEmpty) return recipe;
    fallback ??= recipe;
  }
  if (fallback != null) return fallback;
  final heading =
      document.querySelector('h1')?.text.trim() ??
      document.querySelector('title')?.text.trim() ??
      '';
  final content =
      document.querySelector('article') ??
      document.querySelector('main') ??
      document.body;
  if (content == null) return parseRecipeText(heading, id: id);
  for (final excluded in content.querySelectorAll(
    'script, style, nav, footer, header, form, aside',
  )) {
    excluded.remove();
  }
  final visible = StringBuffer();
  void collect(dom.Node node) {
    if (node is dom.Text) {
      visible.write(node.text);
      return;
    }
    final isBlock =
        node is dom.Element &&
        const {
          'div',
          'p',
          'br',
          'section',
          'li',
          'h1',
          'h2',
          'h3',
          'h4',
        }.contains(node.localName);
    if (isBlock) visible.writeln();
    for (final child in node.nodes) {
      collect(child);
    }
    if (isBlock) visible.writeln();
  }

  collect(content);
  final body = visible.toString();
  if (body.trim().isEmpty && heading.isEmpty) {
    throw const FormatException('Empty recipe page');
  }
  if (body.trimLeft().startsWith(heading)) {
    return parseRecipeText(
      body.substring(0, body.length.clamp(0, 16000)),
      id: id,
    );
  }
  return parseRecipeText(
    [heading, body.substring(0, body.length.clamp(0, 16000))].join('\n'),
    id: id,
  );
}

dynamic _decode(String source) {
  try {
    return jsonDecode(source);
  } on FormatException {
    return null;
  }
}

Map? _findSchemaRecipe(dynamic root, [int depth = 0]) {
  if (depth > 24) return null;
  if (root is List) {
    for (final node in root) {
      final result = _findSchemaRecipe(node, depth + 1);
      if (result != null) return result;
    }
  }
  if (root is Map) {
    final rawType = root['@type'];
    final types = rawType is List ? rawType : [rawType];
    if (types.any(
      (type) =>
          type is String &&
          RegExp(r'(?:^|[/#])recipe$', caseSensitive: false).hasMatch(type),
    )) {
      return root;
    }
    for (final field in ['@graph', 'mainEntity', 'itemListElement', 'item']) {
      final result = _findSchemaRecipe(root[field], depth + 1);
      if (result != null) return result;
    }
  }
  return null;
}

Recipe? _buildSchemaRecipe(Map? schema, String id) {
  if (schema == null) return null;
  final name = _cleanMarkup(schema['name']);
  final rawIngredients = schema['recipeIngredient'] ?? schema['ingredients'];
  final ingredientLines = rawIngredients is List
      ? rawIngredients.map(_cleanMarkup)
      : _ingredients(_cleanMarkup(rawIngredients));
  final instructionLines = _instructionLines(
    schema['recipeInstructions'] ?? schema['instructions'],
  );
  final rawYield = schema['recipeYield'];
  final rawCategory = schema['recipeCategory'];
  final rawKeywords = schema['keywords'];
  final tags =
      (rawKeywords is List
              ? rawKeywords.whereType<String>()
              : _cleanMarkup(rawKeywords).split(','))
          .map(_cleanMarkup)
          .where((tag) => tag.isNotEmpty)
          .take(15)
          .toList();
  return Recipe(
    id: id,
    name: name,
    teluguName: _isTelugu(name) ? name : '',
    category: _cleanMarkup(
      rawCategory is List ? rawCategory.firstOrNull : rawCategory,
    ),
    servings: _servings(
      _cleanMarkup(rawYield is List ? rawYield.firstOrNull : rawYield),
    ),
    notes: _cleanMarkup(schema['description']),
    tags: tags,
    ingredients: ingredientLines
        .where((line) => line.isNotEmpty)
        .take(150)
        .map(parseIngredientLine)
        .toList(),
    steps: instructionLines
        .where((line) => line.isNotEmpty)
        .take(150)
        .map(parseStepLine)
        .toList(),
  );
}

Iterable<String> _instructionLines(dynamic value, [int depth = 0]) sync* {
  if (depth > 24) return;
  if (value is String) {
    final content =
        html
            .parseFragment(
              value.replaceAll(
                RegExp(r'</(?:p|li|div)>|<br\s*/?>', caseSensitive: false),
                '\n',
              ),
            )
            .text ??
        '';
    yield* _stepLines(content);
  } else if (value is List) {
    for (final item in value) {
      yield* _instructionLines(item, depth + 1);
    }
  } else if (value is Map) {
    if (value['itemListElement'] case final items?) {
      yield* _instructionLines(items, depth + 1);
    } else {
      final text = _cleanMarkup(value['text'] ?? value['name']);
      if (text.isNotEmpty) yield text;
    }
  }
}

Iterable<String> _ingredients(String content) => content
    .split(RegExp(r'[\n;]|,(?!\d)'))
    .map(_stripBullet)
    .where((line) => line.isNotEmpty);

List<String> _stepLines(String content) => content
    .replaceAll(_numerals, '\n')
    .split(RegExp(r'[\n]+'))
    .map(_stripBullet)
    .where((line) => line.isNotEmpty)
    .toList();

final _isInstruction = RegExp(
  r'^(?:\d+\.\s+|step\s+\d+|దశ\s+\d+|mix\b|heat\b|add\b|cook\b|boil\b|chop\b|rinse\b|soak\b|wash\b|combine\b|pour\b|stir\b)',
  caseSensitive: false,
);

String _stripBullet(String value) =>
    value.trim().replaceFirst(RegExp(r'^(?:[-*•–]\s*|\d+[.)]\s+)'), '').trim();

bool _isTelugu(String text) => _telugu.hasMatch(text);
int _servings(String value) =>
    (int.tryParse(RegExp(r'\d+').firstMatch(value)?.group(0) ?? '') ?? 4).clamp(
      1,
      50,
    );
String _cleanMarkup(dynamic value) => value is num
    ? value.toString()
    : value is String
    ? (html.parseFragment(value).text ?? '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim()
    : '';

Ingredient parseIngredientLine(String raw) {
  final line = raw.trim();
  final measurement = _measurement.firstMatch(line);
  final hasAmount = measurement != null && measurement.end > 0;
  double? amount;
  var unit = '';
  var name = line;
  if (hasAmount &&
      !RegExp(r'^\s*[-–]\s*\d').hasMatch(line.substring(measurement.end))) {
    final remaining = line.substring(measurement.end).trim();
    if (remaining.isNotEmpty) {
      final whole =
          double.tryParse(
            measurement[1] ?? measurement[4] ?? measurement[6] ?? '',
          ) ??
          0;
      final numerator = int.tryParse(measurement[2] ?? '');
      final denominator = int.tryParse(measurement[3] ?? '');
      final fraction =
          numerator != null && denominator != null && denominator > 0
          ? numerator / denominator
          : _fractions[measurement[5]] ?? 0;
      if (denominator != 0) {
        amount = whole + fraction;
        final parsedUnit = _unit.firstMatch(remaining);
        unit = parsedUnit?[1] ?? '';
        name = parsedUnit?[2]?.trim() ?? remaining;
      }
    }
  }

  final role = switch (name.toLowerCase()) {
    final text
        when RegExp(
          r'mustard seeds?|curry leaves|asafoetida|cumin seeds?|ఆవాలు|కరివేపాకు',
        ).hasMatch(text) =>
      IngredientRole.tempering,
    final text
        when RegExp(r'powder|masala|turmeric|పసుపు|పొడి').hasMatch(text) =>
      IngredientRole.masalaBase,
    final text
        when RegExp(r'coriander leaves|cilantro|కొత్తిమీర').hasMatch(text) =>
      IngredientRole.garnish,
    _ => IngredientRole.main,
  };
  return Ingredient(
    name: name,
    teluguName: _isTelugu(name) ? name : '',
    amount: amount,
    unit: unit,
    role: role,
  );
}

RecipeStep parseStepLine(String text) {
  final vessels = {
    'pressure cooker': RegExp(r'pressure cook(?:er)?|ప్రెషర్ కుక్కర్|కుక్కర్'),
    'tadka pan': RegExp(r'tadka pan|tempering pan|తాలింపు గిన్నె'),
    'mixer jar': RegExp(r'mixer jar|blender jar|మిక్సీ'),
    'kadai': RegExp(r'kadai|karahi|కడాయి'),
    'tawa': RegExp(r'tawa|griddle|పెనం'),
  };
  final lower = text.toLowerCase();
  String vessel = '';
  for (final entry in vessels.entries) {
    if (entry.value.hasMatch(lower)) {
      vessel = entry.key;
      break;
    }
  }
  final duration = RegExp(
    r'(\d+)\s*(seconds?|secs?|minutes?|mins?|hours?|hrs?|సెకను(?:లు)?|సెకన్లు|నిమిష(?:ం|ాలు)|గంట(?:లు)?)',
  ).firstMatch(lower);
  final time = int.tryParse(duration?[1] ?? '');
  final timeUnit = duration?[2] ?? '';
  final multiplier = timeUnit.startsWith('h') || timeUnit.startsWith('గంట')
      ? 3600
      : timeUnit.startsWith('m') || timeUnit.startsWith('నిమిష')
      ? 60
      : 1;
  final whistles = RegExp(r'(\d+)\s*(?:whistles?|విజిల్(?:స్)?|ఈల(?:లు)?)')
      .firstMatch(lower);
  final count = int.tryParse(whistles?[1] ?? '');
  if (count != null && vessel.isEmpty) vessel = 'pressure cooker';
  return RecipeStep(
    text: text,
    teluguText: _isTelugu(text) ? text : '',
    vessel: vessel,
    seconds: time == null || time == 0
        ? null
        : (time * multiplier).clamp(1, 86400),
    whistles: count == null || count == 0 ? null : count.clamp(1, 99),
  );
}
