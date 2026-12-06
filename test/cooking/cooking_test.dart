import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/features/cooking/cooking.dart';

const _recipe = Recipe(
  id: 'test-cook',
  name: 'Kandi pappu',
  ingredients: [Ingredient(name: 'Toor dal')],
  steps: [
    RecipeStep(text: 'Cook the dal.', vessel: 'Pressure cooker', whistles: 2),
    RecipeStep(text: 'Simmer with water.', seconds: 90),
  ],
);

Future<void> _openCook(WidgetTester tester) async {
  await tester.tap(find.text('Open cook'));
  await tester.pumpAndSettle();
}

void main() {
  Future<void> launch(WidgetTester tester, CookbookStore store) =>
      tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                child: const Text('Open cook'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) =>
                        CookPage(store: store, recipeId: _recipe.id),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  testWidgets(
    'completes a cook and carries an actionable note to the next cook',
    (tester) async {
      const note = 'Use one less whistle next time.';
      const previous = 'Add lemon before serving.';
      final store = CookbookStore.memory();
      addTearDown(store.dispose);
      await store.saveRecipe(_recipe);
      await store.finishCook(
        _recipe.id,
        note: '$note $previous',
        reminders: [note, previous],
      );
      await launch(tester, store);
      await _openCook(tester);

      expect(find.text('2 reminders'), findsOneWidget);
      expect(find.text(note), findsNothing);
      await tester.tap(find.byKey(const ValueKey('gurtunda-banner')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reminder-0')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CheckboxListTile>(find.byKey(const ValueKey('reminder-0')))
            .value,
        isTrue,
      );

      await tester.tap(find.text('Start cooking'));
      await tester.pumpAndSettle();
      expect(find.text(note), findsNothing);
      expect(find.text(previous), findsOneWidget);
      await tester.tap(find.text('Whistle'));
      await tester.tap(find.text('Whistle'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);

      await tester.drag(
        find.byKey(const ValueKey('cook-step-text')),
        const Offset(-175, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 2'), findsOneWidget);
      expect(find.text('01:30'), findsOneWidget);
      await tester.tap(find.text('Start timer'));
      await tester.pump();
      expect(find.text('Pause'), findsOneWidget);
      await tester.tap(find.text('Pause'));
      await tester.pump();
      expect(find.text('Pause'), findsNothing);
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('01:30'), findsOneWidget);

      await tester.drag(
        find.byKey(const ValueKey('cook-step-text')),
        const Offset(175, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      await tester.tap(find.text('Next step'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish cooking'));
      await tester.pumpAndSettle();
      expect(find.text('ఎలా ఉంది?'), findsOneWidget);

      const next = 'Add a little ginger next time.';
      await tester.enterText(find.byType(TextField), next);
      await tester.ensureVisible(find.text('Save reflection'));
      await tester.tap(find.text('Save reflection'));
      await tester.pumpAndSettle();
      expect(store.sessionsFor(_recipe.id).first.note, next);
      expect(store.remindersFor(_recipe.id), [next]);

      await _openCook(tester);
      expect(find.text('1 reminder'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('gurtunda-banner')));
      await tester.pumpAndSettle();
      expect(find.text(next), findsOneWidget);
    },
  );

  testWidgets(
    'later records activity with no notes; child cooking stays read-only',
    (tester) async {
      final store = CookbookStore.memory();
      addTearDown(store.dispose);
      await store.saveRecipe(_recipe);
      await launch(tester, store);
      await _openCook(tester);
      await tester.tap(find.text('Start cooking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next step'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish cooking'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Add lemon.');
      await tester.ensureVisible(find.text('Talk to me later'));
      await tester.tap(find.text('Talk to me later'));
      await tester.pumpAndSettle();
      expect(store.sessionsFor(_recipe.id), isEmpty);
      expect(store.remindersFor(_recipe.id), isEmpty);
      final activityCount = store.activityFor(_recipe.id).length;

      await store.setChildMode(true);
      await _openCook(tester);
      await tester.tap(find.text('Start cooking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Whistle'));
      await tester.tap(find.text('Next step'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish cooking'));
      await tester.pumpAndSettle();

      expect(find.text('Open cook'), findsOneWidget);
      expect(store.activityFor(_recipe.id), hasLength(activityCount));
      expect(store.sessionsFor(_recipe.id), isEmpty);
    },
  );
}
