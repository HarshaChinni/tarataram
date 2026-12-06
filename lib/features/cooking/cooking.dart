import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/core/ui.dart';
import 'package:tarataram/features/capture/dictation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'countdown.dart';
import 'reminders.dart';

enum _CookStage { overview, cooking, reflection }

class CookPage extends StatefulWidget {
  const CookPage({super.key, required this.store, required this.recipeId});

  final CookbookStore store;
  final String recipeId;

  @override
  State<CookPage> createState() => _CookPageState();
}

class _CookPageState extends State<CookPage> with WidgetsBindingObserver {
  final _note = TextEditingController();
  final _acknowledged = <int>{};
  final _whistles = <int, int>{};
  final _countdowns = <int, CookCountdown>{};
  late final Recipe? _recipe = widget.store.recipeById(widget.recipeId);
  late final List<String> _reminders = List.of(
    widget.store.remindersFor(widget.recipeId),
  );
  _CookStage _stage = _CookStage.overview;
  Timer? _tick;
  Future<void> _awakeTransition = Future.value();
  int _stepIndex = 0;
  double _horizontalDrag = 0;
  int? _rating;
  Mood? _mood;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _note.dispose();
    _tick?.cancel();
    if (_stage == _CookStage.cooking) _keepAwake(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _stage == _CookStage.cooking) {
      _keepAwake(true);
      _updateTimers();
    }
  }

  void _keepAwake(bool enable) {
    _awakeTransition = _awakeTransition.then((_) async {
      try {
        await WakelockPlus.toggle(enable: enable);
      } on PlatformException {
        // A browser or device can temporarily deny screen wake lock.
      } on MissingPluginException {
        // The cook flow also runs in a widget test without native plugins.
      }
    });
  }

  void _start() {
    setState(() => _stage = _CookStage.cooking);
    _keepAwake(true);
  }

  void _acknowledge(int index) {
    setState(() {
      if (!_acknowledged.add(index)) _acknowledged.remove(index);
    });
  }

  void _backStep() {
    if (_stepIndex > 0) setState(() => _stepIndex--);
  }

  void _next(Recipe recipe) {
    if (_stepIndex + 1 < recipe.steps.length) {
      setState(() => _stepIndex++);
      return;
    }
    if (widget.store.childMode) {
      Navigator.of(context).pop();
      return;
    }
    _tick?.cancel();
    _keepAwake(false);
    setState(() => _stage = _CookStage.reflection);
  }

  void _toggleTimer(CookCountdown countdown) {
    final now = DateTime.now();
    setState(() {
      if (countdown.isRunning) {
        countdown.pause(now);
      } else {
        countdown.start(now);
        _startTicking();
      }
    });
  }

  void _startTicking() {
    if (_tick?.isActive ?? false) return;
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _updateTimers();
    });
  }

  void _updateTimers() {
    if (_stage != _CookStage.cooking) return;
    final now = DateTime.now();
    final elapsed = <int>[];
    setState(() {
      for (final entry in _countdowns.entries) {
        if (entry.value.completeIfElapsed(now)) elapsed.add(entry.key);
      }
    });
    if (!_countdowns.values.any((countdown) => countdown.isRunning)) {
      _tick?.cancel();
    }
    if (elapsed.isEmpty) return;
    unawaited(HapticFeedback.mediumImpact());
    unawaited(SystemSound.play(SystemSoundType.alert));
    for (final index in elapsed.where((index) => index != _stepIndex)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'Step ${index + 1} timer finished.',
              '${index + 1}వ దశ టైమర్ పూర్తయింది.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _complete({bool saveReflection = false}) async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      if (!widget.store.childMode) {
        final note = saveReflection ? _note.text.trim() : '';
        await widget.store.finishCook(
          widget.recipeId,
          rating: saveReflection ? _rating : null,
          mood: saveReflection ? _mood : null,
          note: note,
          reminders: extractReminders(note),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(context, 'Could not save this cook.', 'ఈ వంటను దాచలేకపోయాము.'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          recipe == null
              ? tr(context, 'Cooking', 'వంట')
              : localized(context, recipe.name, recipe.teluguName),
        ),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: recipe == null
                ? Center(
                    child: Text(
                      tr(
                        context,
                        'Recipe unavailable',
                        'వంటకం అందుబాటులో లేదు',
                      ),
                    ),
                  )
                : switch (_stage) {
                    _CookStage.overview => _overview(recipe),
                    _CookStage.cooking => _step(recipe),
                    _CookStage.reflection => _reflection(),
                  },
          ),
        ),
      ),
    );
  }

  Widget _overview(Recipe recipe) {
    final theme = Theme.of(context);
    final reminders = _reminders.length;
    final steps = recipe.steps.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.soup_kitchen_outlined,
                        size: 40,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        tr(context, 'Ready to cook?', 'వంటకు సిద్ధమా?'),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tr(
                          context,
                          steps == 1 ? '1 step' : '$steps steps',
                          '$steps దశలు',
                        ),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                clipBehavior: Clip.antiAlias,
                margin: EdgeInsets.zero,
                child: ExpansionTile(
                  key: const ValueKey('gurtunda-banner'),
                  leading: const Icon(Icons.tips_and_updates_outlined),
                  title: Text(
                    'గుర్తుందా?',
                    semanticsLabel: tr(
                      context,
                      'Do you remember?',
                      'గుర్తుందా?',
                    ),
                  ),
                  subtitle: Text(
                    tr(
                      context,
                      reminders == 1 ? '1 reminder' : '$reminders reminders',
                      '$reminders గుర్తుచూపులు',
                    ),
                  ),
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  children: [
                    if (_reminders.isEmpty)
                      ListTile(
                        title: Text(
                          tr(
                            context,
                            'Notes for next time will appear here.',
                            'తర్వాతి వంట కోసం సూచనలు ఇక్కడ కనిపిస్తాయి.',
                          ),
                        ),
                      ),
                    for (var index = 0; index < _reminders.length; index++)
                      _reminderTile(index),
                  ],
                ),
              ),
              if (steps == 0)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    tr(
                      context,
                      'Add a step to this recipe to start cooking.',
                      'వంట మొదలుపెట్టడానికి ఈ వంటకానికి ఓ దశను చేర్చండి.',
                    ),
                  ),
                ),
            ],
          ),
        ),
        _bottomAction(
          label: tr(context, 'Start cooking', 'వంట మొదలుపెట్టండి'),
          onPressed: steps == 0 ? null : _start,
        ),
      ],
    );
  }

  Widget _reminderTile(int index) {
    final checked = _acknowledged.contains(index);
    return CheckboxListTile(
      key: ValueKey('reminder-$index'),
      value: checked,
      onChanged: (_) => _acknowledge(index),
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: const Color(0xff39754b),
      checkColor: Colors.white,
      title: Text(_reminders[index]),
    );
  }

  Widget _step(Recipe recipe) {
    final theme = Theme.of(context);
    final step = recipe.steps[_stepIndex];
    final finalStep = _stepIndex == recipe.steps.length - 1;
    final pending = [
      for (var index = 0; index < _reminders.length; index++)
        if (!_acknowledged.contains(index)) index,
    ];
    final progress = tr(
      context,
      'Step ${_stepIndex + 1} of ${recipe.steps.length}',
      '${recipe.steps.length} దశల్లో ${_stepIndex + 1}వ దశ',
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => _horizontalDrag = 0,
      onHorizontalDragUpdate: (details) {
        _horizontalDrag += details.primaryDelta ?? 0;
      },
      onHorizontalDragEnd: (_) {
        if (_horizontalDrag < -42 && !finalStep) {
          _next(recipe);
        } else if (_horizontalDrag > 42) {
          _backStep();
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pending.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Material(
                color: theme.colorScheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Text(
                        'గుర్తుందా?',
                        semanticsLabel: tr(
                          context,
                          'Do you remember?',
                          'గుర్తుందా?',
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * .22,
                      ),
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: [
                          for (final index in pending) _reminderTile(index),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: ListView(
              key: ValueKey(_stepIndex),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              children: [
                Text(progress, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (_stepIndex + 1) / recipe.steps.length,
                  semanticsLabel: progress,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: 24),
                if (step.vessel.trim().isNotEmpty) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      avatar: const Icon(Icons.soup_kitchen_outlined, size: 18),
                      label: Text(_vesselName(context, step.vessel)),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  localized(context, step.text, step.teluguText),
                  key: const ValueKey('cook-step-text'),
                  style: theme.textTheme.headlineSmall,
                ),
                if ((step.whistles ?? 0) > 0) ...[
                  const SizedBox(height: 20),
                  _whistleCard(step.whistles!),
                ],
                if ((step.seconds ?? 0) > 0) ...[
                  const SizedBox(height: 20),
                  _timerCard(
                    _countdowns.putIfAbsent(
                      _stepIndex,
                      () => CookCountdown(step.seconds!),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_stepIndex > 0)
            TextButton.icon(
              onPressed: _backStep,
              icon: const Icon(Icons.arrow_back),
              label: Text(tr(context, 'Previous step', 'ముందరి దశ')),
            ),
          _bottomAction(
            label: finalStep
                ? tr(context, 'Finish cooking', 'వంట ముగించండి')
                : tr(context, 'Next step', 'తర్వాతి దశ'),
            onPressed: () => _next(recipe),
          ),
        ],
      ),
    );
  }

  void _adjustWhistles(int delta) {
    final value = (_whistles[_stepIndex] ?? 0) + delta;
    if (value >= 0) setState(() => _whistles[_stepIndex] = value);
  }

  Widget _whistleCard(int target) {
    final count = _whistles[_stepIndex] ?? 0;
    return _toolCard(
      title: tr(
        context,
        'Pressure cooker whistles',
        'ప్రెషర్ కుక్కర్ విజిల్స్',
      ),
      readout: '$count / $target',
      readoutLabel: tr(
        context,
        '$count of $target whistles',
        '$target విజిల్స్‌లో $count',
      ),
      children: [
        OutlinedButton(
          onPressed: count == 0 ? null : () => _adjustWhistles(-1),
          style: OutlinedButton.styleFrom(minimumSize: const Size(52, 52)),
          child: Icon(
            Icons.remove,
            semanticLabel: tr(
              context,
              'Undo whistle',
              'విజిల్ సంఖ్య తగ్గించండి',
            ),
          ),
        ),
        FilledButton.icon(
          onPressed: () => _adjustWhistles(1),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
          icon: const Icon(Icons.add),
          label: Text(tr(context, 'Whistle', 'విజిల్')),
        ),
      ],
      status: count >= target
          ? tr(context, 'Target reached', 'లక్ష్యం చేరింది')
          : null,
    );
  }

  Widget _timerCard(CookCountdown countdown) {
    final seconds = countdown.secondsAt(DateTime.now());
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return _toolCard(
      title: tr(context, 'Timer', 'టైమర్'),
      readout: '$minutes:$remainder',
      readoutLabel: tr(
        context,
        '${seconds ~/ 60} minutes ${seconds % 60} seconds',
        '${seconds ~/ 60} నిమిషాలు ${seconds % 60} సెకన్లు',
      ),
      children: [
        FilledButton.icon(
          onPressed: () => _toggleTimer(countdown),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
          icon: Icon(countdown.isRunning ? Icons.pause : Icons.play_arrow),
          label: Text(
            countdown.isRunning
                ? tr(context, 'Pause', 'ఆపండి')
                : countdown.canResume
                ? tr(context, 'Resume', 'కొనసాగించండి')
                : seconds == 0
                ? tr(context, 'Restart timer', 'టైమర్ మళ్లీ మొదలుపెట్టండి')
                : tr(context, 'Start timer', 'టైమర్ మొదలుపెట్టండి'),
          ),
        ),
        OutlinedButton(
          onPressed: () => setState(countdown.reset),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
          child: Text(tr(context, 'Reset', 'రీసెట్')),
        ),
      ],
      status: seconds == 0 ? tr(context, 'Time is up', 'సమయం అయింది') : null,
    );
  }

  Widget _toolCard({
    required String title,
    required String readout,
    required String readoutLabel,
    required List<Widget> children,
    String? status,
  }) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            Text(
              readout,
              semanticsLabel: readoutLabel,
              style: theme.textTheme.displaySmall,
            ),
            if (status != null)
              Semantics(liveRegion: true, child: Text(status)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: children),
          ],
        ),
      ),
    );
  }

  Widget _reflection() {
    final theme = Theme.of(context);
    final noteLabel = tr(
      context,
      'Note for next time',
      'తర్వాతి వంట కోసం గమనిక',
    );
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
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
                    '$stars నక్షత్రాలు',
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
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
          onPressed: _saving ? null : () => _complete(saveReflection: true),
          child: Text(tr(context, 'Save reflection', 'వంట అనుభవాన్ని దాచండి')),
        ),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _saving ? null : _complete,
          child: Text(tr(context, 'Talk to me later', 'తర్వాత మాట్లాడుకుందాం')),
        ),
      ],
    );
  }

  Widget _bottomAction({required String label, VoidCallback? onPressed}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
        child: Text(label),
      ),
    );
  }
}

String _moodLabel(BuildContext context, Mood mood) => switch (mood) {
  Mood.makeAgain => tr(context, 'Make again', 'మళ్లీ చేద్దాం'),
  Mood.tweakFirst => tr(context, 'Tweak first', 'కొద్దిగా మార్చాలి'),
  Mood.skip => tr(context, 'Skip', 'వదిలేద్దాం'),
};

String _vesselName(BuildContext context, String vessel) {
  final telugu = switch (vessel.trim().toLowerCase()) {
    'pressure cooker' => 'ప్రెషర్ కుక్కర్',
    'kadai' => 'కడాయి',
    'tadka pan' => 'తాలింపు గిన్నె',
    'mixer jar' => 'మిక్సీ జారు',
    'tawa' => 'పెనం',
    'pot' => 'గిన్నె',
    'bowl' => 'గిన్నె',
    _ => '',
  };
  return localized(context, vessel, telugu);
}
