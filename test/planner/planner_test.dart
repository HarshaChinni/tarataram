import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/features/planner/pantry.dart';
import 'package:tarataram/features/planner/planner.dart';

void main() {
  testWidgets('plans, moves, removes, and suggests a meal for today', (
    tester,
  ) async {
    final store = CookbookStore.memory();
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PlannerPage(store: store)),
      ),
    );

    await tester.tap(find.byTooltip('Add to Breakfast'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pressure cooker rice'));
    await tester.pumpAndSettle();
    expect(store.meals.single.slot, MealSlot.breakfast);
    expect(store.meals.single.day, calendarDay(DateTime.now()));

    await tester.tap(find.byTooltip('Meal options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Lunch'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Move meal'));
    await tester.pumpAndSettle();
    expect(store.meals.single.slot, MealSlot.lunch);

    await tester.tap(find.byTooltip('Meal options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(store.meals, isEmpty);

    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('pantry-ingredients')),
      'బియ్యం',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Ready to cook'), findsOneWidget);
    await tester.tap(find.text('Plan for today').first);
    await tester.pumpAndSettle();
    expect(store.meals.single.recipeId, 'seed-rice');
    expect(store.meals.single.slot, mealSlotAt(DateTime.now()));

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('This week’s table'),
      300,
      scrollable: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    expect(find.text('Grains · 1'), findsOneWidget);
  });

  testWidgets('child mode hides plan editing and today scheduling', (
    tester,
  ) async {
    final store = CookbookStore.memory();
    addTearDown(store.dispose);
    await store.setChildMode(true);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PlannerPage(store: store)),
      ),
    );

    expect(find.byTooltip('Add to Breakfast'), findsNothing);
    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();
    expect(find.text('Plan for today'), findsNothing);
  });
}
