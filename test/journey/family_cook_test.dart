import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/main.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('capture and save a family recipe through its normal screens', (
    tester,
  ) async {
    final store = CookbookStore.memory();
    await tester.pumpWidget(TarataramApp(store: store));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Add recipe'));
    await tapVisible(tester, find.text('Load sample'));
    await tapVisible(tester, find.text('Review draft'));
    expect(find.text('Save recipe'), findsOneWidget);
    await tapVisible(tester, find.text('Save recipe'));
    expect(store.recipes, hasLength(5));
    expect(store.activityFor(store.recipes.last.id).first.cookName, 'Harsha');
    expect(find.text('Start cooking'), findsOneWidget);
  });

  testWidgets(
    'next cook finds the actionable note and child mode can still cook',
    (tester) async {
      final store = CookbookStore.memory();
      await tester.pumpWidget(TarataramApp(store: store));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('cookbook-search')), 'అన్నం');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('recipe-seed-rice')));
      await tapVisible(tester, find.text('Start cooking'));
      await tapVisible(tester, find.text('Start cooking'));
      await tapVisible(tester, find.text('Next step'));
      await tapVisible(tester, find.text('Whistle'));
      expect(find.text('1 / 3'), findsOneWidget);
      await tapVisible(tester, find.text('Next step'));
      await tapVisible(tester, find.text('Finish cooking'));
      final note = find.byType(TextField).last;
      await tester.ensureVisible(note);
      await tester.enterText(note, 'Use one less whistle next time.');
      await tapVisible(tester, find.text('Save reflection'));
      expect(store.sessionsFor('seed-rice').single.cookName, 'Harsha');
      expect(store.remindersFor('seed-rice'), hasLength(1));

      await store.selectCook('sravi');
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Start cooking'));
      expect(find.text('1 reminder'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('gurtunda-banner')));
      expect(find.textContaining('one less whistle'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('reminder-0')));
      await tapVisible(tester, find.text('Start cooking'));
      expect(find.textContaining('one less whistle'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await store.setChildMode(true);
      await tester.pumpWidget(TarataramApp(store: store));
      await tester.pumpAndSettle();
      expect(find.text('Add recipe'), findsNothing);
      await expectLater(
        store.finishCook('seed-rice', mood: Mood.makeAgain),
        throwsStateError,
      );
    },
  );
}
