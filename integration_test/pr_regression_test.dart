import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:tarataram/main.dart' as app;

class _TestVaultPath extends PathProviderPlatform {
  _TestVaultPath(this.directory);

  final Directory directory;

  @override
  Future<String> getApplicationSupportPath() async => directory.path;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  final target = finder.first;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target.hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _waitForRecipeDetail(WidgetTester tester) async {
  // Saving schedules navigation after the disk write, which can finish after
  // pumpAndSettle has observed a frame without an animation.
  final startCooking = find.text('Start cooking');
  final elapsed = Stopwatch()..start();
  while (startCooking.evaluate().isEmpty &&
      elapsed.elapsed < const Duration(seconds: 10)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(startCooking, findsOneWidget);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture, cook and reopen a recipe with its saved reflection', (
    tester,
  ) async {
    final vault = await Directory.systemTemp.createTemp('tarataram-pr-');
    final originalPaths = PathProviderPlatform.instance;
    // Use the normal startup and disk writes with a fresh vault on every run.
    PathProviderPlatform.instance = _TestVaultPath(vault);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      PathProviderPlatform.instance = originalPaths;
      await vault.delete(recursive: true);
    });

    const title = 'Family lemon rice';
    const firstStep = 'Mix lemon juice into the rice.';
    const secondStep = 'Serve warm.';
    const reflection = 'Use less lemon juice next time.';

    app.main();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Add recipe'));
    final capture = find.byKey(const ValueKey('capture-text'));
    await tester.ensureVisible(capture);
    await tester.enterText(
      capture,
      '$title\nIngredients:\n2 cups cooked rice\n1 lemon\n'
      'Steps:\n1. $firstStep\n2. $secondStep',
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Review draft'));
    await _tap(tester, find.text('Save recipe'));
    await _waitForRecipeDetail(tester);

    await _tap(tester, find.text('Start cooking'));
    await _tap(tester, find.text('Start cooking'));
    expect(find.text(firstStep), findsOneWidget);
    await _tap(tester, find.text('Next step'));
    expect(find.text(secondStep), findsOneWidget);
    await _tap(tester, find.text('Finish cooking'));

    final note = find.byType(EditableText);
    await tester.ensureVisible(note);
    await tester.enterText(note, reflection);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Save reflection'));
    await _waitForRecipeDetail(tester);

    // Drop the widget tree so startup reads the saved vault into a new store.
    await tester.pumpWidget(const SizedBox.shrink());
    app.main();
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('cookbook-search')),
      'Family lemon',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await _tap(tester, find.text(title));
    await _tap(tester, find.text('Start cooking'));
    expect(find.text('1 reminder'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('gurtunda-banner')));
    expect(find.textContaining(reflection), findsOneWidget);
  });
}
