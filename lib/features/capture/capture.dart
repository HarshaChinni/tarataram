import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/ui.dart';

import 'capture_parser.dart';
import 'recipe_audio.dart';
import 'recipe_dictation.dart';
import 'recipe_photo_ocr.dart';
import 'recipe_speech_labels.dart';
import 'recipe_transcription.dart';
import 'recipe_url.dart';
import 'spoken_recipe_parser.dart';

enum _Mode { manual, voice, photo, web, audio }

class CapturePage extends StatefulWidget {
  const CapturePage({super.key, required this.onDraft});

  final Future<Recipe?> Function(Recipe) onDraft;

  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage> {
  final _source = TextEditingController();
  final _url = TextEditingController();
  final _picker = ImagePicker();
  _Mode _mode = _Mode.manual;
  RecipeSpeechLanguage _speechLanguage = RecipeSpeechLanguage.automatic;
  String? _signature;
  String? _id;
  String? _error;
  RecipePhoto? _photo;
  bool _busy = false;
  bool _dictating = false;
  bool _sourceIsSpoken = false;
  RecipeAudio? _audio;
  RecipeTranscriptionStage? _audioStage;
  bool _audioNeedsTranscript = false;

  bool get _locked => _busy || _dictating;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_recoverPhoto());
    }
  }

  @override
  void dispose() {
    _url.dispose();
    _source.dispose();
    super.dispose();
  }

  String _t(String en, String te) => tr(context, en, te);

  Future<void> _recoverPhoto() async {
    try {
      final result = await _picker.retrieveLostData();
      final photo = result.files?.firstOrNull;
      if (!mounted || photo == null) return;
      setState(() {
        _mode = _Mode.photo;
        _busy = true;
      });
      await _recognize(photo);
    } on Exception {
      if (mounted) {
        setState(
          () => _error = _t(
            'The photo could not be recovered. Choose it again.',
            'ఫోటోను తిరిగి పొందలేకపోయాము. దాన్ని మళ్లీ ఎంచుకోండి.',
          ),
        );
      }
    } finally {
      if (mounted && _mode == _Mode.photo) setState(() => _busy = false);
    }
  }

  Future<void> _selectPhoto(ImageSource source) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!supportsRecipePhotoOcr) {
      setState(
        () => _error = _t(
          'On-device photo reading is available in the mobile app. You can paste the text here.',
          'పరికరంలో ఫోటో చదవడం మొబైల్ యాప్‌లో అందుబాటులో ఉంది. వచనాన్ని ఇక్కడ పేస్ట్ చేయవచ్చు.',
        ),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photo = await _picker.pickImage(
        source: source,
        maxWidth: 2400,
        maxHeight: 3200,
        imageQuality: 90,
        requestFullMetadata: false,
      );
      if (photo != null && mounted) await _recognize(photo);
    } on Exception {
      if (mounted) {
        setState(
          () => _error = _t(
            'The photo could not be read. Try a clear English-language photo or enter the recipe text.',
            'ఫోటో చదవలేకపోయాము. స్పష్టమైన ఆంగ్ల ఫోటోను ప్రయత్నించండి లేదా వంటకం వచనాన్ని నమోదు చేయండి.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recognize(XFile photo) async {
    final size = await photo.length();
    if (!mounted) return;
    if (size > RecipePhoto.maxBytes) {
      setState(
        () => _error = _t(
          'Choose a photo up to 4 MB.',
          '4 MB వరకు ఉన్న ఫోటోను ఎంచుకోండి.',
        ),
      );
      return;
    }
    final attachment = RecipePhoto.fromBytes(await photo.readAsBytes());
    if (!mounted) return;
    setState(() => _photo = attachment);

    final content = (await recognizeRecipePhoto(photo.path)).trim();
    if (!mounted) return;
    if (content.isEmpty) {
      setState(
        () => _error = _t(
          'Photo attached. Enter the recipe text to continue.',
          'ఫోటో జోడించబడింది. కొనసాగడానికి వంటకం వచనాన్ని నమోదు చేయండి.',
        ),
      );
      return;
    }

    final previous = _source.text.trimRight();
    _source.text = previous.isEmpty ? content : '$previous\n\n$content';
    _source.selection = TextSelection.collapsed(offset: _source.text.length);
    setState(() => _error = null);
  }

  void _clear() {
    (_mode == _Mode.web ? _url : _source).clear();
    setState(() {
      if (_mode != _Mode.web) _sourceIsSpoken = false;
      _error = null;
    });
  }

  void _appendTranscript(String transcript) {
    final previous = _source.text.trimRight();
    _source.text = previous.isEmpty ? transcript : '$previous\n\n$transcript';
    _source.selection = TextSelection.collapsed(offset: _source.text.length);
    setState(() {
      _sourceIsSpoken = true;
      _error = null;
    });
  }

  Future<void> _chooseAudio() async {
    if (_locked) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final audio = await RecipeAudio.pick();
      if (!mounted || audio == null) return;
      setState(() {
        _audio = audio;
        _audioNeedsTranscript = true;
      });
      await _transcribeAudio(audio);
    } on RecipeAudioFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => _error = switch (failure) {
          RecipeAudioFailure.tooLarge => _t(
            'Choose an audio file up to 12 MB.',
            '12 MB వరకు ఉన్న ఆడియో ఫైల్‌ను ఎంచుకోండి.',
          ),
          RecipeAudioFailure.unsupported => _t(
            'Choose a playable audio recording, such as M4A, MP3, or WAV.',
            'వినగల M4A, MP3 లేదా WAV ఆడియో రికార్డింగ్‌ను ఎంచుకోండి.',
          ),
        },
      );
    } on Exception {
      if (mounted) {
        setState(
          () => _error = _t(
            'The audio file could not be opened. Choose it again from Files.',
            'ఆడియో ఫైల్‌ను తెరవలేకపోయాం. ఫైల్స్‌లోంచి మళ్లీ ఎంచుకోండి.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _transcribeAudio(RecipeAudio audio) async {
    setState(() {
      _busy = true;
      _error = null;
      _audioStage = RecipeTranscriptionStage.preparing;
    });
    try {
      final transcript = await audio.transcribe(
        language: _speechLanguage,
        onStage: (stage) {
          if (mounted) setState(() => _audioStage = stage);
        },
      );
      if (!mounted) return;
      _appendTranscript(transcript);
      setState(() => _audioNeedsTranscript = false);
    } on RecipeTranscriptionException catch (error) {
      if (mounted) {
        setState(
          () =>
              _error = recipeTranscriptionFailureLabel(context, error.failure),
        );
      }
    } on Exception {
      if (mounted) {
        setState(
          () => _error = recipeTranscriptionFailureLabel(
            context,
            RecipeTranscriptionFailure.failed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _audioStage = null;
          _busy = false;
        });
      }
    }
  }

  Future<void> _sample() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_source.text.trim().isNotEmpty) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(
            tr(
              dialog,
              'Replace the entered text?',
              'నమోదు చేసిన వచనాన్ని మార్చాలా?',
            ),
          ),
          content: Text(
            tr(
              dialog,
              'Loading the sample replaces the text in this field.',
              'నమూనాను తెరిస్తే ఈ ఫీల్డ్‌లోని వచనం మారుతుంది.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(tr(dialog, 'Cancel', 'రద్దు')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(tr(dialog, 'Load sample', 'నమూనా తెరవండి')),
            ),
          ],
        ),
      );
      if (!mounted || replace != true) return;
    }
    setState(() {
      _source.text = _t(captureSample, captureSampleTelugu).trim();
      _source.selection = TextSelection.collapsed(offset: _source.text.length);
      _sourceIsSpoken = false;
      _error = null;
      if (_mode == _Mode.web) _mode = _Mode.manual;
    });
  }

  Future<void> _review() async {
    if (_locked) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final fromWeb = _mode == _Mode.web;
    final input = (fromWeb ? _url : _source).text.trim();
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final source = fromWeb ? await loadRecipePage(input) : input;
      if (!mounted) return;
      final kind = fromWeb ? 'url' : (_sourceIsSpoken ? 'speech' : 'text');
      final signature = '$kind:$input';
      if (_signature != signature) {
        _signature = signature;
        _id = newId();
      }

      var draft = switch (kind) {
        'url' => parseRecipePage(source, id: _id!),
        'speech' => parseSpokenRecipe(source, id: _id!),
        _ => parseRecipeText(source, id: _id!),
      };
      if (_audio case final audio?) {
        draft = draft.copyWith(memories: [...draft.memories, audio.memory]);
      }
      if (!fromWeb && _photo != null) draft = draft.copyWith(photo: _photo);

      if (draft.name.isEmpty ||
          draft.ingredients.isEmpty ||
          draft.steps.isEmpty) {
        final missing = [
          if (draft.name.isEmpty) _t('recipe name', 'వంటకం పేరు'),
          if (draft.ingredients.isEmpty) _t('ingredients', 'పదార్థాలు'),
          if (draft.steps.isEmpty) _t('steps', 'దశలు'),
        ].join(', ');
        final proceed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(
              tr(dialog, 'Finish this draft', 'ఈ ముసాయిదాను పూర్తి చేయండి'),
            ),
            content: Text(
              tr(
                dialog,
                'Add the missing fields in the editor: $missing.',
                'ఎడిటర్‌లో ఈ వివరాలు చేర్చండి: $missing.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(tr(dialog, 'Go back', 'వెనక్కి వెళ్లండి')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(tr(dialog, 'Open editor', 'ఎడిటర్ తెరవండి')),
              ),
            ],
          ),
        );
        if (!mounted || proceed != true) return;
      }

      final saved = await widget.onDraft(draft);
      if (mounted && saved != null) Navigator.pop(context, saved);
    } on RecipeImportException catch (error) {
      if (mounted) setState(() => _error = _importError(error.reason));
    } on FormatException {
      if (mounted) {
        setState(
          () => _error = _t(
            'The page did not contain readable recipe text.',
            'ఈ పేజీలో చదవగలిగే వంటకం వచనం లేదు.',
          ),
        );
      }
    } on Exception {
      if (mounted) {
        setState(
          () => _error = _t(
            'The recipe could not be opened. Your input is still here.',
            'వంటకాన్ని తెరవలేకపోయాము. మీరు నమోదు చేసిన వచనం ఇక్కడే ఉంది.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _importError(RecipeImportFailure failure) => switch (failure) {
    RecipeImportFailure.invalidAddress => _t(
      'Enter a valid public address beginning with https://.',
      'https://తో మొదలయ్యే సరైన పబ్లిక్ చిరునామా నమోదు చేయండి.',
    ),
    RecipeImportFailure.privateAddress => _t(
      'This address points to a local or private network. Use a public recipe page.',
      'ఈ చిరునామా స్థానిక లేదా ప్రైవేట్ నెట్‌వర్క్‌లో ఉంది. పబ్లిక్ వంటకం పేజీని ఉపయోగించండి.',
    ),
    RecipeImportFailure.unreachable => _t(
      'The page could not be reached. Check the link or paste the recipe text.',
      'పేజీని చేరుకోలేకపోయాము. లింక్‌ను తనిఖీ చేయండి లేదా వంటకం వచనాన్ని పేస్ట్ చేయండి.',
    ),
    RecipeImportFailure.invalidPage => _t(
      'This page is too large or is in an unsupported format.',
      'పేజీ చాలా పెద్దది లేదా దాని రూపం మద్దతు పొందలేదు.',
    ),
    RecipeImportFailure.unavailable => _t(
      'Use the mobile app to import a link, or paste the recipe text here.',
      'లింక్ దిగుమతికి మొబైల్ యాప్ ఉపయోగించండి లేదా వంటకం వచనాన్ని ఇక్కడ పేస్ట్ చేయండి.',
    ),
  };

  String _title(_Mode mode) => switch (mode) {
    _Mode.manual => _t('Type or paste', 'టైప్ లేదా పేస్ట్'),
    _Mode.voice => _t('Dictate', 'మాట్లాడండి'),
    _Mode.photo => _t('Photo', 'ఫోటో'),
    _Mode.web => _t('Web link', 'వెబ్ లింక్'),
    _Mode.audio => _t('Audio file', 'ఆడియో ఫైల్'),
  };

  IconData _icon(_Mode mode) => switch (mode) {
    _Mode.manual => Icons.edit_note_rounded,
    _Mode.voice => Icons.mic_none_rounded,
    _Mode.photo => Icons.photo_camera_outlined,
    _Mode.web => Icons.link_rounded,
    _Mode.audio => Icons.audio_file_outlined,
  };

  Widget _speechLanguagePicker() => InputDecorator(
    decoration: InputDecoration(
      labelText: _t('Speech language', 'మాట్లాడే భాష'),
      enabled: !_locked,
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<RecipeSpeechLanguage>(
        isDense: true,
        isExpanded: true,
        value: _speechLanguage,
        onChanged: _locked
            ? null
            : (value) => setState(() => _speechLanguage = value!),
        items: [
          DropdownMenuItem(
            value: RecipeSpeechLanguage.automatic,
            child: Text(_t('Auto-detect', 'స్వయంగా గుర్తించండి')),
          ),
          DropdownMenuItem(
            value: RecipeSpeechLanguage.english,
            child: Text(_t('English', 'ఆంగ్లం')),
          ),
          DropdownMenuItem(
            value: RecipeSpeechLanguage.telugu,
            child: Text(_t('Telugu', 'తెలుగు')),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final modeIsWeb = _mode == _Mode.web;
    final input = modeIsWeb ? _url : _source;
    return Scaffold(
      appBar: AppBar(title: Text(_t('Capture recipe', 'వంటకం నమోదు'))),
      body: SafeArea(
        top: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          children: [
            Text(
              _t('How do you have it?', 'వంటకం మీ దగ్గర ఎలా ఉంది?'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) => Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final mode in _Mode.values)
                    SizedBox(
                      width: (constraints.maxWidth - 10) / 2,
                      child: _modeButton(mode),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_mode == _Mode.photo) ...[
              Text(
                _t(
                  'Take or choose a photo of an English recipe. The photo stays with the recipe and recognized text appears below.',
                  'ఆంగ్ల వంటకం ఫోటో తీయండి లేదా ఎంచుకోండి. ఫోటో వంటకంతో పాటు ఉంటుంది, గుర్తించిన వచనం కింద కనిపిస్తుంది.',
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _selectPhoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(_t('Take photo', 'ఫోటో తీయండి')),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _selectPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(_t('Choose photo', 'ఫోటో ఎంచుకోండి')),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (!modeIsWeb && _photo != null) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: InputChip(
                  avatar: const Icon(Icons.photo_outlined),
                  label: Text(
                    tr(context, 'Photo attached', 'ఫోటో జోడించబడింది'),
                  ),
                  deleteButtonTooltipMessage: _t(
                    'Remove photo',
                    'ఫోటో తొలగించండి',
                  ),
                  onDeleted: _locked
                      ? null
                      : () => setState(() {
                          _photo = null;
                          _error = null;
                        }),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_mode == _Mode.voice) ...[
              Text(
                _t(
                  'Say the recipe name, ingredients, and steps. You can edit the transcript below.',
                  'వంటకం పేరు, పదార్థాలు, దశలు చెప్పండి. మాటలను కింద సవరించవచ్చు.',
                ),
              ),
              const SizedBox(height: 12),
              _speechLanguagePicker(),
              const SizedBox(height: 8),
              RecipeDictation(
                language: _speechLanguage,
                onTranscript: _appendTranscript,
                onBusyChanged: (busy) => setState(() => _dictating = busy),
              ),
              const SizedBox(height: 12),
            ],
            if (_mode == _Mode.audio) ...[
              Text(
                _t(
                  'Choose a recording from Files. The app transcribes it on this device and saves the recording with the recipe.',
                  'ఫైల్స్‌లోంచి రికార్డింగ్‌ను ఎంచుకోండి. ఈ పరికరంలోనే మాటలు వచనంగా మారతాయి, రికార్డింగ్ వంటకంతో పాటు భద్రపడుతుంది.',
                ),
              ),
              const SizedBox(height: 12),
              _speechLanguagePicker(),
              const SizedBox(height: 8),
              if (_audio case final audio?) ...[
                if (_audioNeedsTranscript && _audioStage == null)
                  OutlinedButton.icon(
                    onPressed: _locked ? null : () => _transcribeAudio(audio),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(
                      _t('Retry transcription', 'మళ్లీ వచనంగా మార్చండి'),
                    ),
                  ),
              ] else
                OutlinedButton.icon(
                  onPressed: _locked ? null : _chooseAudio,
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text(_t('Choose audio file', 'ఆడియో ఫైల్ ఎంచుకోండి')),
                ),
              if (_audioStage case final stage?)
                Semantics(
                  liveRegion: true,
                  child: Text(recipeTranscriptionStageLabel(context, stage)),
                ),
            ],
            if (_audio case final audio?)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.audio_file_outlined),
                title: Text(
                  audio.memory.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  _t('Saved with the recipe', 'వంటకంతో పాటు భద్రపడుతుంది'),
                ),
                trailing: IconButton(
                  tooltip: _t(
                    'Remove attached recording',
                    'జోడించిన రికార్డింగ్‌ను తీసివేయండి',
                  ),
                  onPressed: _locked
                      ? null
                      : () => setState(() {
                          _audio = null;
                          _audioNeedsTranscript = false;
                          _error = null;
                        }),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ValueListenableBuilder(
              valueListenable: input,
              builder: (context, value, _) => Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _locked ? null : _sample,
                    icon: const Icon(Icons.description_outlined),
                    label: Text(_t('Load sample', 'నమూనా తెరవండి')),
                  ),
                  TextButton.icon(
                    onPressed: _locked || value.text.isEmpty ? null : _clear,
                    icon: const Icon(Icons.clear_rounded),
                    label: Text(_t('Clear', 'తొలగించండి')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (modeIsWeb) ...[
              Text(
                _t(
                  'Paste a public HTTPS recipe link. Import opens the recipe to review.',
                  'పబ్లిక్ HTTPS వంటకం లింక్ పేస్ట్ చేయండి. దిగుమతి చేసిన తర్వాత వంటకాన్ని పరిశీలించవచ్చు.',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('capture-url'),
                controller: _url,
                enabled: !_locked,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  if (!_busy && _url.text.trim().isNotEmpty) {
                    unawaited(_review());
                  }
                },
                decoration: InputDecoration(
                  labelText: _t('Recipe link', 'వంటకం లింక్'),
                  hintText: 'https://',
                  prefixIcon: const Icon(Icons.link),
                ),
              ),
            ] else
              TextField(
                key: const Key('capture-text'),
                controller: _source,
                enabled: !_locked,
                minLines: 6,
                maxLines: 14,
                keyboardType: TextInputType.multiline,
                textAlignVertical: TextAlignVertical.top,
                decoration: InputDecoration(
                  labelText: _t('Recipe text', 'వంటకం వచనం'),
                  alignLabelWithHint: true,
                  hintText: _t(
                    'Recipe name\nIngredients:\nSteps:',
                    'వంటకం పేరు\nపదార్థాలు:\nదశలు:',
                  ),
                  suffixIcon: _mode != _Mode.manual
                      ? null
                      : IconButton(
                          onPressed: _locked
                              ? null
                              : () => _setMode(_Mode.voice),
                          tooltip: _t('Dictate', 'మాట్లాడండి'),
                          icon: const Icon(Icons.mic_none_rounded),
                        ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error case final error?) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(error, style: TextStyle(color: colors.error)),
                ),
                const SizedBox(height: 8),
              ],
              ValueListenableBuilder(
                valueListenable: input,
                builder: (context, value, _) => FilledButton.icon(
                  onPressed:
                      _locked ||
                          (value.text.trim().isEmpty &&
                              (modeIsWeb || (_audio == null && _photo == null)))
                      ? null
                      : _review,
                  icon: _busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    modeIsWeb
                        ? _t('Import and review', 'దిగుమతి చేసి పరిశీలించండి')
                        : _t('Review draft', 'ముసాయిదా పరిశీలించండి'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeButton(_Mode mode) {
    final label = Text(
      _title(mode),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    if (_mode == mode) {
      return Semantics(
        selected: true,
        child: FilledButton.tonalIcon(
          onPressed: _locked ? null : () {},
          icon: Icon(_icon(mode)),
          label: label,
        ),
      );
    }
    return OutlinedButton.icon(
      onPressed:
          _locked || (mode == _Mode.audio && !RecipeTranscriber.supported)
          ? null
          : () => _setMode(mode),
      icon: Icon(_icon(mode)),
      label: label,
    );
  }

  void _setMode(_Mode mode) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _mode = mode;
      _error = null;
    });
  }
}
