import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/core/ui.dart';

import 'keepsake.dart';
import 'snapshot.dart';

void _message(BuildContext context, String english, String telugu) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(tr(context, english, telugu))));

Future<void> importSnapshot(
  BuildContext context,
  CookbookStore store,
  Uint8List bytes,
) async {
  if (store.childMode) {
    _message(
      context,
      'Turn off read-only mode to import a cookbook.',
      'వంటల పుస్తకాన్ని చేర్చడానికి చదవడానికి మాత్రమే మోడ్‌ను ఆపండి.',
    );
    return;
  }
  try {
    final incoming = decodeSnapshot(bytes);
    final choices = <RecipeImport>[];
    for (final entry in incoming) {
      final recipe = entry.recipe;
      final existing = store.conflictFor(recipe);
      if (existing == null) {
        choices.add(
          RecipeImport(
            recipe,
            ImportDecision.keep,
            sessions: entry.sessions,
            activity: entry.activity,
          ),
        );
        continue;
      }
      final selected = await showDialog<ImportDecision>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(localized(dialog, recipe.name, recipe.teluguName)),
          content: Text(
            tr(
              dialog,
              'A matching recipe is already in your cookbook. Which version should we keep?',
              'ఈ వంటకం ఇప్పటికే మీ పుస్తకంలో ఉంది. ఏ రూపాన్ని ఉంచాలి?',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(tr(dialog, 'Cancel import', 'చేర్చడం రద్దు')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, ImportDecision.keep),
              child: Text(tr(dialog, 'Keep', 'ఉంచండి')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, ImportDecision.replace),
              child: Text(tr(dialog, 'Replace', 'మార్చండి')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, ImportDecision.duplicate),
              child: Text(tr(dialog, 'Duplicate', 'రెండూ ఉంచండి')),
            ),
          ],
        ),
      );
      if (selected == null || !context.mounted) return;
      choices.add(
        RecipeImport(
          recipe,
          selected,
          existingId: existing.id,
          sessions: entry.sessions,
          activity: entry.activity,
        ),
      );
    }
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(
          tr(
            dialog,
            incoming.length == 1 ? 'Import recipe?' : 'Import recipes?',
            incoming.length == 1 ? 'వంటకాన్ని చేర్చాలా?' : 'వంటకాలను చేర్చాలా?',
          ),
        ),
        content: Text(
          tr(
            dialog,
            incoming.length == 1
                ? 'Apply this recipe import to your cookbook?'
                : 'Apply this import of ${incoming.length} recipes to your cookbook?',
            incoming.length == 1
                ? 'ఈ వంటకాన్ని మీ వంటల పుస్తకంలో చేర్చాలా?'
                : 'ఈ ఫైల్‌లోని ${incoming.length} వంటకాలను మీ వంటల పుస్తకంలో చేర్చాలా?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(tr(dialog, 'Cancel', 'రద్దు')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(tr(dialog, 'Import', 'చేర్చండి')),
          ),
        ],
      ),
    );
    if (approved != true || !context.mounted) return;
    final count = await store.importRecipes(choices);
    if (context.mounted) {
      _message(
        context,
        'Imported $count recipes.',
        '$count వంటకాలు చేర్చబడ్డాయి.',
      );
    }
  } catch (_) {
    if (context.mounted) {
      _message(
        context,
        'Could not import this tarataram snapshot.',
        'ఈ తరతరం ఫైల్‌ను చేర్చలేకపోయాం.',
      );
    }
  }
}

Future<void> pickSnapshot(BuildContext context, CookbookStore store) async {
  try {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['tarataram'],
    );
    if (file == null || !context.mounted) return;
    if ((file.lengthSync() ?? 0) > maxSnapshotBytes) {
      _message(context, 'This snapshot is too large.', 'ఈ ఫైల్ చాలా పెద్దది.');
      return;
    }
    final content = BytesBuilder(copy: false);
    await for (final chunk in file.readAsByteStream()) {
      if (content.length + chunk.length > maxSnapshotBytes) {
        if (context.mounted) {
          _message(
            context,
            'This snapshot is too large.',
            'ఈ ఫైల్ చాలా పెద్దది.',
          );
        }
        return;
      }
      content.add(chunk);
    }
    if (context.mounted) {
      await importSnapshot(context, store, content.takeBytes());
    }
  } catch (_) {
    if (context.mounted) {
      _message(context, 'Could not open this file.', 'ఈ ఫైల్‌ను తెరవలేకపోయాం.');
    }
  }
}

Future<void> showRecipeShare(
  BuildContext context,
  CookbookStore store,
  Recipe recipe,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: .8,
    child: ShareRecipesPage(store: store, recipe: recipe, sheet: true),
  ),
);

class ShareRecipesPage extends StatefulWidget {
  const ShareRecipesPage({
    super.key,
    required this.store,
    this.recipe,
    this.keepsakes = false,
    this.sheet = false,
  });

  final CookbookStore store;
  final Recipe? recipe;
  final bool keepsakes;
  final bool sheet;

  @override
  State<ShareRecipesPage> createState() => _ShareRecipesPageState();
}

class _ShareRecipesPageState extends State<ShareRecipesPage> {
  final _selected = <String>{};
  bool _all = true;
  bool _names = false;
  bool _voice = false;
  bool _history = false;
  bool _busy = false;

  List<Recipe> get _recipes => widget.recipe != null
      ? [widget.recipe!]
      : widget.store.recipes
            .where((item) => _all || _selected.contains(item.id))
            .toList();

  Future<void> _export({bool pdf = false, bool print = false}) async {
    if (_busy || _recipes.isEmpty) return;
    final recipes = _recipes;
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    final fileName = recipes.length == 1
        ? recipes.single.name
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
              .replaceAll(RegExp(r'^-|-\$'), '')
        : 'family-cookbook';
    final baseName = fileName.isEmpty
        ? 'tarataram-recipe'
        : 'tarataram-$fileName';
    setState(() => _busy = true);
    try {
      final bytes = pdf
          ? await buildKeepsake(recipes, includeNames: _names)
          : encodeSnapshot(
              widget.store,
              recipes,
              includeNames: _names,
              includeMemories: _voice,
              includeHistory: _history,
            );
      if (!mounted) return;
      if (print) {
        await Printing.layoutPdf(name: '$baseName.pdf', onLayout: (_) => bytes);
      } else {
        final name = '$baseName.${pdf ? 'pdf' : 'tarataram'}';
        final result = await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                bytes,
                name: name,
                mimeType: pdf ? 'application/pdf' : snapshotMimeType,
              ),
            ],
            fileNameOverrides: [name],
            sharePositionOrigin: origin,
          ),
        );
        if (mounted &&
            !kIsWeb &&
            result.status == ShareResultStatus.unavailable) {
          _message(
            context,
            'Sharing is unavailable on this device.',
            'ఈ పరికరంలో పంపే సదుపాయం అందుబాటులో లేదు.',
          );
        }
      }
    } catch (_) {
      if (mounted) {
        _message(
          context,
          'Could not export. Try a smaller selection or exclude photos and recordings.',
          'పంపలేకపోయాం. తక్కువ వంటకాలను ఎంచుకోండి లేదా ఫోటోలు, స్వర రికార్డులను మినహాయించండి.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.keepsakes
        ? tr(context, 'Keepsakes', 'జ్ఞాపికలు')
        : tr(context, 'Share recipes', 'వంటకాలను పంపండి');
    final recipes = widget.store.recipes;
    final content = ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        if (widget.sheet) ...[
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: tr(context, 'Close', 'మూసివేయండి'),
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
        ],
        if (widget.recipe case final recipe?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              localized(context, recipe.name, recipe.teluguName),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          )
        else ...[
          SwitchListTile(
            value: _all,
            onChanged: _busy ? null : (value) => setState(() => _all = value),
            title: Text(tr(context, 'Whole cookbook', 'మొత్తం వంటల పుస్తకం')),
            subtitle: Text(
              tr(
                context,
                '${recipes.length} recipes',
                '${recipes.length} వంటకాలు',
              ),
            ),
          ),
          if (!_all)
            for (final recipe in recipes)
              CheckboxListTile(
                value: _selected.contains(recipe.id),
                onChanged: _busy
                    ? null
                    : (value) => setState(() {
                        if (value == true) {
                          _selected.add(recipe.id);
                        } else {
                          _selected.remove(recipe.id);
                        }
                      }),
                title: Text(localized(context, recipe.name, recipe.teluguName)),
              ),
        ],
        const Divider(),
        SwitchListTile(
          value: _names,
          onChanged: _busy ? null : (value) => setState(() => _names = value),
          title: Text(
            tr(
              context,
              'Include family names',
              'కుటుంబ సభ్యుల పేర్లు చేర్చండి',
            ),
          ),
        ),
        if (!widget.keepsakes) ...[
          SwitchListTile(
            value: _voice,
            onChanged: _busy ? null : (value) => setState(() => _voice = value),
            title: Text(
              tr(
                context,
                'Include photos and voice memories',
                'ఫోటోలు, స్వర జ్ఞాపకాలు చేర్చండి',
              ),
            ),
            subtitle: Text(
              tr(context, 'Snapshot only', 'తరతరం ఫైల్‌కు మాత్రమే'),
            ),
          ),
          SwitchListTile(
            value: _history,
            onChanged: _busy
                ? null
                : (value) => setState(() => _history = value),
            title: Text(
              tr(
                context,
                'Include cook notes and activity',
                'వంట గమనికలు, చరిత్ర చేర్చండి',
              ),
            ),
            subtitle: Text(
              tr(context, 'Snapshot only', 'తరతరం ఫైల్‌కు మాత్రమే'),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy || _recipes.isEmpty ? null : () => _export(),
            icon: const Icon(Icons.folder_zip_outlined),
            label: Text(tr(context, 'Share .tarataram', '.tarataram పంపండి')),
          ),
        ],
        const SizedBox(height: 8),
        if (widget.keepsakes)
          FilledButton.icon(
            onPressed: _busy || _recipes.isEmpty
                ? null
                : () => _export(pdf: true),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(
              tr(context, 'Share keepsake PDF', 'జ్ఞాపిక PDF పంపండి'),
            ),
          )
        else
          OutlinedButton.icon(
            onPressed: _busy || _recipes.isEmpty
                ? null
                : () => _export(pdf: true),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(
              tr(context, 'Share keepsake PDF', 'జ్ఞాపిక PDF పంపండి'),
            ),
          ),
        if (!kIsWeb && widget.keepsakes)
          TextButton.icon(
            onPressed: _busy || _recipes.isEmpty
                ? null
                : () => _export(pdf: true, print: true),
            icon: const Icon(Icons.print_outlined),
            label: Text(tr(context, 'Print keepsake', 'జ్ఞాపికను ముద్రించండి')),
          ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: LinearProgressIndicator(),
          ),
      ],
    );
    if (widget.sheet) return content;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: content,
    );
  }
}
