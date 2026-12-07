import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:tarataram/core/ui.dart';

import 'recipe_speech_labels.dart';
import 'recipe_transcription.dart';

const _recordingLimit = Duration(minutes: 5);

enum _Phase { starting, listening, processing }

enum _End { transcribe, discard, interrupted }

/// Records recipe narration and delivers an editable transcript after capture.
class RecipeDictation extends StatefulWidget {
  const RecipeDictation({
    super.key,
    required this.language,
    required this.onTranscript,
    required this.onBusyChanged,
    this.transcriber = const RecipeTranscriber(),
  });

  final RecipeSpeechLanguage language;
  final ValueChanged<String> onTranscript;
  final ValueChanged<bool> onBusyChanged;
  final RecipeTranscriber transcriber;

  @override
  State<RecipeDictation> createState() => _RecipeDictationState();
}

class _RecipeDictationState extends State<RecipeDictation>
    with WidgetsBindingObserver {
  Completer<_End>? _endRecording;
  _Phase? _phase;
  RecipeTranscriptionStage _stage = RecipeTranscriptionStage.preparing;
  Stream<Amplitude>? _amplitude;
  String? _error;

  String _t(String en, String te) => tr(context, en, te);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _end(_End.discard);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _end(_End.discard);
    super.dispose();
  }

  void _end(_End reason) {
    final request = _endRecording;
    if (request != null && !request.isCompleted) request.complete(reason);
  }

  Future<void> _start() async {
    if (_endRecording != null || !RecipeTranscriber.supported) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final end = Completer<_End>();
    final language = widget.language;
    setState(() {
      _endRecording = end;
      _phase = _Phase.starting;
      _stage = RecipeTranscriptionStage.preparing;
      _error = null;
    });
    widget.onBusyChanged(true);

    final recorder = AudioRecorder();
    Directory? directory;
    StreamSubscription<RecordState>? recorderState;
    StreamSubscription<RecordStop>? recorderEnd;
    Timer? timeLimit;
    try {
      final allowed = await recorder.hasPermission();
      if (!mounted || end.isCompleted) return;
      if (!allowed) {
        _error = _t(
          'Allow microphone access for Tarataram in Settings.',
          'సెట్టింగ్‌లలో తరతరంకు మైక్రోఫోన్ అనుమతి ఇవ్వండి.',
        );
        return;
      }

      final cache = await getTemporaryDirectory();
      directory = await cache.createTemp('tarataram-dictation-');
      if (!mounted || end.isCompleted) return;
      final path = '${directory.path}/recipe.wav';
      recorderState = recorder.onStateChanged().listen((state) {
        if (state == RecordState.pause) _end(_End.interrupted);
      }, onError: (Object _) => _end(_End.interrupted));
      recorderEnd = recorder.onStopped().listen((event) {
        if (event.reason != RecordStopReason.stop) _end(_End.interrupted);
      });
      await recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          audioRouteChange: AudioRouteChangeMode.stop,
        ),
        path: path,
      );
      if (mounted && !end.isCompleted) {
        setState(() {
          _phase = _Phase.listening;
          _amplitude = Stream<void>.periodic(const Duration(milliseconds: 160))
              .asyncMap((_) => recorder.getAmplitude());
        });
        timeLimit = Timer(_recordingLimit, () => _end(_End.transcribe));
      }

      final reason = await end.future;
      if (!mounted || reason != _End.transcribe) {
        await recorder.cancel();
        if (mounted && reason == _End.interrupted) {
          _error = _t(
            'Microphone recording was interrupted. Try again.',
            'మైక్రోఫోన్ రికార్డింగ్‌కు అంతరాయం కలిగింది. మళ్లీ ప్రయత్నించండి.',
          );
        }
        return;
      }

      setState(() => _phase = _Phase.processing);
      final recording = await recorder.stop();
      if (!mounted) return;
      if (recording == null) {
        _error = _t(
          'No recording was captured. Try again.',
          'రికార్డింగ్ దొరకలేదు. మళ్లీ ప్రయత్నించండి.',
        );
        return;
      }
      final transcript = await widget.transcriber.transcribe(
        recording,
        language: language,
        onStage: (stage) {
          if (mounted) setState(() => _stage = stage);
        },
      );
      if (mounted) widget.onTranscript(transcript);
    } on RecipeTranscriptionException catch (error) {
      if (mounted) {
        _error = recipeTranscriptionFailureLabel(context, error.failure);
      }
    } on Exception catch (error) {
      if (mounted) {
        final noInput =
            error is PlatformException &&
            (error.code == 'no_input_device' ||
                (error.code == 'record' &&
                    error.details == 'No audio input is available.'));
        _error = noInput
            ? _t(
                'No microphone is available. Check your audio input and try again.',
                'మైక్రోఫోన్ అందుబాటులో లేదు. ఆడియో ఇన్‌పుట్‌ను తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.',
              )
            : _t(
                'Could not record from the microphone. Try again.',
                'మైక్రోఫోన్‌తో రికార్డ్ చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి.',
              );
      }
    } finally {
      timeLimit?.cancel();
      await recorderState?.cancel();
      await recorderEnd?.cancel();
      try {
        await recorder.dispose();
      } on Exception {
        // A disconnected recorder may already have released its resources.
      }
      try {
        await directory?.delete(recursive: true);
      } on FileSystemException {
        // The operating system can clear the temporary directory first.
      }
      if (mounted) {
        setState(() {
          _phase = null;
          _amplitude = null;
          _endRecording = null;
        });
        widget.onBusyChanged(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!RecipeTranscriber.supported) {
      return Text(
        recipeTranscriptionFailureLabel(
          context,
          RecipeTranscriptionFailure.unavailable,
        ),
      );
    }
    final listening = _phase == _Phase.listening;
    final status = switch (_phase) {
      null => null,
      _Phase.starting => _t('Opening microphone…', 'మైక్రోఫోన్ తెరుస్తోంది…'),
      _Phase.listening => _t('Listening…', 'మీ మాటలు వింటోంది…'),
      _Phase.processing => recipeTranscriptionStageLabel(context, _stage),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (status != null) ...[
          Semantics(liveRegion: true, child: Text(status)),
          const SizedBox(height: 8),
          if (listening)
            ExcludeSemantics(
              child: StreamBuilder<Amplitude>(
                stream: _amplitude,
                builder: (context, snapshot) {
                  final db = snapshot.data?.current ?? -60;
                  return LinearProgressIndicator(
                    value: ((db + 60) / 60).clamp(0.0, 1.0),
                  );
                },
              ),
            )
          else
            const LinearProgressIndicator(),
          const SizedBox(height: 8),
        ],
        FilledButton.tonalIcon(
          onPressed: switch (_phase) {
            null => _start,
            _Phase.listening => () => _end(_End.transcribe),
            _ => null,
          },
          icon: Icon(listening ? Icons.stop_rounded : Icons.mic_rounded),
          label: Text(
            listening
                ? _t('Stop and transcribe', 'ఆపి వచనంగా మార్చండి')
                : _t('Start listening', 'మాటలు వినడం మొదలుపెట్టండి'),
          ),
        ),
        if (listening)
          TextButton(
            onPressed: () => _end(_End.discard),
            child: Text(_t('Cancel recording', 'రికార్డింగ్ రద్దు చేయండి')),
          ),
        if (_error case final error?)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
