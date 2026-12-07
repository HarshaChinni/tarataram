import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/main.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'manual entry reaches editor and saves a structured recipe on iOS',
    (tester) async {
      final store = await CookbookStore.open();
      await tester.pumpWidget(TarataramApp(store: store));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Add recipe'));
      await tester.enterText(
        find.byKey(const Key('capture-text')),
        'Family lemon rice\nIngredients:\n2 cups cooked rice\n1 lemon\nSteps:\nMix lemon juice into cooked rice.',
      );
      await tester.pump(const Duration(seconds: 1));
      debugPrint('CHECKPOINT manual_keyboard');
      await Future<void>.delayed(const Duration(seconds: 4));
      await tap(tester, find.text('Review draft'));
      if (find.text('Open editor').evaluate().isNotEmpty) {
        await tap(tester, find.text('Open editor'));
      }
      debugPrint('CHECKPOINT manual_editor');
      await Future<void>.delayed(const Duration(seconds: 3));
      expect(find.text('Save recipe'), findsOneWidget);
      await tap(tester, find.text('Save recipe'));
      expect(store.recipes.last.name, 'Family lemon rice');
      expect(store.recipes.last.ingredients, isNotEmpty);
      expect(store.recipes.last.steps, isNotEmpty);
    },
    skip: !Platform.isIOS,
  );

  testWidgets('public recipe imports into editable editor and saves on iOS', (
    tester,
  ) async {
    final store = await CookbookStore.open();
    await tester.pumpWidget(TarataramApp(store: store));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Add recipe'));
    await tap(tester, find.text('Web link'));
    await tester.enterText(
      find.byKey(const Key('capture-url')),
      'https://www.indianhealthyrecipes.com/tomato-rice-recipe/',
    );
    await tester.pump();
    await tester.tap(find.text('Import and review'));
    for (
      var i = 0;
      i < 90 && find.text('Save recipe').evaluate().isEmpty;
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('Open editor').evaluate().isNotEmpty) {
        await tester.tap(find.text('Open editor'));
        await tester.pumpAndSettle();
      }
    }
    expect(find.text('Save recipe'), findsOneWidget);
    debugPrint('CHECKPOINT web_editor');
    await Future<void>.delayed(const Duration(seconds: 3));
    await tap(tester, find.text('Save recipe'));
    expect(store.recipes.last.ingredients, isNotEmpty);
    expect(store.recipes.last.steps, isNotEmpty);
    expect(store.recipes.last.name.toLowerCase(), contains('tomato'));
    final reopened = await CookbookStore.open();
    expect(reopened.recipeById(store.recipes.last.id)?.ingredients, isNotEmpty);
    expect(reopened.recipeById(store.recipes.last.id)?.steps, isNotEmpty);
  }, skip: !Platform.isIOS);
}
