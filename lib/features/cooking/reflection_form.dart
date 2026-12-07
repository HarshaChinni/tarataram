import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/core/ui.dart';
import 'package:tarataram/features/capture/dictation.dart';

import 'reminders.dart';

class ReflectionForm extends StatefulWidget {
  const ReflectionForm({
    super.key,
    required this.store,
    required this.recipeId,
    this.session,
  }) : afterCook = false;

  const ReflectionForm.afterCook({
    super.key,
    required this.store,
    required this.recipeId,
  }) : afterCook = true,
       session = null;

  final CookbookStore store;
  final String recipeId;
  final CookSession? session;
  final bool afterCook;

  @override
  State<ReflectionForm> createState() => _ReflectionFormState();
}

class _ReflectionFormState extends State<ReflectionForm> {
  late final _note = TextEditingController(text: widget.session?.note);
  late int? _rating = widget.session?.rating;
  late Mood? _mood = widget.session?.mood;
  bool _saving = false;

  bool get _hasReflection =>
      _rating != null || _mood != null || _note.text.trim().isNotEmpty;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _cancel() {
    if (_saving) return;
    if (widget.afterCook) {
      _save(skip: true);
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _save({bool skip = false}) async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final note = skip ? '' : _note.text.trim();
      final reminders = extractReminders(note);
      if (widget.afterCook) {
        if (!widget.store.childMode) {
          await widget.store.finishCook(
            widget.recipeId,
            rating: skip ? null : _rating,
            mood: skip ? null : _mood,
            note: note,
            reminders: reminders,
          );
        }
      } else {
        await widget.store.saveReflection(
          widget.recipeId,
          sessionId: widget.session?.id,
          rating: _rating,
          mood: _mood,
          note: note,
          reminders: reminders,
        );
      }
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.afterCook
                ? tr(
                    context,
                    'Could not save this cook.',
                    'ఈ వంటను దాచలేకపోయాము.',
                  )
                : tr(
                    context,
                    'Could not save this reflection.',
                    'ఈ వంట అనుభవాన్ని దాచలేకపోయాము.',
                  ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final noteLabel = tr(
      context,
      'Note for next time',
      'తర్వాతి వంట కోసం గమనిక',
    );
    return PopScope(
      canPop: !_saving,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          if (widget.afterCook) ...[
            Text(
              'ఎలా ఉంది?',
              semanticsLabel: tr(context, 'How was it?', 'ఎలా ఉంది?'),
              style: theme.textTheme.headlineLarge,
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                context,
                'A note from this cook can help the next.',
                'ఈ వంటలో నేర్చుకున్నది తర్వాతి వంటకు ఉపయోగపడుతుంది.',
              ),
            ),
            const SizedBox(height: 24),
          ],
          Text(
            tr(context, 'Rating (optional)', 'రేటింగ్ (ఐచ్ఛికం)'),
            style: theme.textTheme.titleMedium,
          ),
          Wrap(
            children: [
              for (var stars = 1; stars <= 5; stars++)
                Semantics(
                  selected: _rating == stars,
                  child: IconButton(
                    tooltip: tr(
                      context,
                      stars == 1 ? '1 star' : '$stars stars',
                      stars == 1 ? '1 నక్షత్రం' : '$stars నక్షత్రాలు',
                    ),
                    onPressed: _saving
                        ? null
                        : () => setState(
                            () => _rating = _rating == stars ? null : stars,
                          ),
                    icon: Icon(
                      (_rating ?? 0) >= stars ? Icons.star : Icons.star_outline,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            tr(context, 'How did it go?', 'వంట ఎలా కుదిరింది?'),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final mood in Mood.values)
                ChoiceChip(
                  selected: _mood == mood,
                  label: Text(_moodLabel(context, mood)),
                  onSelected: _saving
                      ? null
                      : (selected) =>
                            setState(() => _mood = selected ? mood : null),
                ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _note,
            enabled: !_saving,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.newline,
            minLines: 3,
            maxLines: 6,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            decoration: InputDecoration(
              labelText: noteLabel,
              alignLabelWithHint: true,
              suffixIcon: _saving ? null : DictationButton(controller: _note),
            ),
          ),
          const SizedBox(height: 20),
          ListenableBuilder(
            listenable: _note,
            builder: (context, _) => FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: _saving || (!widget.afterCook && !_hasReflection)
                  ? null
                  : () => _save(),
              child: Text(
                tr(context, 'Save reflection', 'వంట అనుభవాన్ని దాచండి'),
              ),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: _saving ? null : _cancel,
            child: Text(
              widget.afterCook
                  ? tr(context, 'Talk to me later', 'తర్వాత మాట్లాడుకుందాం')
                  : tr(context, 'Cancel', 'రద్దు చేయండి'),
            ),
          ),
        ],
      ),
    );
  }
}

String _moodLabel(BuildContext context, Mood mood) => switch (mood) {
  Mood.makeAgain => tr(context, 'Make again', 'మళ్లీ చేద్దాం'),
  Mood.tweakFirst => tr(context, 'Tweak first', 'కొద్దిగా మార్చాలి'),
  Mood.skip => tr(context, 'Skip', 'వదిలేద్దాం'),
};
