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

  testWidgets('a pantry suggestion can be added to a meal in another month', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = CookbookStore.memory();
    addTearDown(store.dispose);
    final now = DateTime.now();
    final day = DateTime(now.year, now.month + 1, 15);
    const dates = DefaultMaterialLocalizations();
    await store.scheduleMeal('seed-rice', now, mealSlotAt(now));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PlannerPage(store: store)),
      ),
    );

    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('pantry-ingredients')),
      'rice',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    final riceCard = find.ancestor(
      of: find.text('Pressure cooker rice'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: riceCard, matching: find.text('Planned for today')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: riceCard,
        matching: find.text('Choose date and meal'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(OutlinedButton, dates.formatFullDate(now)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(dates.nextMonthTooltip));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CalendarDatePicker),
        matching: find.text('15'),
      ),
    );
    await tester.tap(find.text(dates.okButtonLabel));
    await tester.pumpAndSettle();

    for (final slot in ['Breakfast', 'Lunch', 'Snack', 'Dinner']) {
      expect(find.widgetWithText(ChoiceChip, slot), findsOneWidget);
    }
    await tester.tap(find.widgetWithText(ChoiceChip, 'Snack'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add to plan'));
    await tester.pumpAndSettle();

    expect(store.meals, hasLength(2));
    final planned = store.meals.singleWhere((meal) => meal.day == day);
    expect(planned.recipeId, 'seed-rice');
    expect(planned.slot, MealSlot.snack);
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text(dates.formatFullDate(day)), findsOneWidget);
    final snackCard = find.ancestor(
      of: find.text('Snack'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(
        of: snackCard,
        matching: find.text('Pressure cooker rice'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('child mode hides plan editing and pantry scheduling', (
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
    expect(find.text('Choose date and meal'), findsNothing);
  });
}
