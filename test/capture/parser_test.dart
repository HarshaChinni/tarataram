import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/features/capture/capture_parser.dart';

void main() {
  test('manual and Telugu samples become structured drafts', () {
    final english = parseRecipeText(captureSample, id: 'english');
    expect(english.name, 'Tomato rasam');
    expect(english.servings, 4);
    expect(english.ingredients, hasLength(5));
    expect(english.ingredients[3].amount, 0.5);
    expect(english.ingredients[3].role, IngredientRole.tempering);
    expect(english.steps, hasLength(2));
    expect(english.steps.first.seconds, 600);
    expect(english.steps.first.vessel, 'kadai');

    final telugu = parseRecipeText(captureSampleTelugu, id: 'telugu');
    expect(telugu.teluguName, 'టమాటా రసం');
    expect(telugu.ingredients, hasLength(5));
    expect(telugu.ingredients[3].teluguName, 'ఆవాలు');
    expect(telugu.steps, hasLength(2));
    expect(telugu.steps.first.seconds, 600);
    expect(telugu.steps.last.vessel, 'tadka pan');
  });

  test('dictated headings without punctuation split into sections', () {
    final draft = parseRecipeText(
      'Lemon rice ingredients 2 cups of rice, 1 lemon steps warm the rice in a kadai',
      id: 'speech',
    );
    expect(draft.name, 'Lemon rice');
    expect(draft.ingredients.map((item) => item.name), ['rice', 'lemon']);
    expect(draft.steps.single.vessel, 'kadai');
  });

  test(
    'ASCII, Unicode, and mixed kitchen fractions retain precise amounts',
    () {
      expect(parseIngredientLine('1/2 cup rice').amount, 0.5);
      expect(parseIngredientLine('1 3/4 cup rice').amount, 1.75);
      expect(parseIngredientLine('1½ tbsp of oil').amount, 1.5);
      expect(parseIngredientLine('1½ tbsp of oil').name, 'oil');
      expect(parseIngredientLine('1–2 red chillies').amount, isNull);
      expect(parseIngredientLine('salt to taste').amount, isNull);
    },
  );

  test(
    'JSON-LD ingredient lists and nested HowTo sections are editable data',
    () {
      final draft = parseRecipePage('''
<html><body>
<script type="application/ld+json">
{
 "@graph": [{"@type": "WebSite"},
  {
   "@type": ["Recipe", "Thing"],
   "name": "Vankaya &amp; tomato",
   "recipeYield": "6 servings",
   "recipeIngredient": ["1/2 cup tomatoes", "salt to taste"],
   "recipeInstructions": [
     {"@type":"HowToSection", "name": "Cook", "itemListElement": [
        {"@type":"HowToStep", "text":"Cook in a pressure cooker for 2 whistles."}
     ]},
     {"@type":"HowToStep", "text":"Rest for 5 minutes."}
   ]
  }]
}
</script>
</body></html>
''', id: 'web');
      expect(draft.name, 'Vankaya & tomato');
      expect(draft.servings, 6);
      expect(draft.ingredients.first.amount, 0.5);
      expect(draft.steps.first.whistles, 2);
      expect(draft.steps.last.seconds, 300);
    },
  );

  test(
    'visible headings can recover a recipe even without structured markup',
    () {
      final draft = parseRecipePage('''
<h1>Upma</h1>
<article>
  <h2>Ingredients</h2><ul><li>1 cup rava</li><li>2 cups water</li></ul>
  <h2>Steps</h2><ol><li>Roast the rava in a kadai.</li><li>Stir in water.</li></ol>
</article>
''', id: 'from-html');
      expect(draft.name, 'Upma');
      expect(draft.ingredients, hasLength(2));
      expect(draft.steps, hasLength(2));
    },
  );
}
