import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/core/ui.dart';

import 'presentation.dart';

class CookbookPage extends StatefulWidget {
  const CookbookPage({
    super.key,
    required this.store,
    required this.onCapture,
    required this.onOpen,
    required this.onEdit,
  });

  final CookbookStore store;
  final VoidCallback onCapture;
  final ValueChanged<Recipe> onOpen;
  final ValueChanged<Recipe> onEdit;

  @override
  State<CookbookPage> createState() => _CookbookPageState();
}

class _CookbookPageState extends State<CookbookPage> {
  String _query = '';
  String? _category;
  String? _family;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final recipes = widget.store.recipes;
        final categories = _distinct(recipes.map((recipe) => recipe.category));
        final families = _distinct(recipes.expand((recipe) => recipe.lovedBy));
        final category = categories.contains(_category) ? _category : null;
        final family = families.contains(_family) ? _family : null;
        final filtered = recipes.where((recipe) {
          return (category == null ||
                  category.toLowerCase() ==
                      recipe.category.trim().toLowerCase()) &&
              (family == null ||
                  recipe.lovedBy.any(
                    (name) => name.trim().toLowerCase() == family.toLowerCase(),
                  )) &&
              matchesRecipe(recipe, _query);
        }).toList();
        final child = widget.store.childMode;
        final theme = Theme.of(context);

        return SafeArea(
          bottom: false,
          child: CustomScrollView(
            key: const PageStorageKey('cookbook'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: CookbookWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'తరతరం',
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                                Text(
                                  'tarataram',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    letterSpacing: 1.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (child)
                            Tooltip(
                              message: tr(context, 'Child mode', 'పిల్లల మోడ్'),
                              child: Icon(
                                Icons.lock_outline_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            )
                          else
                            FilledButton.icon(
                              onPressed: widget.onCapture,
                              icon: const Icon(Icons.add_rounded),
                              label: Text(
                                tr(context, 'Add recipe', 'వంటకం జోడించండి'),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const _CookbookBanner(),
                      const SizedBox(height: 20),
                      TextField(
                        key: const Key('cookbook-search'),
                        onChanged: (query) => setState(() => _query = query),
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => FocusScope.of(context).unfocus(),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search_rounded),
                          labelText: tr(
                            context,
                            'Search recipes, notes or names',
                            'వంటకాలు, గమనికలు లేదా పేర్లు వెతకండి',
                          ),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                      if (categories.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _FilterRow(
                          values: categories,
                          selected: category,
                          allLabel: tr(context, 'All recipes', 'అన్ని వంటకాలు'),
                          label: (value) => categoryLabel(context, value),
                          onSelected: (value) =>
                              setState(() => _category = value),
                        ),
                      ],
                      if (families.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.favorite_border_rounded, size: 19),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _FilterRow(
                                values: families,
                                selected: family,
                                label: (value) => value,
                                onSelected: (value) =>
                                    setState(() => _family = value),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              if (filtered.isEmpty)
                SliverToBoxAdapter(
                  child: CookbookWidth(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        recipes.isEmpty
                            ? tr(
                                context,
                                'Your cookbook is ready for its first recipe.',
                                'మీ వంటల పుస్తకం మొదటి వంటకం కోసం సిద్ధంగా ఉంది.',
                              )
                            : tr(
                                context,
                                'No recipes match.',
                                'సరిపోలిన వంటకాలు లేవు.',
                              ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              else
                SliverList.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final recipe = filtered[index];
                    final tile = _RecipeTile(
                      recipe: recipe,
                      onOpen: () => widget.onOpen(recipe),
                      trailing: child
                          ? const Icon(Icons.chevron_right_rounded)
                          : PopupMenuButton<_RecipeAction>(
                              tooltip: tr(
                                context,
                                'Recipe actions',
                                'వంటక చర్యలు',
                              ),
                              onSelected: (action) async {
                                if (action == _RecipeAction.edit) {
                                  widget.onEdit(recipe);
                                } else {
                                  await _confirmDelete(recipe);
                                }
                              },
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: _RecipeAction.edit,
                                  child: Text(tr(context, 'Edit', 'మార్చండి')),
                                ),
                                PopupMenuItem(
                                  value: _RecipeAction.delete,
                                  child: Text(
                                    tr(context, 'Delete', 'తీసివేయండి'),
                                  ),
                                ),
                              ],
                            ),
                    );
                    return CookbookWidth(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: child
                            ? tile
                            : Dismissible(
                                key: ValueKey('swipe-${recipe.id}'),
                                background: _SwipeBackground(
                                  icon: Icons.edit_outlined,
                                  color: theme.colorScheme.primaryContainer,
                                ),
                                secondaryBackground: _SwipeBackground(
                                  icon: Icons.delete_outline_rounded,
                                  color: theme.colorScheme.errorContainer,
                                  trailing: true,
                                ),
                                confirmDismiss: (direction) async {
                                  if (direction ==
                                      DismissDirection.startToEnd) {
                                    widget.onEdit(recipe);
                                  } else {
                                    await _confirmDelete(recipe);
                                  }
                                  return false;
                                },
                                child: tile,
                              ),
                      ),
                    );
                  },
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(Recipe recipe) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          tr(context, 'Delete this recipe?', 'ఈ వంటకాన్ని తొలగించాలా?'),
        ),
        content: Text(localized(context, recipe.name, recipe.teluguName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'Cancel', 'రద్దు చేయండి')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'Delete', 'తీసివేయండి')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || widget.store.childMode) return;
    try {
      await widget.store.deleteRecipe(recipe.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'Could not delete this recipe.',
              'వంటకాన్ని తొలగించలేకపోయాం.',
            ),
          ),
        ),
      );
    }
  }
}

enum _RecipeAction { edit, delete }

List<String> _distinct(Iterable<String> values) {
  final unique = <String, String>{};
  for (final value in values) {
    final trimmed = value.trim();
    if (trimmed.isNotEmpty) {
      unique.putIfAbsent(trimmed.toLowerCase(), () => trimmed);
    }
  }
  return unique.values.toList()..sort();
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.allLabel,
  });

  final List<String> values;
  final String? selected;
  final String Function(String) label;
  final ValueChanged<String?> onSelected;
  final String? allLabel;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (allLabel != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(allLabel!),
                selected: selected == null,
                onSelected: (_) => onSelected(null),
              ),
            ),
          for (final value in values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(label(value)),
                selected: selected == value,
                onSelected: (enabled) => onSelected(enabled ? value : null),
              ),
            ),
        ],
      ),
    );
  }
}

class _CookbookBanner extends StatelessWidget {
  const _CookbookBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.tertiaryContainer;
    final ink = theme.colorScheme.onTertiaryContainer;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.all(Radius.circular(24)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -48,
            top: -12,
            child: ExcludeSemantics(
              child: CustomPaint(
                size: const Size.square(172),
                painter: _KolamPainter(ink.withValues(alpha: .18)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 22, 54, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(context, 'Family cookbook', 'కుటుంబ వంటల పుస్తకం'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr(
                    context,
                    'Reminiscing memories through food',
                    'వంటలతో జ్ఞాపకాలను గుర్తుచేసుకుందాం',
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(color: ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KolamPainter extends CustomPainter {
  const _KolamPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (var index = 0; index < 4; index++) {
      final loop = Path()
        ..moveTo(0, 14)
        ..cubicTo(-45, -38, 7, -70, 28, -48)
        ..cubicTo(55, -17, 13, -12, 0, 14)
        ..cubicTo(-13, 40, -55, 45, -28, 73)
        ..cubicTo(-7, 95, 45, 64, 0, 14);
      canvas.drawPath(loop, paint);
      canvas.rotate(1.5708);
    }
    canvas.drawCircle(Offset.zero, 4, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KolamPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _RecipeTile extends StatelessWidget {
  const _RecipeTile({
    required this.recipe,
    required this.onOpen,
    required this.trailing,
  });

  final Recipe recipe;
  final VoidCallback onOpen;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final main = localized(context, recipe.name, recipe.teluguName);
    final another = main == recipe.name ? recipe.teluguName : recipe.name;
    final category = categoryLabel(context, recipe.category);
    final subtitle = [
      another,
      category,
    ].where((text) => text.isNotEmpty).join(' · ');
    final icon = switch (recipe.category.toLowerCase()) {
      'rice' => Icons.rice_bowl_rounded,
      'breakfast' => Icons.wb_sunny_outlined,
      _ => Icons.restaurant_menu_rounded,
    };

    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      child: ListTile(
        key: ValueKey('recipe-${recipe.id}'),
        contentPadding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
        minTileHeight: 72,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onOpen,
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: theme.colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: theme.colorScheme.onSecondaryContainer),
        ),
        title: Text(
          main,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
        trailing: trailing,
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.icon,
    required this.color,
    this.trailing = false,
  });

  final IconData icon;
  final Color color;
  final bool trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: trailing ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon),
    );
  }
}
