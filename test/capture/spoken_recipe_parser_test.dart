import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/features/capture/capture_parser.dart';
import 'package:tarataram/features/capture/spoken_recipe_parser.dart';

void main() {
  test('structured samples keep ingredients and countable cooking steps', () {
    final english = parseSpokenRecipe(captureSample, id: 'english');
    expect(english.name, 'Tomato rasam');
    expect(english.ingredients, hasLength(5));
    expect(english.ingredients[3].amount, .5);
    expect(english.steps.map((step) => step.seconds), [600, null, null]);
    expect(english.steps.first.vessel, 'kadai');

    final telugu = parseSpokenRecipe(captureSampleTelugu, id: 'telugu');
    expect(telugu.teluguName, 'టమాటా రసం');
    expect(telugu.ingredients, hasLength(5));
    expect(telugu.ingredients[3].teluguName, 'ఆవాలు');
    expect(telugu.steps, hasLength(2));
    expect(telugu.steps.first.seconds, 600);
  });

  test('spoken headings work without punctuation', () {
    final draft = parseSpokenRecipe(
      'Lemon rice ingredients two cups rice, one lemon steps warm the rice in a kadai',
      id: 'speech',
    );
    expect(draft.name, 'Lemon rice');
    expect(draft.ingredients.map((item) => item.name), ['rice', 'lemon']);
    expect(draft.ingredients.map((item) => item.amount), [2.0, 1.0]);
    expect(draft.steps.single.vessel, 'kadai');
  });

  test('English narration separates a list from ordinary instructions', () {
    final draft = parseSpokenRecipe(
      "Today we're making tomato dal. You'll need one and a half cups of toor dal, "
      'two tomatoes and half a teaspoon of turmeric. First, rinse the dal. '
      'Next, cook everything in a pressure cooker for three whistles. '
      'Simmer for five minutes. This serves six. '
      'Tip: Add lemon juice just before serving.',
      id: 'speech',
    );
    expect(draft.name, 'tomato dal');
    expect(draft.servings, 6);
    expect(draft.ingredients.map((ingredient) => ingredient.name), [
      'toor dal',
      'tomatoes',
      'turmeric',
    ]);
    expect(draft.ingredients.map((ingredient) => ingredient.amount), [
      1.5,
      2,
      .5,
    ]);
    expect(draft.steps, hasLength(3));
    expect(draft.steps[1].whistles, 3);
    expect(draft.steps[2].seconds, 300);
    expect(draft.notes, 'Add lemon juice just before serving');
  });

  test('mixed speech keeps both scripts and extracts only stated metadata', () {
    final draft = parseSpokenRecipe(
      'Recipe name: Tomato dal. Telugu name: టమాటా పప్పు. '
      'Ingredients: ఒక కప్పు కందిపప్పు, two tomatoes, అర టీస్పూన్ పసుపు. '
      'Steps: ముందుగా పప్పు కడగండి. Add tomatoes in the కుక్కర్ for మూడు whistles. '
      'తర్వాత ఐదు నిమిషాలు మరిగించండి. Servings: ఆరు. '
      'Category: Lunch. Tags: Family, Weeknight.',
      id: 'mixed',
    );
    expect(draft.name, 'Tomato dal');
    expect(draft.teluguName, 'టమాటా పప్పు');
    expect(draft.ingredients.map((item) => item.amount), [1, 2, .5]);
    expect(draft.ingredients.last.teluguName, 'పసుపు');
    expect(draft.steps, hasLength(3));
    expect(
      draft.steps[1].text,
      'Add tomatoes in the కుక్కర్ for మూడు whistles',
    );
    expect(draft.steps[1].whistles, 3);
    expect(draft.steps.last.seconds, 300);
    expect(draft.servings, 6);
    expect(draft.category, 'Lunch');
    expect(draft.tags, ['Family', 'Weeknight']);
  });

  test('a Telugu recipe can use natural phrasing and Telugu numerals', () {
    final draft = parseSpokenRecipe(
      'ఈ రోజు మనం టమాటా రసం తయారు చేద్దాం. '
      'రెండు టమాటాలు, ఒక కప్పు నీళ్లు, తగినంత ఉప్పు కావాలి. '
      'ముందుగా టమాటాలను కట్ చేయండి. తర్వాత ౫ నిమిషాలు మరిగించండి.',
      id: 'telugu',
    );
    expect(draft.teluguName, 'టమాటా రసం');
    expect(draft.ingredients.map((item) => item.name), [
      'టమాటాలు',
      'నీళ్లు',
      'తగినంత ఉప్పు',
    ]);
    expect(draft.steps, hasLength(2));
    expect(draft.steps.last.seconds, 300);
  });

  test('measured ingredients can be recovered directly from instructions', () {
    final draft = parseSpokenRecipe(
      "Let's make upma. Heat two tablespoons of oil in a kadai. "
      'Add one cup of rava and half a teaspoon of cumin. '
      'Add two tomatoes. Then stir until toasted.',
      id: 'speech',
    );
    expect(draft.ingredients.map((item) => item.name), [
      'oil',
      'rava',
      'cumin',
      'tomatoes',
    ]);
    expect(draft.ingredients.map((item) => item.amount), [2, 1, .5, 2]);
    expect(draft.steps, hasLength(4));
  });

  test(
    'splits Telugu speech without punctuation into ingredients and steps',
    () {
      final draft = parseSpokenRecipe(
        'టమాటా పప్పు పదార్థాలు ఒక కప్పు కంది పప్పు రెండు టమాటాలు అరచెంచా పసుపు '
        'దశలు పప్పు కడగండి టమాటాలు పసుపు వేసి మూడు విజిల్స్ వచ్చే వరకు ఉడికించండి',
        id: 'telugu-audio',
      );
      expect(draft.name, 'టమాటా పప్పు');
      expect(draft.ingredients.map((item) => item.name), [
        'కంది పప్పు',
        'టమాటాలు',
        'పసుపు',
      ]);
      expect(draft.ingredients.map((item) => item.amount), [1, 2, .5]);
      expect(draft.ingredients.last.unit, 'చెంచా');
      expect(draft.steps, hasLength(2));
      expect(draft.steps.last.whistles, 3);
    },
  );

  test('keeps an unclear transcript for review without inventing fields', () {
    final draft = parseSpokenRecipe(
      'My grandmother used to make something every morning. I remember the smell.',
      id: 'unclear',
    );
    expect(draft.name, isEmpty);
    expect(draft.ingredients, isEmpty);
    expect(draft.steps, isEmpty);
    expect(draft.notes, contains('I remember the smell'));
  });
}
