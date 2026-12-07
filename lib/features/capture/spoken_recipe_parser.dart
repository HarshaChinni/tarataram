import 'package:tarataram/core/models.dart';

import 'capture_parser.dart';

enum _Section {
  name,
  teluguName,
  ingredients,
  steps,
  servings,
  category,
  tags,
  notes,
  story,
}

const _sectionNames = {
  _Section.name: r'recipe(?: name)?|title|వంటకం(?: పేరు)?',
  _Section.teluguName: r'telugu (?:name|title)|తెలుగు పేరు',
  _Section.ingredients:
      r'(?:the )?ingredients?|కావ(?:లసి|ల్సి)న పదార్థాలు|పదార్థాలు|కావాల్సినవి',
  _Section.steps:
      r'method|directions?|instructions?|steps|తయారీ(?: విధానం)?|దశలు',
  _Section.servings: r'servings?|yields?|వడ్డింపులు',
  _Section.category: r'category|వర్గం',
  _Section.tags: r'tags|labels|ట్యాగ్‌లు|ట్యాగులు',
  _Section.notes: r'notes?|tips?|గమనికలు?|చిట్కాలు?',
  _Section.story: r'story|కథ',
};

const _cookingVerbs =
    r'mix|heat|warm|add|cook|boil|chop|rinse|soak|wash|combine|pour|stir|'
    r'fry|roast|simmer|season|serve|let|reduce|bring|grind|blend|pressure cook|'
    r'cover|place|put|take|peel|garnish|turn off|set aside';
const _englishOrder = r'first|second|third|then|next|now|finally|after that';
const _teluguOrder = r'ముందుగా|మొదట|తర్వాత|తరువాత|చివరగా';

final _markedSection = RegExp(
  '(?:^|(?<=\\s))'
  '(?<label>${_sectionNames.values.map((name) => '(?:$name)').join('|')})'
  r'(?=\s|[:：.,]|$)'
  r'(?:[ \t]*[:：][ \t]*|[ \t]*(?=\n|$))'
  '|(?:^|(?<=\\s))'
  r'(?<ingredients>for (?:the )?ingredients|(?:the )?ingredients are'
  r'|(?:you(?: will|[’\x27]ll)?|we(?: will|[’\x27]ll)?) need'
  r'|కావ(?:లసి|ల్సి)న పదార్థాలు|పదార్థాలు|కావాల్సినవి'
  r'|ingredients(?=[.,]|\s+(?:[\d¼½¾]|'
  '${_numberWords.join('|')}|${_fractionWords.join('|')})\\b))'
  r'(?:[.,:]\s*|\s+)'
  '|(?:^|(?<=\\s))'
  r'(?<steps>how to make it|తయారీ విధానం|తయారీ|దశలు'
  r'|(?:steps|instructions|directions)(?=[.,]|\s+(?:'
  '$_cookingVerbs|$_englishOrder)\\b))'
  r'(?:[.,:]\s*|\s+)'
  '|(?:^|(?<=[.!?;])\\s+)'
  r'(?<servings>servings|వడ్డింపులు)[.,:]?\s+'
  '(?=[\\d¼½¾\\u0c66-\\u0c6f]|${_numberWords.join('|')})',
  caseSensitive: false,
  multiLine: true,
);

final _matchingLabels = _sectionNames.map(
  (section, pattern) =>
      MapEntry(section, RegExp('^(?:$pattern)\$', caseSensitive: false)),
);

final _sentenceBreak = RegExp(r'[.!?।]+(?=\s|$)|[\n;]+');
final _bullet = RegExp(r'^(?:[-*•–]\s*|\d+[.)]\s+)');
final _outerPunctuation = RegExp(r'^[\s,:;–-]+|[\s,.:;–-]+$');
final _teluguScript = RegExp(r'[\u0c00-\u0c7f]');
final _sentenceOnly = RegExp(r'\s+');

final _englishName = RegExp(
  r"^(?:(?:hi|hello|hey)(?: everyone| guys)?[,!]\s*)?"
  r"(?:(?:today[,]? )?(?:i|we)(?: am| are|[’']m|[’']re| will|[’']ll) (?:going to )?(?:make|cook|making|cooking)"
  r"|today[,]? (?:let[’']s )?(?:make|cook)"
  r"|let[’']s (?:make|cook)|this is (?:a recipe for )?|this recipe is(?: for)?|today[’']s recipe is)\s+(.+)$",
  caseSensitive: false,
);
final _teluguName = RegExp(
  r'^(?:(?:నమస్కారం|హలో)[, ]+)?(?:ఈ రోజు|ఈరోజు|ఇవాళ|ఇప్పుడు)\s+'
  r'(?:(?:మనం|నేను)\s+)?(.+?)\s+(?:ఎలా\s+)?'
  r'(?:చేద్దాం|చేయబోతున్నాం|చేస్తున్నాను|తయారు చేద్దాం|తయారు చేస్తాం|'
  r'చేసుకుందాం|చేయాలో (?:చూద్దాం|చెప్తాను|చెబుతాను))$',
);
final _stepStart = RegExp(
  '^(?:(?:and )?(?:$_englishOrder)[, ]+)*(?:$_cookingVerbs)\\b',
  caseSensitive: false,
);
final _stepTelugu = RegExp(
  '(?:^|(?<=\\s))(?:$_teluguOrder)(?:\\s|,)|'
  r'(?:వేయండి|వేసుకోండి|వేసుకోవాలి|వేసి|కలపండి|కలపాలి|కలిపి|మరిగించండి|మరిగించాలి|మరిగించి|'
  r'ఉడికించండి|ఉడికించాలి|ఉడికించి|వేయించండి|వేయించాలి|వేడి చేయండి|వేడి చేసి|'
  r'చేయండి|చేయాలి|కట్ చేయండి|దించండి|వడ్డించండి|పోయండి|పోసి)(?:[,.!]|\s|$)',
);
final _inlineStep = RegExp(
  '(?<=\\s)(?:(?:and\\s+)?(?:$_englishOrder)\\s*,?\\s+'
  '(?=(?:$_cookingVerbs)\\b)|(?=(?:$_teluguOrder)\\s))',
  caseSensitive: false,
);
final _serves = RegExp(
  r'^(?:this (?:recipe )?)?(?:serves|makes|feeds|servings)\s+(\d+)\b'
  r'|^(\d+)\s*(?:మందికి|వడ్డింపులు)\s*(?:సరిపోతుంది)?$',
  caseSensitive: false,
);
final _asNeeded = RegExp(r'\s+(?:కావాలి|కావలెను|అవసరం)$');

const _spokenNumbers = {
  'zero': '0',
  'one': '1',
  'two': '2',
  'three': '3',
  'four': '4',
  'five': '5',
  'six': '6',
  'seven': '7',
  'eight': '8',
  'nine': '9',
  'ten': '10',
  'eleven': '11',
  'twelve': '12',
  'thirteen': '13',
  'fourteen': '14',
  'fifteen': '15',
  'sixteen': '16',
  'seventeen': '17',
  'eighteen': '18',
  'nineteen': '19',
  'twenty': '20',
  'twenty-five': '25',
  'thirty': '30',
  'forty': '40',
  'forty-five': '45',
  'fifty': '50',
  'sixty': '60',
  'ఒక': '1',
  'ఒక్క': '1',
  'ఒకటి': '1',
  'రెండు': '2',
  'మూడు': '3',
  'నాలుగు': '4',
  'ఐదు': '5',
  'ఆరు': '6',
  'ఏడు': '7',
  'ఎనిమిది': '8',
  'తొమ్మిది': '9',
  'పది': '10',
  'పదకొండు': '11',
  'పన్నెండు': '12',
  'పదిహేను': '15',
  'ఇరవై': '20',
  'ముప్పై': '30',
  'నలభై': '40',
  'యాభై': '50',
  'అరవై': '60',
};

const _spokenFractions = {
  'half': '½',
  'a half': '½',
  'one half': '½',
  'quarter': '¼',
  'a quarter': '¼',
  'one quarter': '¼',
  'three quarters': '¾',
  'one third': '⅓',
  'two thirds': '⅔',
  'అర': '½',
  'సగం': '½',
  'పావు': '¼',
  'ముప్పావు': '¾',
};

final _fractionWords = _spokenFractions.keys.toList()
  ..sort((a, b) => b.length.compareTo(a.length));
final _numberWords = _spokenNumbers.keys.toList()
  ..sort((a, b) => b.length.compareTo(a.length));
final _mixedFraction = RegExp(
  '(?:^|(?<=\\s))([0-9]+|${_numberWords.join('|')})'
  r'(?:(?:\s+and)?\s+|(?=న్నర))'
  '(${_fractionWords.join('|')}|న్నర)'
  r'(?=\s|[,.!?]|$)',
  caseSensitive: false,
);
final _quantity = RegExp(
  '(?:^|(?<=\\s))(${[..._fractionWords, ..._numberWords].join('|')})'
  r'(?=\s|[,.!?]|$)',
  caseSensitive: false,
);
final _listBreak = RegExp(
  r'[,;\n]|\s+(?:and|మరియు)\s+|\s+అలాగే\s+',
  caseSensitive: false,
);
final _teluguStepEnding = RegExp(
  r'(?:కడగండి|తీసుకోండి|వేయండి|కలపండి|మరిగించండి|ఉడికించండి|వేయించండి|దించండి|పోయండి)(?=\s+[^\s,.!?;])',
);
final _compactTeluguMeasure = RegExp(
  r'(?:^|(?<=\s))(అర|పావు|ముప్పావు)(?=చెంచా|కప్పు|టీస్పూన్|టేబుల్)',
);
final _hasAmount = RegExp(r'^[\d¼½¾⅓⅔⅛⅜⅝⅞]');
final _halfArticle = RegExp(r'^([¼½¾⅓⅔])\s+an?\s+', caseSensitive: false);
final _singleUnit = RegExp(
  r'^an?\s+(?=(?:cup|tablespoon|teaspoon|pinch)\b)',
  caseSensitive: false,
);
final _digit = RegExp(r'[\u0c66-\u0c6f]');
const _amount =
    r'(?:(?:\d+\s+)?\d+\s*[/⁄]\s*\d+|'
    r'\d*[¼½¾⅓⅔]|\d+(?:\.\d+)?)';
final _ingredientStart = RegExp(
  '(?:^|(?<=\\s))$_amount\\s+(?=\\p{L})',
  unicode: true,
);
const _foodPhraseEnd =
    r'(?=\s+(?:into|to|in|for|until|over|with|then|వేసి|వేయండి|కలపండి|పోసి|పోయండి|తీసుకోండి)(?:\s|$)'
    r'|[,;.!?]|$)';
final _foodAmount = RegExp(
  '(?:^|(?<=\\s))($_amount\\s+(?:an?\\s+)?'
  r'(?:cups?|tablespoons?|teaspoons?|tbsp|tsp|milliliters?|grams?|'
  r'liters?|kilograms?|pinche?s?|ml|kg|g|'
  r'కప్పు(?:లు)?|టీస్పూన్(?:లు)?|టేబుల్\s*స్పూన్(?:లు)?|గ్రాము(?:లు)?|లీటరు(?:లు)?)'
  r'\s+.+?)'
  '$_foodPhraseEnd',
  caseSensitive: false,
);
final _foodCount = RegExp(
  '^(?:(?:$_englishOrder)[, ]+)*'
  r'(?:add|mix in|stir in|chop|peel|rinse|wash)\s+'
  '($_amount\\s+'
  r'(?!(?:seconds?|minutes?|hours?|whistles?|steps?|more)\b).+?)'
  '$_foodPhraseEnd',
  caseSensitive: false,
);
final _measuredConjunction = RegExp(
  '(?:\\s+(?:and|మరియు)\\s+|,\\s*)(?=$_amount\\s)',
  caseSensitive: false,
);

/// Extracts editable fields from a spoken recipe. Unclassified speech is kept
/// in Notes, and unfamiliar phrasing remains available for the user to review.
Recipe parseSpokenRecipe(String source, {required String id}) {
  final transcript = source.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final sections = <(_Section?, String)>[];
  var start = 0;
  _Section? section;
  for (final marker in _markedSection.allMatches(transcript)) {
    sections.add((section, transcript.substring(start, marker.start)));
    final label = marker.namedGroup('label');
    section = label == null
        ? marker.namedGroup('ingredients') != null
              ? _Section.ingredients
              : marker.namedGroup('steps') != null
              ? _Section.steps
              : _Section.servings
        : _matchingLabels.entries
              .firstWhere((entry) => entry.value.hasMatch(label))
              .key;
    start = marker.end;
  }
  sections.add((section, transcript.substring(start)));

  var name = '';
  var teluguName = '';
  var category = '';
  var servings = 4;
  final tags = <String>{};
  final notes = <String>[];
  final story = <String>[];
  final ingredients = <Ingredient>[];
  final steps = <RecipeStep>[];
  final unclassified = <String>[];

  for (final (section, raw) in sections) {
    final content = _trim(raw);
    if (content.isEmpty) continue;
    switch (section) {
      case _Section.name:
        name = content;
      case _Section.teluguName:
        teluguName = content;
      case _Section.category:
        category = content;
      case _Section.tags:
        tags.addAll(_list(content));
      case _Section.notes:
        notes.add(content);
      case _Section.story:
        story.add(content);
      case _Section.servings:
        final quantity = RegExp(r'^\d+').stringMatch(_numeric(content));
        final count = int.tryParse(quantity ?? '');
        if (count != null) {
          servings = count.clamp(1, 50);
        } else {
          notes.add(content);
        }
      case null:
      case _Section.ingredients:
      case _Section.steps:
        var inSteps = section == _Section.steps;
        for (final line in _sentences(raw)) {
          final serving = _serves.firstMatch(_numeric(line));
          final introducesRecipe = _recipeIntro(line) != null;
          if (introducesRecipe && section == null) {
            unclassified.add(line);
          } else if (serving != null) {
            servings = int.parse(serving[1] ?? serving[2]!).clamp(1, 50);
          } else if (inSteps || _looksLikeStep(line)) {
            inSteps = true;
            steps.add(_step(line));
          } else if (section == _Section.ingredients ||
              _hasAmount.hasMatch(_numeric(line)) ||
              _asNeeded.hasMatch(line)) {
            ingredients.addAll(
              _ingredientList(line.replaceFirst(_asNeeded, ''))
                  .map(_ingredient),
            );
          } else {
            unclassified.add(line);
          }
        }
    }
  }

  if (name.isEmpty && unclassified.isNotEmpty) {
    final intro = unclassified.indexWhere((line) => _recipeIntro(line) != null);
    final first = unclassified.first;
    final shortLead =
        (ingredients.isNotEmpty || steps.isNotEmpty || teluguName.isNotEmpty) &&
        first.split(_sentenceOnly).length <= 8;
    if (intro != -1) {
      name = _trim(_recipeIntro(unclassified.removeAt(intro))!);
    } else if (shortLead) {
      name = first;
      unclassified.removeAt(0);
    }
  }
  if (name.isEmpty) name = teluguName;
  if (teluguName.isEmpty && _teluguScript.hasMatch(name)) teluguName = name;

  // When every quantity is spoken during a cooking instruction, recover only
  // food measurements that are stated explicitly in the step.
  if (ingredients.isEmpty) {
    final measured = <String>{
      for (final step in steps) ..._statedIngredients(step.text),
    };
    ingredients.addAll(measured.map(_ingredient));
  }

  return Recipe(
    id: id,
    name: name,
    teluguName: teluguName,
    category: category,
    servings: servings,
    tags: tags.toList(),
    notes: [...unclassified, ...notes].join('\n\n'),
    story: story.join('\n\n'),
    ingredients: ingredients,
    steps: steps,
  );
}

String? _recipeIntro(String line) =>
    (_englishName.firstMatch(line) ?? _teluguName.firstMatch(line))?[1];

String _trim(String text) => text.replaceAll(_outerPunctuation, '').trim();

Iterable<String> _sentences(String value) => value
    .replaceAllMapped(RegExp(r'(?:^|(?<=\s))\d+[.)]\s+'), (match) => '\n')
    .replaceAllMapped(_inlineStep, (match) => '\n${match[0]}')
    .replaceAllMapped(_teluguStepEnding, (match) => '${match[0]}\n')
    .split(_sentenceBreak)
    .map((text) => _trim(text.replaceFirst(_bullet, '')))
    .where((text) => text.isNotEmpty);

Iterable<String> _list(String value) =>
    _numeric(value)
        .split(_listBreak)
        .map(_trim)
        .where((text) => text.isNotEmpty);

Iterable<String> _ingredientList(String value) sync* {
  for (final line in _list(value)) {
    if (!_teluguScript.hasMatch(line) || !_hasAmount.hasMatch(line)) {
      yield line;
      continue;
    }
    var start = 0;
    for (final item in _ingredientStart.allMatches(line).skip(1)) {
      yield line.substring(start, item.start).trim();
      start = item.start;
    }
    yield line.substring(start);
  }
}

bool _looksLikeStep(String line) =>
    _stepStart.hasMatch(line) || _stepTelugu.hasMatch(line);

String _numeric(String text) => text
    .replaceAllMapped(_digit, (match) => '${match[0]!.codeUnitAt(0) - 0x0c66}')
    .replaceAllMapped(_compactTeluguMeasure, (match) => '${match[1]} ')
    .replaceAllMapped(_mixedFraction, (match) {
      final whole = _spokenNumbers[match[1]!.toLowerCase()] ?? match[1];
      return '$whole${_spokenFractions[match[2]!.toLowerCase()] ?? '½'}';
    })
    .replaceAllMapped(_quantity, (match) {
      final word = match[1]!.toLowerCase();
      return _spokenFractions[word] ?? _spokenNumbers[word]!;
    });

Ingredient _ingredient(String text) => parseIngredientLine(
  _numeric(text)
      .replaceFirstMapped(_halfArticle, (match) => '${match[1]} ')
      .replaceFirst(_singleUnit, '1 '),
);

Iterable<String> _statedIngredients(String step) sync* {
  for (final phrase in _numeric(step).split(_measuredConjunction)) {
    final matches = _foodAmount.allMatches(phrase).toList();
    if (matches.isNotEmpty) {
      yield* matches.map((match) => _trim(match[1]!));
    } else if (_foodCount.firstMatch(phrase) case final count?) {
      yield _trim(count[1]!);
    }
  }
}

RecipeStep _step(String text) {
  final numeric = _numeric(text)
      .replaceAll('నిముషా', 'నిమిషా')
      .replaceAll('సెకనుల', 'సెకన్ల')
      .replaceAll('విజిలు', 'విజిల్')
      .replaceAll('విజిళ్లు', 'విజిల్స్');
  final parsed = parseStepLine(numeric);
  return RecipeStep(
    text: text,
    teluguText: _teluguScript.hasMatch(text) ? text : '',
    vessel: parsed.vessel,
    seconds: parsed.seconds,
    whistles: parsed.whistles,
  );
}
