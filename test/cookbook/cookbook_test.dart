import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/core/ui.dart';
import 'package:tarataram/features/cookbook/cookbook.dart';
import 'package:tarataram/features/cookbook/nutrition.dart';
import 'package:tarataram/features/cookbook/presentation.dart';
import 'package:tarataram/features/cookbook/voice_memories.dart';

void main() {
  test(
    'search matches bilingual names, tags, legacy notes and family members',
    () {
      const recipe = Recipe(
        id: 'recipe',
        name: 'Curd rice',
        teluguName: 'పెరుగన్నం',
        tags: ['Festival'],
        story: 'Grandmother made it every Sunday.',
        notes: 'Add fresh ginger at the end.',
        lovedBy: ['Sravi'],
      );
      for (final term in [
        'CURD',
        'పెరుగన్నం',
        'festival',
        'sunday',
        'ginger',
        'Sravi',
        'curd sravi',
      ]) {
        expect(matchesRecipe(recipe, term), isTrue, reason: term);
      }
      expect(matchesRecipe(recipe, 'tamarind'), isFalse);
    },
  );

  test('kitchen measures render and parse common fractions', () {
    expect(kitchenQuantity(1), '1');
    expect(kitchenQuantity(1.5), '1½');
    expect(kitchenQuantity(.75), '¾');
    expect(kitchenQuantity(2 / 3), '⅔');
    expect(kitchenQuantity(1.14), '1.14');
    expect(parseKitchenAmount('1½'), 1.5);
    expect(parseKitchenAmount('1 1/2'), 1.5);
    expect(parseKitchenAmount('¾'), .75);
    expect(parseKitchenAmount('3 / 4'), .75);
    expect(parseKitchenAmount('1/0'), isNull);
    expect(parseKitchenAmount('Infinity'), isNull);
    expect(parseKitchenAmount('-1'), isNull);
  });

  test('partial nutrition lists missing values separately', () {
    const recipe = Recipe(
      id: 'recipe',
      name: 'Rice',
      servings: 2,
      ingredients: [
        Ingredient(name: 'Rice', amount: 100, unit: 'g'),
        Ingredient(name: 'Amma’s mix', amount: 1, unit: 'tsp'),
        Ingredient(name: 'Tomato'),
      ],
    );
    final preview = nutritionFor(recipe);
    expect(preview.protein, closeTo(3.565, .001));
    expect(preview.known, 1);
    expect(preview.unknown.map((item) => item.name), ['Amma’s mix', 'Tomato']);
  });

  test('recording WAV header describes mono PCM frames', () {
    final result = pcm16ToWav(
      Uint8List.fromList([0, 0, 255, 127]),
      sampleRate: 16000,
    );
    final header = ByteData.sublistView(result);
    expect(ascii.decode(result.sublist(0, 4)), 'RIFF');
    expect(header.getUint32(4, Endian.little), result.length - 8);
    expect(ascii.decode(result.sublist(8, 12)), 'WAVE');
    expect(header.getUint16(22, Endian.little), 1);
    expect(header.getUint32(24, Endian.little), 16000);
    expect(header.getUint16(34, Endian.little), 16);
    expect(header.getUint32(40, Endian.little), 4);
    expect(result.sublist(44), [0, 0, 255, 127]);
  });

  testWidgets('category and bilingual search narrow seed recipes', (
    tester,
  ) async {
    final store = CookbookStore.memory();
    addTearDown(store.dispose);
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: CookbookPage(
            store: store,
            onCapture: () {},
            onOpen: (_) {},
            onEdit: (_) {},
          ),
        ),
      ),
    );
    expect(store.recipes, hasLength(4));
    await tester.tap(find.widgetWithText(FilterChip, 'Breakfast'));
    await tester.pumpAndSettle();
    expect(find.text('Rava upma'), findsOneWidget);
    expect(find.text('Tomato rice'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'All recipes'));
    await tester.enterText(
      find.byKey(const Key('cookbook-search')),
      'టమాటా అన్నం',
    );
    await tester.pumpAndSettle();
    expect(find.text('Tomato rice'), findsOneWidget);
    expect(find.text('Rava upma'), findsNothing);
  });

  testWidgets('swipes edit and delete only in adult mode', (tester) async {
    final store = CookbookStore.memory();
    addTearDown(store.dispose);
    Recipe? edited;
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: CookbookPage(
            store: store,
            onCapture: () {},
            onOpen: (_) {},
            onEdit: (recipe) => edited = recipe,
          ),
        ),
      ),
    );
    final row = find.byKey(const Key('recipe-seed-rice'));
    await tester.drag(row, const Offset(330, 0));
    await tester.pumpAndSettle();
    expect(edited?.id, 'seed-rice');
    await tester.drag(row, const Offset(-330, 0));
    await tester.pumpAndSettle();
    expect(find.text('Delete this recipe?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(store.recipeById('seed-rice'), isNull);
    await store.setChildMode(true);
    await tester.pumpAndSettle();
    expect(find.byType(Dismissible), findsNothing);
    expect(find.byTooltip('Recipe actions'), findsNothing);
    expect(find.text('Add recipe'), findsNothing);
    expect(find.text('Tomato rice'), findsOneWidget);
  });

  testWidgets(
    'large-text Telugu detail keeps cooking control and scales servings',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(350, 720);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final store = CookbookStore.memory();
      addTearDown(store.dispose);
      Recipe? cooking;
      await tester.pumpWidget(
        _host(
          RecipeDetailPage(
            store: store,
            recipeId: 'seed-rice',
            onCook: (recipe) => cooking = recipe,
            onShare: (_) {},
            onEdit: (_) {},
          ),
          locale: const Locale('te'),
          textScaler: const TextScaler.linear(1.7),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('1½ కప్పు'), findsOneWidget);
      final less = find.byTooltip('తక్కువ వడ్డనలు');
      await tester.ensureVisible(less);
      await tester.pumpAndSettle();
      await tester.tap(less);
      await tester.pump();
      await tester.tap(less);
      await tester.pumpAndSettle();
      expect(find.text('¾ కప్పు'), findsOneWidget);
      await tester.tap(find.byKey(const Key('start-recipe-cook')));
      expect(cooking?.id, 'seed-rice');
    },
  );

  testWidgets('editing saves recipe metadata and preserves its steps', (
    tester,
  ) async {
    final store = CookbookStore.memory();
    addTearDown(store.dispose);
    final original = store.recipeById('seed-rice')!;
    Recipe? saved;
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                saved = await Navigator.push<Recipe>(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        RecipeEditorPage(store: store, draft: original),
                  ),
                );
              },
              child: const Text('Open editor'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('recipe-name')), 'Sunday rice');
    await tester.tap(find.byKey(const Key('save-recipe')));
    await tester.pumpAndSettle();
    expect(saved?.name, 'Sunday rice');
    expect(saved?.steps.first.text, original.steps.first.text);
    expect(store.recipeById(original.id)?.name, 'Sunday rice');
  });
}

Widget _host(
  Widget child, {
  Locale locale = const Locale('en'),
  TextScaler textScaler = TextScaler.noScaling,
}) => MaterialApp(
  locale: locale,
  supportedLocales: const [Locale('en'), Locale('te')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: kitchenTheme(Brightness.light),
  builder: (context, content) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: textScaler),
    child: content!,
  ),
  home: child,
);
