import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('hybrid detail shows real sections and opens cooking', (
    tester,
  ) async {
    final store = CookbookStore.memory();
    addTearDown(store.dispose);
    await store.finishCook(
      'seed-tomato-rice',
      note: 'Use less salt next time.',
      reminders: ['Use less salt next time.'],
    );
    await tester.pumpWidget(TarataramApp(store: store));
    await tester.pumpAndSettle();
    final recipe = find.byKey(const ValueKey('recipe-seed-tomato-rice'));
    await tester.ensureVisible(recipe);
    await tester.tap(recipe);
    await tester.pumpAndSettle();

    await tester.tap(find.text('గుర్తుందా?'));
    await tester.pumpAndSettle();
    expect(find.text('Use less salt next time.'), findsOneWidget);
    for (final (tab, label) in [
      ('Steps', 'Steps'),
      ('Memories', 'Voice memories'),
      ('History', 'Reflections'),
    ]) {
      await tester.tap(find.widgetWithText(ChoiceChip, tab));
      await tester.pumpAndSettle();
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('Use less salt next time.'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('start-recipe-cook')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('gurtunda-banner')), findsOneWidget);
  });
}
