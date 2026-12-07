import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android tabs stay steady at scroll limits and still scroll', (
    tester,
  ) async {
    final store = CookbookStore.memory();
    await tester.pumpWidget(TarataramApp(store: store));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('cookbook-search')),
      'no recipe matches this',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('No recipes match.'), findsOneWidget);

    final stretchByTab = <String, double>{};
    const tabs = ['Cookbook', 'Planner', 'More'];
    for (final tab in tabs) {
      if (tab != 'Cookbook') {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
      }
      final view = tab == 'Cookbook'
          ? find.byType(CustomScrollView).first
          : find.byType(ListView).first;
      final dragStart = tester.getRect(view).center;
      final gesture = await tester.startGesture(dragStart);
      await gesture.moveBy(const Offset(0, 75));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveBy(const Offset(0, 120));
      await tester.pump(const Duration(milliseconds: 16));
      final stretched = tester.widgetList<StretchEffect>(
        find.byWidgetPredicate(
          (widget) => widget is StretchEffect && widget.axis == Axis.vertical,
        ),
      );
      stretchByTab[tab] = stretched.fold<double>(
        0,
        (strength, effect) => strength + effect.stretchStrength.abs(),
      );
      await gesture.up();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Planner'));
    await tester.pumpAndSettle();
    final planner = find.byType(ListView).first;
    final scrollable = find
        .descendant(of: planner, matching: find.byType(Scrollable))
        .first;
    final position = tester.state<ScrollableState>(scrollable).position;
    final start = position.pixels;
    await tester.drag(planner, const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(start));
    expect(stretchByTab, {for (final tab in tabs) tab: 0.0});
  }, skip: !Platform.isAndroid);
}
