import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/core/ui.dart';

import 'presentation.dart';

class RecipeEditorPage extends StatefulWidget {
  const RecipeEditorPage({
    super.key,
    required this.store,
    required this.draft,
    this.dictationBuilder,
  });

  final CookbookStore store;
  final Recipe draft;
  final Widget Function(TextEditingController controller)? dictationBuilder;

  @override
  State<RecipeEditorPage> createState() => _RecipeEditorPageState();
}

class _RecipeEditorPageState extends State<RecipeEditorPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _teluguName;
  late final TextEditingController _category;
  late final TextEditingController _servings;
  late final TextEditingController _tags;
  late final TextEditingController _story;
  late final TextEditingController _notes;
  late final TextEditingController _lovedBy;
  late final String _id;
  late final List<_IngredientInput> _ingredients;
  late final List<_StepInput> _steps;
  bool _saving = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    _id = draft.id.isEmpty ? newId() : draft.id;
    _name = TextEditingController(text: draft.name);
    _teluguName = TextEditingController(text: draft.teluguName);
    _category = TextEditingController(text: draft.category);
    _servings = TextEditingController(text: '${draft.servings}');
    _tags = TextEditingController(text: draft.tags.join(', '));
    _story = TextEditingController(text: draft.story);
    _notes = TextEditingController(text: draft.notes);
    _lovedBy = TextEditingController(text: draft.lovedBy.join(', '));
    _ingredients = draft.ingredients.map(_IngredientInput.new).toList();
    _steps = draft.steps.map(_StepInput.new).toList();
    if (_ingredients.isEmpty) _ingredients.add(_IngredientInput());
    if (_steps.isEmpty) _steps.add(_StepInput());
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _teluguName,
      _category,
      _servings,
      _tags,
      _story,
      _notes,
      _lovedBy,
    ]) {
      controller.dispose();
    }
    for (final ingredient in _ingredients) {
      ingredient.dispose();
    }
    for (final step in _steps) {
      step.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final existing = widget.store.recipeById(_id) != null;
        final child = widget.store.childMode;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              existing
                  ? tr(context, 'Edit recipe', 'వంటకాన్ని మార్చండి')
                  : tr(context, 'New recipe', 'కొత్త వంటకం'),
            ),
          ),
          body: child
              ? Center(
                  child: Text(
                    tr(
                      context,
                      'Editing is off in child mode.',
                      'పిల్లల మోడ్‌లో మార్పులు చేయలేరు.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                )
              : SafeArea(
                  bottom: false,
                  child: Form(
                    key: _form,
                    onChanged: _markDirty,
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: CookbookWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 10),
                            _EditorSection(
                              title: tr(
                                context,
                                'Recipe details',
                                'వంటక వివరాలు',
                              ),
                              children: [
                                _EditorField(
                                  key: const Key('recipe-name'),
                                  controller: _name,
                                  label: tr(
                                    context,
                                    'Recipe name',
                                    'వంటకం పేరు',
                                  ),
                                  suffixIcon: widget.dictationBuilder?.call(
                                    _name,
                                  ),
                                  validator: (_) => _requiredPair(
                                    _name,
                                    _teluguName,
                                    tr(
                                      context,
                                      'Enter a recipe name.',
                                      'వంటకం పేరు ఇవ్వండి.',
                                    ),
                                  ),
                                ),
                                _EditorField(
                                  controller: _teluguName,
                                  label: tr(
                                    context,
                                    'Telugu name',
                                    'తెలుగు పేరు',
                                  ),
                                  suffixIcon: widget.dictationBuilder?.call(
                                    _teluguName,
                                  ),
                                ),
                                _EditorField(
                                  controller: _category,
                                  label: tr(context, 'Category', 'వర్గం'),
                                  suffixIcon: PopupMenuButton<String>(
                                    tooltip: tr(
                                      context,
                                      'Choose a category',
                                      'వర్గాన్ని ఎంచుకోండి',
                                    ),
                                    icon: const Icon(
                                      Icons.arrow_drop_down_rounded,
                                    ),
                                    onSelected: (category) {
                                      _category.text = category;
                                      _markDirty();
                                    },
                                    itemBuilder: (context) {
                                      final categories = {
                                        'Rice',
                                        'Breakfast',
                                        'Lunch',
                                        'Dinner',
                                        'Snacks',
                                        'Sweets',
                                        ...widget.store.recipes
                                            .map((recipe) => recipe.category)
                                            .where(
                                              (value) =>
                                                  value.trim().isNotEmpty,
                                            ),
                                      };
                                      return [
                                        for (final category in categories)
                                          PopupMenuItem(
                                            value: category,
                                            child: Text(
                                              categoryLabel(context, category),
                                            ),
                                          ),
                                      ];
                                    },
                                  ),
                                ),
                                _EditorField(
                                  controller: _servings,
                                  label: tr(context, 'Servings', 'వడ్డనలు'),
                                  keyboardType: TextInputType.number,
                                  validator: (value) => _positiveInteger(
                                    context,
                                    value,
                                    required: true,
                                  ),
                                ),
                                _EditorField(
                                  controller: _tags,
                                  label: tr(
                                    context,
                                    'Occasions and tags',
                                    'సందర్భాలు, ట్యాగ్‌లు',
                                  ),
                                  hint: tr(
                                    context,
                                    'Separate with commas',
                                    'కామాలతో వేరు చేయండి',
                                  ),
                                  suffixIcon: widget.dictationBuilder?.call(
                                    _tags,
                                  ),
                                ),
                              ],
                            ),
                            _EditorSection(
                              title: tr(context, 'Ingredients', 'పదార్థాలు'),
                              children: [
                                for (final (index, ingredient)
                                    in _ingredients.indexed)
                                  _IngredientEditor(
                                    key: ObjectKey(ingredient),
                                    index: index,
                                    input: ingredient,
                                    dictationBuilder: widget.dictationBuilder,
                                    onRole: (role) => setState(() {
                                      ingredient.role = role;
                                      _dirty = true;
                                    }),
                                    onRemove: _ingredients.length == 1
                                        ? null
                                        : () => _removeIngredient(ingredient),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () => setState(() {
                                    _ingredients.add(_IngredientInput());
                                    _dirty = true;
                                  }),
                                  icon: const Icon(Icons.add_rounded),
                                  label: Text(
                                    tr(
                                      context,
                                      'Add ingredient',
                                      'పదార్థం జోడించండి',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            _EditorSection(
                              title: tr(context, 'Steps', 'దశలు'),
                              children: [
                                for (final (index, step) in _steps.indexed)
                                  _StepEditor(
                                    key: ObjectKey(step),
                                    index: index,
                                    input: step,
                                    dictationBuilder: widget.dictationBuilder,
                                    onRemove: _steps.length == 1
                                        ? null
                                        : () => _removeStep(step),
                                    onMoveUp: index > 0
                                        ? () => _moveStep(index, index - 1)
                                        : null,
                                    onMoveDown: index < _steps.length - 1
                                        ? () => _moveStep(index, index + 1)
                                        : null,
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () => setState(() {
                                    _steps.add(_StepInput());
                                    _dirty = true;
                                  }),
                                  icon: const Icon(Icons.add_rounded),
                                  label: Text(
                                    tr(context, 'Add step', 'దశ జోడించండి'),
                                  ),
                                ),
                              ],
                            ),
                            _EditorSection(
                              title: tr(
                                context,
                                'Family memories',
                                'కుటుంబ జ్ఞాపకాలు',
                              ),
                              children: [
                                _EditorField(
                                  controller: _story,
                                  label: tr(
                                    context,
                                    'Where it came from',
                                    'ఈ వంటకం ఎలా వచ్చింది',
                                  ),
                                  lines: 3,
                                  suffixIcon: widget.dictationBuilder?.call(
                                    _story,
                                  ),
                                ),
                                _EditorField(
                                  controller: _notes,
                                  label: tr(
                                    context,
                                    'Heirloom notes',
                                    'పారంపర్య గమనికలు',
                                  ),
                                  lines: 3,
                                  suffixIcon: widget.dictationBuilder?.call(
                                    _notes,
                                  ),
                                ),
                                _EditorField(
                                  controller: _lovedBy,
                                  label: tr(
                                    context,
                                    'Who loves this?',
                                    'ఇది ఎవరికి ఇష్టం?',
                                  ),
                                  hint: tr(
                                    context,
                                    'Separate names with commas',
                                    'పేర్లను కామాలతో వేరు చేయండి',
                                  ),
                                  suffixIcon: widget.dictationBuilder?.call(
                                    _lovedBy,
                                  ),
                                ),
                                if (widget.store.family.isNotEmpty)
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      for (final member in widget.store.family)
                                        ValueListenableBuilder(
                                          valueListenable: _lovedBy,
                                          builder: (context, value, _) {
                                            final names = _commaList(
                                              value.text,
                                            );
                                            return FilterChip(
                                              label: Text(member.name),
                                              selected: names.contains(
                                                member.name,
                                              ),
                                              onSelected: (enabled) {
                                                if (enabled) {
                                                  names.add(member.name);
                                                } else {
                                                  names.remove(member.name);
                                                }
                                                _lovedBy.text = names.join(
                                                  ', ',
                                                );
                                                _markDirty();
                                              },
                                            );
                                          },
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          bottomNavigationBar: child
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.only(top: 8, bottom: 12),
                  child: CookbookWidth(
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('save-recipe'),
                        onPressed: _saving ? null : _save,
                        child: Text(
                          _saving
                              ? tr(context, 'Saving…', 'భద్రపరుస్తోంది…')
                              : tr(
                                  context,
                                  'Save recipe',
                                  'వంటకాన్ని భద్రపరచండి',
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

  void _markDirty() {
    _dirty = true;
  }

  void _removeIngredient(_IngredientInput ingredient) {
    setState(() {
      _ingredients.remove(ingredient);
      _dirty = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => ingredient.dispose());
  }

  void _removeStep(_StepInput step) {
    setState(() {
      _steps.remove(step);
      _dirty = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => step.dispose());
  }

  void _moveStep(int from, int to) {
    setState(() {
      final step = _steps.removeAt(from);
      _steps.insert(to, step);
      _dirty = true;
    });
  }

  Future<void> _save() async {
    if (_saving || widget.store.childMode) return;
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'Check the highlighted fields.',
              'గుర్తించిన వివరాలు సరిచూడండి.',
            ),
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final current = widget.store.recipeById(_id);
      final recipe = current != null && !_dirty
          ? current
          : widget.draft.copyWith(
              id: _id,
              name: _name.text.trim(),
              teluguName: _teluguName.text.trim(),
              category: _category.text.trim(),
              servings: int.parse(_servings.text.trim()),
              tags: _commaList(_tags.text),
              story: _story.text.trim(),
              notes: _notes.text.trim(),
              lovedBy: _commaList(_lovedBy.text),
              ingredients: _ingredients
                  .map((item) => item.toIngredient())
                  .toList(),
              steps: _steps.map((item) => item.toStep()).toList(),
              memories: current?.memories ?? widget.draft.memories,
              photo: current?.photo,
            );
      final saved = await widget.store.saveRecipe(recipe);
      if (mounted) Navigator.pop(context, saved);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'Could not save the recipe. Your edits are still here.',
              'వంటకం భద్రపడలేదు. మీ మార్పులు ఇక్కడే ఉన్నాయి.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _IngredientInput {
  _IngredientInput([Ingredient? input])
    : name = TextEditingController(text: input?.name),
      teluguName = TextEditingController(text: input?.teluguName),
      amount = TextEditingController(
        text: input?.amount == null ? '' : _editableAmount(input!.amount!),
      ),
      unit = TextEditingController(text: input?.unit),
      role = input?.role ?? IngredientRole.main;

  final TextEditingController name;
  final TextEditingController teluguName;
  final TextEditingController amount;
  final TextEditingController unit;
  IngredientRole role;

  Ingredient toIngredient() => Ingredient(
    name: name.text.trim(),
    teluguName: teluguName.text.trim(),
    amount: parseKitchenAmount(amount.text),
    unit: unit.text.trim(),
    role: role,
  );

  void dispose() {
    name.dispose();
    teluguName.dispose();
    amount.dispose();
    unit.dispose();
  }
}

String _editableAmount(double amount) => amount == amount.roundToDouble()
    ? amount.toInt().toString()
    : amount.toString();

class _StepInput {
  _StepInput([RecipeStep? input])
    : english = TextEditingController(text: input?.text),
      telugu = TextEditingController(text: input?.teluguText),
      vessel = TextEditingController(text: input?.vessel),
      seconds = TextEditingController(text: input?.seconds?.toString()),
      whistles = TextEditingController(text: input?.whistles?.toString());

  final TextEditingController english;
  final TextEditingController telugu;
  final TextEditingController vessel;
  final TextEditingController seconds;
  final TextEditingController whistles;

  RecipeStep toStep() => RecipeStep(
    text: english.text.trim(),
    teluguText: telugu.text.trim(),
    vessel: vessel.text.trim(),
    seconds: int.tryParse(seconds.text.trim()),
    whistles: int.tryParse(whistles.text.trim()),
  );

  void dispose() {
    english.dispose();
    telugu.dispose();
    vessel.dispose();
    seconds.dispose();
    whistles.dispose();
  }
}

class _EditorSection extends StatelessWidget {
  const _EditorSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _EditorField extends StatelessWidget {
  const _EditorField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.suffixIcon,
    this.keyboardType,
    this.lines = 1,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final int lines;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      textCapitalization: keyboardType == null
          ? TextCapitalization.sentences
          : TextCapitalization.none,
      keyboardType:
          keyboardType ??
          (lines == 1 ? TextInputType.text : TextInputType.multiline),
      textInputAction: lines == 1
          ? TextInputAction.next
          : TextInputAction.newline,
      minLines: lines,
      maxLines: lines == 1 ? 1 : 8,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: suffixIcon,
        errorMaxLines: 3,
      ),
    );
  }
}

class _IngredientEditor extends StatelessWidget {
  const _IngredientEditor({
    super.key,
    required this.index,
    required this.input,
    required this.onRole,
    this.onRemove,
    this.dictationBuilder,
  });

  final int index;
  final _IngredientInput input;
  final ValueChanged<IngredientRole> onRole;
  final VoidCallback? onRemove;
  final Widget Function(TextEditingController)? dictationBuilder;

  @override
  Widget build(BuildContext context) {
    final number = index + 1;
    return _InputGroup(
      title: tr(context, 'Ingredient $number', 'పదార్థం $number'),
      onRemove: onRemove,
      children: [
        _EditorField(
          controller: input.name,
          label: tr(context, 'Ingredient name', 'పదార్థం పేరు'),
          suffixIcon: dictationBuilder?.call(input.name),
          validator: (_) => _requiredPair(
            input.name,
            input.teluguName,
            tr(context, 'Enter an ingredient name.', 'పదార్థం పేరు ఇవ్వండి.'),
          ),
        ),
        _EditorField(
          controller: input.teluguName,
          label: tr(
            context,
            'Ingredient name in Telugu',
            'పదార్థం తెలుగు పేరు',
          ),
          suffixIcon: dictationBuilder?.call(input.teluguName),
        ),
        _FieldPair(
          first: _EditorField(
            controller: input.amount,
            label: tr(context, 'Quantity', 'పరిమాణం'),
            hint: '1½',
            validator: (value) {
              if (value != null &&
                  value.trim().isNotEmpty &&
                  parseKitchenAmount(value) == null) {
                return tr(
                  context,
                  'Enter a quantity like 1½ or 0.75.',
                  '1½ లేదా 0.75 వంటి పరిమాణం ఇవ్వండి.',
                );
              }
              return null;
            },
          ),
          second: _EditorField(
            controller: input.unit,
            label: tr(context, 'Unit', 'కొలత'),
            hint: tr(context, 'cup, tsp, pinch…', 'కప్పు, స్పూన్, చిటికెడు…'),
          ),
        ),
        DropdownButtonFormField<IngredientRole>(
          initialValue: input.role,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr(context, 'Role', 'పాత్ర')),
          onChanged: (role) {
            if (role != null) onRole(role);
          },
          items: [
            for (final role in IngredientRole.values)
              DropdownMenuItem(
                value: role,
                child: Text(roleLabel(context, role)),
              ),
          ],
        ),
      ],
    );
  }
}

const _vessels = [
  'Pressure cooker',
  'Kadai',
  'Tadka pan',
  'Mixer jar',
  'Tawa',
  'Pot',
];

class _StepEditor extends StatelessWidget {
  const _StepEditor({
    super.key,
    required this.index,
    required this.input,
    this.onRemove,
    this.onMoveUp,
    this.onMoveDown,
    this.dictationBuilder,
  });

  final int index;
  final _StepInput input;
  final VoidCallback? onRemove;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final Widget Function(TextEditingController)? dictationBuilder;

  @override
  Widget build(BuildContext context) {
    final number = index + 1;
    return _InputGroup(
      title: tr(context, 'Step $number', 'దశ $number'),
      onRemove: onRemove,
      actions: [
        if (onMoveUp != null)
          IconButton(
            tooltip: tr(context, 'Move step up', 'దశను పైకి జరపండి'),
            onPressed: onMoveUp,
            icon: const Icon(Icons.arrow_upward_rounded),
          ),
        if (onMoveDown != null)
          IconButton(
            tooltip: tr(context, 'Move step down', 'దశను కిందకు జరపండి'),
            onPressed: onMoveDown,
            icon: const Icon(Icons.arrow_downward_rounded),
          ),
      ],
      children: [
        _EditorField(
          controller: input.english,
          label: tr(context, 'Instructions', 'సూచనలు'),
          lines: 2,
          suffixIcon: dictationBuilder?.call(input.english),
          validator: (_) => _requiredPair(
            input.english,
            input.telugu,
            tr(
              context,
              'Enter instructions for this step.',
              'ఈ దశకు సూచనలు ఇవ్వండి.',
            ),
          ),
        ),
        _EditorField(
          controller: input.telugu,
          label: tr(context, 'Instructions in Telugu', 'తెలుగులో సూచనలు'),
          lines: 2,
          suffixIcon: dictationBuilder?.call(input.telugu),
        ),
        _EditorField(
          controller: input.vessel,
          label: tr(context, 'Vessel', 'గిన్నె లేదా పరికరం'),
          suffixIcon: PopupMenuButton<String>(
            tooltip: tr(context, 'Choose a vessel', 'పరికరం ఎంచుకోండి'),
            icon: const Icon(Icons.arrow_drop_down_rounded),
            onSelected: (vessel) => input.vessel.text = vessel,
            itemBuilder: (context) => [
              for (final vessel in _vessels)
                PopupMenuItem(
                  value: vessel,
                  child: Text(vesselLabel(context, vessel)),
                ),
            ],
          ),
        ),
        _FieldPair(
          first: _EditorField(
            controller: input.seconds,
            label: tr(context, 'Timer (seconds)', 'టైమర్ (సెకన్లు)'),
            keyboardType: TextInputType.number,
            validator: (value) => _positiveInteger(context, value),
          ),
          second: _EditorField(
            controller: input.whistles,
            label: tr(context, 'Whistles', 'విజిల్స్'),
            keyboardType: TextInputType.number,
            validator: (value) => _positiveInteger(context, value),
          ),
        ),
      ],
    );
  }
}

class _InputGroup extends StatelessWidget {
  const _InputGroup({
    required this.title,
    required this.children,
    this.actions = const [],
    this.onRemove,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
                ...actions,
                if (onRemove != null)
                  IconButton(
                    tooltip: tr(context, 'Remove', 'తీసివేయండి'),
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: onRemove,
                  ),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _FieldPair extends StatelessWidget {
  const _FieldPair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (constraints.maxWidth < 250 * textScale) {
          return Column(spacing: 10, children: [first, second]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Expanded(child: first),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

String? _requiredPair(
  TextEditingController first,
  TextEditingController second,
  String error,
) {
  return first.text.trim().isEmpty && second.text.trim().isEmpty ? error : null;
}

String? _positiveInteger(
  BuildContext context,
  String? text, {
  bool required = false,
}) {
  final cleaned = text?.trim() ?? '';
  if (!required && cleaned.isEmpty) return null;
  final value = int.tryParse(cleaned);
  return value == null || value < 1 || value > 999999
      ? tr(
          context,
          'Enter a positive whole number.',
          'ఒకటి లేదా అంతకంటే ఎక్కువ పూర్ణ సంఖ్య ఇవ్వండి.',
        )
      : null;
}

List<String> _commaList(String value) {
  return value
      .split(',')
      .map((entry) => entry.trim())
      .where((entry) => entry.isNotEmpty)
      .toSet()
      .toList();
}
