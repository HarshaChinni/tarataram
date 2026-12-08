import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/core/ui.dart';
import 'package:tarataram/features/cooking/reflection_form.dart';

import 'nutrition.dart';
import 'presentation.dart';
import 'voice_memories.dart';

class RecipeDetailPage extends StatefulWidget {
  const RecipeDetailPage({
    super.key,
    required this.store,
    required this.recipeId,
    required this.onCook,
    required this.onShare,
    required this.onEdit,
  });

  final CookbookStore store;
  final String recipeId;
  final ValueChanged<Recipe> onCook;
  final ValueChanged<Recipe> onShare;
  final ValueChanged<Recipe> onEdit;

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  int _servingDelta = 0;
  int _tab = 0;

  void _openReflection(BuildContext context, {CookSession? session}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(
              session == null
                  ? tr(context, 'Add reflection', 'వంట అనుభవాన్ని జోడించండి')
                  : tr(context, 'Edit reflection', 'వంట అనుభవాన్ని మార్చండి'),
            ),
          ),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ReflectionForm(
                  store: widget.store,
                  recipeId: widget.recipeId,
                  session: session,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final recipe = widget.store.recipeById(widget.recipeId);
        if (recipe == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: Text(
                tr(context, 'Recipe unavailable.', 'వంటకం అందుబాటులో లేదు.'),
              ),
            ),
          );
        }

        final servings = (recipe.servings + _servingDelta).clamp(1, 99);
        final child = widget.store.childMode;
        final name = localized(context, recipe.name, recipe.teluguName);
        final otherName = name == recipe.name ? recipe.teluguName : recipe.name;
        final sessions = widget.store
            .sessionsFor(recipe.id)
            .where(
              (session) =>
                  session.rating != null ||
                  session.mood != null ||
                  session.note.trim().isNotEmpty,
            );
        final activity = widget.store.activityFor(recipe.id);

        final baseTheme = Theme.of(context);
        final dark = baseTheme.brightness == Brightness.dark;
        final colors = baseTheme.colorScheme.copyWith(
          primary: dark ? const Color(0xffbcdeac) : const Color(0xff28543e),
          onPrimary: dark ? const Color(0xff173323) : Colors.white,
          primaryContainer: dark
              ? const Color(0xff304838)
              : const Color(0xffe5eedf),
          onPrimaryContainer: dark
              ? const Color(0xffe3f1df)
              : const Color(0xff193728),
          secondaryContainer: dark
              ? const Color(0xff374737)
              : const Color(0xffe5ecd9),
          onSecondaryContainer: dark
              ? const Color(0xffe1efdc)
              : const Color(0xff253b2b),
        );
        return Theme(
          data: baseTheme.copyWith(colorScheme: colors),
          child: Scaffold(
            appBar: AppBar(
              actions: [
                if (!child)
                  IconButton(
                    tooltip: tr(context, 'Edit recipe', 'వంటకాన్ని మార్చండి'),
                    onPressed: () => widget.onEdit(recipe),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                if (!child)
                  IconButton(
                    tooltip: tr(context, 'Share recipe', 'వంటకాన్ని పంచుకోండి'),
                    onPressed: () => widget.onShare(recipe),
                    icon: const Icon(Icons.ios_share_rounded),
                  ),
                const SizedBox(width: 8),
              ],
            ),
            body: SingleChildScrollView(
              child: CookbookWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _RecipeHeading(
                      recipe: recipe,
                      name: name,
                      otherName: otherName,
                    ),
                    const SizedBox(height: 20),
                    if (recipe.photo case final photo?) ...[
                      OutlinedButton.icon(
                        onPressed: () => _viewPhoto(context, photo),
                        icon: const Icon(Icons.photo_outlined),
                        label: Text(
                          tr(context, 'View recipe photo', 'వంటకం ఫోటో చూడండి'),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _ReminderCard(
                      reminders: widget.store.remindersFor(recipe.id),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final (index, label) in [
                          tr(context, 'Ingredients', 'పదార్థాలు'),
                          tr(context, 'Steps', 'దశలు'),
                          tr(context, 'Memories', 'జ్ఞాపకాలు'),
                          tr(context, 'History', 'చరిత్ర'),
                        ].indexed)
                          ChoiceChip(
                            label: Text(label),
                            showCheckmark: false,
                            selected: _tab == index,
                            onSelected: (_) => setState(() => _tab = index),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_tab == 0)
                      _RecipeSection(
                        title: tr(context, 'Ingredients', 'పదార్థాలు'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ServingControl(
                              servings: servings,
                              onChange: (change) => setState(() {
                                final current =
                                    (recipe.servings + _servingDelta).clamp(
                                      1,
                                      99,
                                    );
                                _servingDelta =
                                    (current + change).clamp(1, 99) -
                                    recipe.servings;
                              }),
                            ),
                            const SizedBox(height: 16),
                            if (recipe.ingredients.isEmpty)
                              Text(
                                tr(
                                  context,
                                  'No ingredients added.',
                                  'పదార్థాలు జోడించలేదు.',
                                ),
                              ),
                            for (final role in IngredientRole.values)
                              if (recipe.ingredients.any(
                                (item) => item.role == role,
                              ))
                                _IngredientGroup(
                                  role: role,
                                  ingredients: recipe.ingredients.where(
                                    (item) => item.role == role,
                                  ),
                                  scale:
                                      servings / recipe.servings.clamp(1, 999),
                                ),
                          ],
                        ),
                      ),
                    if (_tab == 0) _NutritionCard(recipe: recipe),
                    if (_tab == 1)
                      _RecipeSection(
                        title: tr(context, 'Steps', 'దశలు'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (recipe.steps.isEmpty)
                              Text(
                                tr(
                                  context,
                                  'No steps added.',
                                  'దశలు జోడించలేదు.',
                                ),
                              ),
                            for (final (index, step) in recipe.steps.indexed)
                              _StepCard(index: index + 1, step: step),
                          ],
                        ),
                      ),
                    if (_tab == 2)
                      _RecipeSection(
                        title: tr(context, 'Memories', 'కుటుంబ జ్ఞాపకాలు'),
                        color: Theme.of(context).colorScheme.tertiaryContainer
                            .withValues(alpha: .52),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              tr(context, 'Voice memories', 'స్వర జ్ఞాపకాలు'),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            VoiceMemories(store: widget.store, recipe: recipe),
                            const SizedBox(height: 16),
                            _MemoryNote(
                              title: tr(
                                context,
                                'The story behind this recipe',
                                'ఈ వంటకం వెనుక కథ',
                              ),
                              value: recipe.story.trim().isEmpty
                                  ? tr(
                                      context,
                                      'No story added yet.',
                                      'ఇంకా కథ జోడించలేదు.',
                                    )
                                  : recipe.story,
                            ),
                            if (recipe.notes.trim().isNotEmpty)
                              _MemoryNote(
                                title: tr(
                                  context,
                                  'Heirloom notes',
                                  'పారంపర్య గమనికలు',
                                ),
                                value: recipe.notes,
                              ),
                            if (recipe.lovedBy.isNotEmpty)
                              _MemoryNote(
                                title: tr(
                                  context,
                                  'Who loves this?',
                                  'ఇది ఎవరికి ఇష్టం?',
                                ),
                                value: recipe.lovedBy.join(', '),
                              ),
                          ],
                        ),
                      ),
                    if (_tab == 3)
                      _RecipeSection(
                        title: tr(context, 'Reflections', 'వంట అనుభవాలు'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (sessions.isEmpty)
                              Text(
                                tr(
                                  context,
                                  'No reflections yet.',
                                  'ఇంకా వంట అనుభవాలు లేవు.',
                                ),
                              ),
                            if (!child)
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton.icon(
                                  onPressed: () => _openReflection(context),
                                  icon: const Icon(Icons.add),
                                  label: Text(
                                    tr(
                                      context,
                                      'Add reflection',
                                      'వంట అనుభవాన్ని జోడించండి',
                                    ),
                                  ),
                                ),
                              ),
                            for (final session in sessions)
                              _ReflectionEntry(
                                session: session,
                                onEdit: child
                                    ? null
                                    : () => _openReflection(
                                        context,
                                        session: session,
                                      ),
                              ),
                          ],
                        ),
                      ),
                    if (_tab == 3)
                      _RecipeSection(
                        title: tr(context, 'Recipe activity', 'వంటక చరిత్ర'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (activity.isEmpty)
                              Text(
                                tr(
                                  context,
                                  'No activity yet.',
                                  'ఇంకా చరిత్ర లేదు.',
                                ),
                              ),
                            for (final entry in activity)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.history_rounded),
                                title: Text(
                                  _activityLabel(context, entry.action),
                                ),
                                subtitle: Text(
                                  _dateAndCook(
                                    context,
                                    entry.at,
                                    entry.cookName,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: SafeArea(
              minimum: const EdgeInsets.only(top: 8, bottom: 12),
              child: CookbookWidth(
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('start-recipe-cook'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 54),
                    ),
                    onPressed: recipe.steps.isEmpty
                        ? null
                        : () => widget.onCook(recipe),
                    icon: const Icon(Icons.restaurant_rounded),
                    label: Text(
                      tr(context, 'Start cooking', 'వంట మొదలుపెట్టండి'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _viewPhoto(BuildContext context, RecipePhoto photo) {
    final bytes = photo.readBytes();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'Recipe photo', 'వంటకం ఫోటో')),
          ),
          body: SafeArea(
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  semanticLabel: tr(context, 'Recipe photo', 'వంటకం ఫోటో'),
                  errorBuilder: (context, _, _) => Text(
                    tr(
                      context,
                      'Could not display the photo.',
                      'ఫోటోను చూపలేకపోయాము.',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.reminders});
  final List<String> reminders;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.secondaryContainer,
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        title: Text(
          'గుర్తుందా?',
          semanticsLabel: tr(context, 'Do you remember?', 'గుర్తుందా?'),
        ),
        subtitle: Text(
          tr(
            context,
            reminders.length == 1
                ? '1 reminder'
                : '${reminders.length} reminders',
            '${reminders.length} గుర్తుచూపులు',
          ),
        ),
        children: [
          if (reminders.isEmpty)
            ListTile(
              title: Text(
                tr(
                  context,
                  'Notes for next time will appear here.',
                  'తర్వాతి వంట కోసం సూచనలు ఇక్కడ కనిపిస్తాయి.',
                ),
              ),
            ),
          for (final reminder in reminders) ListTile(title: Text(reminder)),
        ],
      ),
    );
  }
}

class _RecipeHeading extends StatelessWidget {
  const _RecipeHeading({
    required this.recipe,
    required this.name,
    required this.otherName,
  });

  final Recipe recipe;
  final String name;
  final String otherName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onPrimaryContainer;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (recipe.category.trim().isNotEmpty) ...[
              Text(
                categoryLabel(context, recipe.category),
                style: theme.textTheme.labelLarge?.copyWith(color: ink),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              name,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (otherName.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                otherName,
                style: theme.textTheme.titleMedium?.copyWith(color: ink),
              ),
            ],
            if (recipe.tags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final tag in recipe.tags)
                    _Pill(icon: Icons.sell_outlined, label: tag),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ServingControl extends StatelessWidget {
  const _ServingControl({required this.servings, required this.onChange});

  final int servings;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton.filledTonal(
          tooltip: tr(context, 'Fewer servings', 'తక్కువ వడ్డనలు'),
          onPressed: servings > 1 ? () => onChange(-1) : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        Flexible(
          child: Text(
            tr(context, '$servings servings', '$servings మందికి'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton.filledTonal(
          tooltip: tr(context, 'More servings', 'ఎక్కువ వడ్డనలు'),
          onPressed: servings < 99 ? () => onChange(1) : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}

class _IngredientGroup extends StatelessWidget {
  const _IngredientGroup({
    required this.role,
    required this.ingredients,
    required this.scale,
  });

  final IngredientRole role;
  final Iterable<Ingredient> ingredients;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 6),
          child: Text(
            roleLabel(context, role),
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        for (final ingredient in ingredients)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    localized(context, ingredient.name, ingredient.teluguName),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [
                      if (ingredient.amount != null)
                        kitchenQuantity(ingredient.amount! * scale),
                      unitLabel(context, ingredient.unit),
                    ].where((text) => text.isNotEmpty).join(' '),
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NutritionCard extends StatelessWidget {
  const _NutritionCard({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final nutrition = nutritionFor(recipe);
    final unknown = tr(context, 'Unknown', 'తెలియదు');
    String amount(double grams) {
      if (nutrition.known == 0) return unknown;
      return tr(
        context,
        '≈${grams.toStringAsFixed(1)} g',
        '≈${grams.toStringAsFixed(1)} గ్రా',
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: ExpansionTile(
        leading: const Icon(Icons.eco_outlined),
        title: Text(tr(context, 'Nutrition preview', 'పోషకాల అంచనా')),
        subtitle: Text(
          tr(
            context,
            'Per serving · available ingredients',
            'ఒక్క వడ్డనకు · తెలిసిన పదార్థాలు',
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _Pill(
                icon: Icons.circle_outlined,
                label:
                    '${tr(context, 'Protein', 'ప్రోటీన్')} · ${amount(nutrition.protein)}',
              ),
              _Pill(
                icon: Icons.circle_outlined,
                label:
                    '${tr(context, 'Carbs', 'కార్బోహైడ్రేట్లు')} · ${amount(nutrition.carbohydrates)}',
              ),
              _Pill(
                icon: Icons.circle_outlined,
                label:
                    '${tr(context, 'Fat', 'కొవ్వు')} · ${amount(nutrition.fat)}',
              ),
            ],
          ),
          if (nutrition.unknown.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '$unknown · ${nutrition.unknown.map((item) => localized(context, item.name, item.teluguName)).join(', ')}',
            ),
          ],
        ],
      ),
    );
  }
}

class _RecipeSection extends StatelessWidget {
  const _RecipeSection({required this.title, required this.child, this.color});

  final String title;
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.index, required this.step});

  final int index;
  final RecipeStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final seconds = step.seconds;
    final remainder = seconds == null ? null : seconds % 60;
    final time = seconds == null
        ? ''
        : seconds >= 60
        ? remainder == 0
              ? tr(context, '${seconds ~/ 60} min', '${seconds ~/ 60} నిమి')
              : tr(
                  context,
                  '${seconds ~/ 60} min $remainder sec',
                  '${seconds ~/ 60} నిమి $remainder సె',
                )
        : tr(context, '$seconds sec', '$seconds సె');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: theme.colorScheme.secondaryContainer,
            radius: 15,
            child: Text('$index', style: theme.textTheme.labelMedium),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(localized(context, step.text, step.teluguText)),
                if (step.vessel.isNotEmpty ||
                    step.whistles != null ||
                    seconds != null) ...[
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (step.vessel.isNotEmpty)
                        _Pill(
                          icon: Icons.soup_kitchen_outlined,
                          label: vesselLabel(context, step.vessel),
                        ),
                      if (seconds != null)
                        _Pill(icon: Icons.timer_outlined, label: time),
                      if (step.whistles != null)
                        _Pill(
                          icon: Icons.air_rounded,
                          label: tr(
                            context,
                            '${step.whistles} whistles',
                            '${step.whistles} విజిల్స్',
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14),
            const SizedBox(width: 5),
            Flexible(child: Text(label, style: theme.textTheme.labelMedium)),
          ],
        ),
      ),
    );
  }
}

class _MemoryNote extends StatelessWidget {
  const _MemoryNote({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(value),
        ],
      ),
    );
  }
}

class _ReflectionEntry extends StatelessWidget {
  const _ReflectionEntry({required this.session, this.onEdit});

  final CookSession session;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final mood = session.mood;
    final rating = session.rating;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _dateAndCook(context, session.cookedAt, session.cookName),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (onEdit != null)
                IconButton(
                  tooltip: tr(
                    context,
                    'Edit reflection',
                    'వంట అనుభవాన్ని మార్చండి',
                  ),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          if (rating != null || mood != null)
            Wrap(
              spacing: 10,
              children: [
                if (rating != null)
                  Text(
                    tr(context, '$rating / 5 stars', '$rating / 5 నక్షత్రాలు'),
                  ),
                if (mood != null) Text(moodLabel(context, mood)),
              ],
            ),
          if (session.note.isNotEmpty) Text(session.note),
        ],
      ),
    );
  }
}

String _dateAndCook(BuildContext context, DateTime day, String? name) => [
  MaterialLocalizations.of(context).formatMediumDate(day.toLocal()),
  if (name != null && name.trim().isNotEmpty) name,
].join(' · ');

String _activityLabel(BuildContext context, String action) {
  return switch (action.toLowerCase()) {
    'created' || 'added' => tr(context, 'Recipe added', 'వంటకం జోడించారు'),
    'edited' || 'updated' => tr(context, 'Recipe edited', 'వంటకం మార్చారు'),
    'imported' => tr(context, 'Recipe imported', 'వంటకం దిగుమతి చేశారు'),
    'cooked' => tr(context, 'Cooked', 'వండారు'),
    'reflected' => tr(context, 'Reflection saved', 'వంట అనుభవం భద్రపరిచారు'),
    _ => action,
  };
}
