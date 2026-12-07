import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/core/ui.dart';
import 'package:tarataram/features/capture/dictation.dart';

import 'pantry.dart';
import 'shopping_list.dart';

enum _View { week, pantry }

enum _MealAction { move, remove }

class PlannerPage extends StatefulWidget {
  const PlannerPage({super.key, required this.store});

  final CookbookStore store;

  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  late DateTime _day = calendarDay(DateTime.now());
  final _pantry = TextEditingController();
  _View _view = _View.week;

  @override
  void initState() {
    super.initState();
    _pantry.addListener(_updatePantry);
  }

  void _updatePantry() => setState(() {});

  @override
  void dispose() {
    _pantry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            key: PageStorageKey(_view),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              SegmentedButton<_View>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: _View.week,
                    icon: const Icon(Icons.calendar_view_week_outlined),
                    label: Text(tr(context, 'Week', 'వారం')),
                  ),
                  ButtonSegment(
                    value: _View.pantry,
                    icon: const Icon(Icons.kitchen_outlined),
                    label: Text(tr(context, 'Pantry', 'సరుకులు')),
                  ),
                ],
                selected: {_view},
                onSelectionChanged: (value) {
                  FocusScope.of(context).unfocus();
                  setState(() => _view = value.single);
                },
              ),
              const SizedBox(height: 18),
              if (_view == _View.week) ..._week() else ..._pantryView(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _week() {
    final start = mondayOf(_day);
    final end = shiftDay(start, 6);
    final today = calendarDay(DateTime.now());
    final dates = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    return [
      Row(
        children: [
          IconButton(
            tooltip: tr(context, 'Previous week', 'ముందరి వారం'),
            onPressed: () => setState(() => _day = shiftDay(_day, -7)),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              '${dates.formatShortDate(start)} – ${dates.formatShortDate(end)}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ),
          IconButton(
            tooltip: tr(context, 'Next week', 'తర్వాతి వారం'),
            onPressed: () => setState(() => _day = shiftDay(_day, 7)),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth / 7;
          final cellWidth = width < 46 ? 46.0 : width;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var offset = 0; offset < 7; offset++)
                  SizedBox(
                    width: cellWidth,
                    child: _dayButton(
                      shiftDay(start, offset),
                      today: today,
                      dates: dates,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: Text(
              dates.formatFullDate(_day),
              style: theme.textTheme.titleLarge,
            ),
          ),
          if (_day != today)
            TextButton(
              onPressed: () => setState(() => _day = today),
              child: Text(tr(context, 'Today', 'ఈ రోజు')),
            ),
        ],
      ),
      const SizedBox(height: 8),
      for (final slot in MealSlot.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _slotCard(slot),
        ),
      const SizedBox(height: 18),
      _weeklyTable(start),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed:
            !widget.store.meals.any((meal) {
              final day = calendarDay(meal.day);
              return !day.isBefore(start) && day.isBefore(shiftDay(start, 7));
            })
            ? null
            : () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => ShoppingListPage(
                    items: shoppingItems(
                      recipes: widget.store.recipes,
                      meals: widget.store.meals,
                      week: start,
                      pantry: _pantry.text,
                    ),
                  ),
                ),
              ),
        icon: const Icon(Icons.shopping_basket_outlined),
        label: Text(tr(context, 'Shopping list', 'కొనుగోలు జాబితా')),
      ),
    ];
  }

  Widget _dayButton(
    DateTime day, {
    required DateTime today,
    required MaterialLocalizations dates,
  }) {
    final theme = Theme.of(context);
    final selected = _day == day;
    final isToday = day == today;
    void select() => setState(() => _day = day);
    final color = selected
        ? theme.colorScheme.onSecondaryContainer
        : theme.colorScheme.onSurface;
    return Tooltip(
      message: dates.formatFullDate(day),
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        selected: selected,
        label: dates.formatFullDate(day),
        onTap: select,
        excludeSemantics: true,
        child: Material(
          color: selected
              ? theme.colorScheme.secondaryContainer
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: select,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      dates.narrowWeekdays[day.weekday % 7],
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: color,
                      ),
                    ),
                    Text(
                      dates.formatDecimal(day.day),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: color,
                      ),
                    ),
                    if (isToday)
                      Icon(Icons.circle, size: 6, color: color)
                    else
                      const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _slotCard(MealSlot slot) {
    final meals = widget.store.meals.where(
      (entry) => calendarDay(entry.day) == _day && entry.slot == slot,
    );
    final label = _mealLabel(context, slot);
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(_mealIcon(slot), color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label, style: theme.textTheme.titleMedium),
                ),
                if (!widget.store.childMode)
                  IconButton(
                    tooltip: tr(
                      context,
                      'Add to $label',
                      '$label కోసం చేర్చండి',
                    ),
                    onPressed: () => _chooseRecipe(slot),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
              ],
            ),
            if (meals.isEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 34, bottom: 12),
                child: Text(
                  tr(context, 'No meal planned', 'ఏ వంటకం ఖరారు కాలేదు'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            for (final entry in meals) _mealRow(entry),
          ],
        ),
      ),
    );
  }

  Widget _mealRow(MealPlanEntry entry) {
    final recipe = widget.store.recipeById(entry.recipeId);
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 34),
      title: Text(
        recipe == null
            ? tr(context, 'Recipe unavailable', 'వంటకం అందుబాటులో లేదు')
            : localized(context, recipe.name, recipe.teluguName),
      ),
      trailing: widget.store.childMode
          ? null
          : PopupMenuButton<_MealAction>(
              tooltip: tr(context, 'Meal options', 'భోజన ఎంపికలు'),
              onSelected: (action) {
                switch (action) {
                  case _MealAction.move:
                    _moveMeal(entry);
                  case _MealAction.remove:
                    _change(() => widget.store.removeMeal(entry.id));
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _MealAction.move,
                  child: Text(tr(context, 'Move', 'మార్చండి')),
                ),
                PopupMenuItem(
                  value: _MealAction.remove,
                  child: Text(tr(context, 'Remove', 'తీసివేయండి')),
                ),
              ],
            ),
    );
  }

  Future<void> _chooseRecipe(MealSlot slot) async {
    final day = _day;
    final used = {
      for (final meal in widget.store.meals)
        if (calendarDay(meal.day) == day && meal.slot == slot) meal.recipeId,
    };
    final recipes = [
      for (final recipe in widget.store.recipes)
        if (!used.contains(recipe.id)) recipe,
    ];
    final chosen = await showModalBottomSheet<Recipe>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => _RecipePicker(recipes: recipes, slot: slot),
    );
    if (!mounted || chosen == null) return;
    await _change(() => widget.store.scheduleMeal(chosen.id, day, slot));
  }

  Future<void> _moveMeal(MealPlanEntry entry) async {
    final destination = await _chooseDestination((
      day: calendarDay(entry.day),
      slot: entry.slot,
    ));
    if (!mounted || destination == null) return;
    final saved = await _change(
      () => widget.store.moveMeal(entry.id, destination.day, destination.slot),
    );
    if (mounted && saved) setState(() => _day = destination.day);
  }

  Future<_Destination?> _chooseDestination(
    _Destination initial, {
    Recipe? recipe,
  }) => showModalBottomSheet<_Destination>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) =>
        _MealDestinationSheet(initial: initial, recipe: recipe),
  );

  Future<void> _choosePantryMeal(Recipe recipe) async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final destination = await _chooseDestination((
      day: calendarDay(now),
      slot: mealSlotAt(now),
    ), recipe: recipe);
    if (!mounted || destination == null) return;
    await _schedulePantryMeal(recipe, destination);
  }

  Future<void> _schedulePantryMeal(
    Recipe recipe,
    _Destination destination,
  ) async {
    final (day: day, slot: slot) = destination;
    final saved = await _change(
      () => widget.store.scheduleMeal(recipe.id, day, slot),
    );
    if (!mounted || !saved) return;
    setState(() => _day = day);
    final name = localized(context, recipe.name, recipe.teluguName);
    final meal = _mealLabel(context, slot);
    final today = calendarDay(DateTime.now()) == day;
    final date = MaterialLocalizations.of(context).formatFullDate(day);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          today
              ? tr(
                  context,
                  '$name is planned for today’s $meal.',
                  'ఈ రోజు $meal కోసం $name చేర్చబడింది.',
                )
              : tr(
                  context,
                  '$name is planned for $meal on $date.',
                  '$date నాడు $meal కోసం $name చేర్చబడింది.',
                ),
        ),
      ),
    );
  }

  Future<bool> _change(Future<void> Function() action) async {
    if (widget.store.childMode) return false;
    try {
      await action();
      return true;
    } catch (_) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'Could not update the plan.',
              'ప్రణాళికను మార్చలేకపోయాము.',
            ),
          ),
        ),
      );
      return false;
    }
  }

  List<Widget> _pantryView() {
    final theme = Theme.of(context);
    final matches = matchPantry(widget.store.recipes, _pantry.text);
    final now = DateTime.now();
    final slot = mealSlotAt(now);
    final scheduled = {
      for (final entry in widget.store.meals)
        if (calendarDay(entry.day) == calendarDay(now) && entry.slot == slot)
          entry.recipeId,
    };
    return [
      TextField(
        controller: _pantry,
        key: const ValueKey('pantry-ingredients'),
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => FocusScope.of(context).unfocus(),
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        decoration: InputDecoration(
          labelText: tr(
            context,
            'What’s in your kitchen?',
            'మీ వంటింట్లో ఏముంది?',
          ),
          hintText: tr(
            context,
            'Rice, tomatoes, dal',
            'బియ్యం, టమాటాలు, పప్పు',
          ),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_pantry.text.isNotEmpty)
                IconButton(
                  tooltip: tr(
                    context,
                    'Clear ingredients',
                    'సరుకులు తొలగించండి',
                  ),
                  onPressed: _pantry.clear,
                  icon: const Icon(Icons.close),
                ),
              DictationButton(controller: _pantry),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        tr(
          context,
          'Use commas between ingredients. Salt, water, and oil are staples.',
          'సరుకుల మధ్య కామాలు పెట్టండి. ఉప్పు, నీరు, నూనె ఎప్పుడూ ఉన్నట్టే.',
        ),
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: 24),
      Text(
        tr(context, 'What can I cook right now?', 'ఇప్పుడు ఏం వండుకోవచ్చు?'),
        style: theme.textTheme.titleLarge,
      ),
      const SizedBox(height: 8),
      if (matches.isEmpty)
        Text(
          tr(
            context,
            'Recipes with ingredients will appear here.',
            'సరుకులు ఉన్న వంటకాలు ఇక్కడ కనిపిస్తాయి.',
          ),
        ),
      for (final match in matches)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _pantryCard(match, slot, scheduled.contains(match.recipe.id)),
        ),
    ];
  }

  Widget _pantryCard(PantryMatch match, MealSlot slot, bool scheduled) {
    final theme = Theme.of(context);
    final recipe = match.recipe;
    final missing = match.missing.map(
      (ingredient) =>
          localized(context, ingredient.name, ingredient.teluguName),
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              localized(context, recipe.name, recipe.teluguName),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            if (match.canCook)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tr(context, 'Ready to cook', 'వంటకు సరుకులు సిద్ధం'),
                    ),
                  ),
                ],
              )
            else
              Text(
                tr(
                  context,
                  'Still need ${missing.join(', ')}',
                  'ఇంకా కావాల్సినవి ${missing.join(', ')}',
                ),
              ),
            if (!widget.store.childMode) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: scheduled
                        ? null
                        : () => _schedulePantryMeal(recipe, (
                            day: calendarDay(DateTime.now()),
                            slot: slot,
                          )),
                    style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                    icon: Icon(scheduled ? Icons.check : Icons.add),
                    label: Text(
                      scheduled
                          ? tr(
                              context,
                              'Planned for today',
                              'ఈ రోజుకు చేర్చబడింది',
                            )
                          : tr(context, 'Plan for today', 'ఈ రోజుకు చేర్చండి'),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _choosePantryMeal(recipe),
                    style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                      tr(
                        context,
                        'Choose date and meal',
                        'తేదీ, భోజనం ఎంచుకోండి',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _weeklyTable(DateTime start) {
    final theme = Theme.of(context);
    final variety = weekVariety(
      meals: widget.store.meals,
      recipes: widget.store.recipes,
      week: start,
    );
    final present = variety.entries.where((entry) => entry.value > 0);
    final absent = variety.entries.where((entry) => entry.value == 0);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(context, 'This week’s table', 'ఈ వారం భోజన బల్ల'),
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (present.isEmpty)
              Text(
                tr(
                  context,
                  'Planned meals will show the food groups on your table.',
                  'ప్రణాళికలోని వంటకాల ఆహార వర్గాలు ఇక్కడ కనిపిస్తాయి.',
                ),
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final entry in present)
                    Chip(
                      label: Text(
                        '${_foodGroup(context, entry.key)} · ${entry.value}',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                tr(
                  context,
                  'Counts are planned meals.',
                  'సంఖ్యలు ప్రణాళికలోని భోజనాలను సూచిస్తాయి.',
                ),
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (absent.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                tr(context, 'Worth inviting', 'బల్లకు చేర్చదగినవి'),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                absent
                    .map((entry) => _foodExample(context, entry.key))
                    .join(' · '),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecipePicker extends StatefulWidget {
  const _RecipePicker({required this.recipes, required this.slot});

  final List<Recipe> recipes;
  final MealSlot slot;

  @override
  State<_RecipePicker> createState() => _RecipePickerState();
}

class _RecipePickerState extends State<_RecipePicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final shown = widget.recipes.where(
      (recipe) =>
          recipe.name.toLowerCase().contains(_query) ||
          recipe.teluguName.toLowerCase().contains(_query),
    );
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .65,
      minChildSize: .35,
      maxChildSize: .9,
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          18,
          0,
          18,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        children: [
          Text(
            _mealLabel(context, widget.slot),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (widget.recipes.isNotEmpty)
            TextField(
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
              decoration: InputDecoration(
                labelText: tr(context, 'Find a recipe', 'వంటకం వెతకండి'),
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                tr(
                  context,
                  'No recipes to add here.',
                  'చేర్చడానికి వంటకాలు లేవు.',
                ),
              ),
            ),
          for (final recipe in shown)
            ListTile(
              title: Text(localized(context, recipe.name, recipe.teluguName)),
              onTap: () => Navigator.of(context).pop(recipe),
            ),
        ],
      ),
    );
  }
}

typedef _Destination = ({DateTime day, MealSlot slot});

class _MealDestinationSheet extends StatefulWidget {
  const _MealDestinationSheet({required this.initial, this.recipe});

  final _Destination initial;
  final Recipe? recipe;

  @override
  State<_MealDestinationSheet> createState() => _MealDestinationSheetState();
}

class _MealDestinationSheetState extends State<_MealDestinationSheet> {
  late DateTime _day = widget.initial.day;
  late MealSlot _slot = widget.initial.slot;

  Future<void> _chooseDay() async {
    final chosen = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(_day.year - 20),
      lastDate: DateTime(_day.year + 20, 12, 31),
    );
    if (mounted && chosen != null) setState(() => _day = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final recipe = widget.recipe;
    final destination = (day: _day, slot: _slot);
    final canSave = recipe != null || destination != widget.initial;
    final action = recipe == null
        ? tr(context, 'Move meal', 'భోజనం మార్చండి')
        : tr(context, 'Add to plan', 'ప్రణాళికలో చేర్చండి');
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        Text(action, style: theme.textTheme.titleLarge),
        if (recipe != null)
          Text(localized(context, recipe.name, recipe.teluguName)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _chooseDay,
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          icon: const Icon(Icons.calendar_month_outlined),
          label: Text(dates.formatFullDate(_day)),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final slot in MealSlot.values)
              ChoiceChip(
                selected: slot == _slot,
                onSelected: (_) => setState(() => _slot = slot),
                label: Text(_mealLabel(context, slot)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: canSave
              ? () => Navigator.of(context).pop(destination)
              : null,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
          child: Text(action),
        ),
      ],
    );
  }
}

IconData _mealIcon(MealSlot slot) => switch (slot) {
  MealSlot.breakfast => Icons.free_breakfast_outlined,
  MealSlot.lunch => Icons.sunny,
  MealSlot.dinner => Icons.nightlight_outlined,
  MealSlot.snack => Icons.cookie_outlined,
};

String _mealLabel(BuildContext context, MealSlot slot) => switch (slot) {
  MealSlot.breakfast => tr(context, 'Breakfast', 'అల్పాహారం'),
  MealSlot.lunch => tr(context, 'Lunch', 'మధ్యాహ్న భోజనం'),
  MealSlot.dinner => tr(context, 'Dinner', 'రాత్రి భోజనం'),
  MealSlot.snack => tr(context, 'Snack', 'చిరుతిండి'),
};

String _foodGroup(BuildContext context, FoodGroup group) => switch (group) {
  FoodGroup.grains => tr(context, 'Grains', 'ధాన్యాలు'),
  FoodGroup.pulses => tr(context, 'Pulses', 'పప్పులు'),
  FoodGroup.vegetables => tr(context, 'Vegetables', 'కూరగాయలు'),
  FoodGroup.greens => tr(context, 'Greens', 'ఆకుకూరలు'),
  FoodGroup.fruit => tr(context, 'Fruit', 'పండ్లు'),
  FoodGroup.dairy => tr(context, 'Dairy', 'పాల పదార్థాలు'),
  FoodGroup.nutsSeeds => tr(context, 'Nuts and seeds', 'కాయలు, గింజలు'),
};

String _foodExample(BuildContext context, FoodGroup group) => switch (group) {
  FoodGroup.grains => tr(context, 'Millet or ragi', 'సిరిధాన్యాలు లేదా రాగి'),
  FoodGroup.pulses => tr(
    context,
    'Moong dal or chickpeas',
    'పెసరపప్పు లేదా శనగలు',
  ),
  FoodGroup.vegetables => tr(
    context,
    'Carrots or brinjal',
    'క్యారెట్ లేదా వంకాయ',
  ),
  FoodGroup.greens => tr(context, 'Spinach or gongura', 'పాలకూర లేదా గోంగూర'),
  FoodGroup.fruit => tr(context, 'Banana or mango', 'అరటిపండు లేదా మామిడిపండు'),
  FoodGroup.dairy => tr(context, 'Curd or buttermilk', 'పెరుగు లేదా మజ్జిగ'),
  FoodGroup.nutsSeeds => tr(
    context,
    'Sesame or peanuts',
    'నువ్వులు లేదా పల్లీలు',
  ),
};
