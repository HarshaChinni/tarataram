import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audio_decoder/audio_decoder.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:whisper_cpp_flutter_plus/whisper_cpp_flutter_plus.dart';

import 'recipe_transcription.dart';

const _small = WhisperModelDescriptor(
  id: 'small-q5_1',
  fileName: 'ggml-small-q5_1.bin',
  url:
      'https://huggingface.co/ggerganov/whisper.cpp/resolve/'
      '5359861c739e955e79d9a303bcbc70fb988958b1/ggml-small-q5_1.bin',
  sha256: 'ae85e4a935d7a567bd102fe55afc16bb595bdb618e11b2fc7591bc08120411bb',
  approximateBytes: 190085487,
  languageScope: WhisperModelLanguageScope.multilingual,
  purpose: WhisperModelPurpose.transcription,
);

// Speech Lab, IIT Madras's Telugu Whisper small, quantized by Ukta.
const _telugu = WhisperModelDescriptor(
  id: 'telugu-small-q5_1',
  fileName: 'ggml-te-small.bin',
  url:
      'https://huggingface.co/ukta-app/indic-whisper-ggml/resolve/'
      'a3d637b81797a1d680e6933b71058ac9e00681fd/ggml-te-small.bin',
  sha256: '47369abd7ee13b624606b762a860a42d7cbea8f320e3c4553954d1fea748d49e',
  approximateBytes: 190085487,
  languageScope: WhisperModelLanguageScope.multilingual,
  purpose: WhisperModelPurpose.transcription,
);

const _maxDuration = Duration(minutes: 15);
const _maxDecodedBytes = 180 * 1024 * 1024;
const _sampleRate = 16000;
const _audioInput = MethodChannel('tarataram/recipe_audio_input');

bool _working = false;

Future<String> transcribe(
  String path, {
  required RecipeSpeechLanguage language,
  void Function(RecipeTranscriptionStage)? onStage,
}) async {
  if (_working) {
    throw const RecipeTranscriptionException(RecipeTranscriptionFailure.busy);
  }
  _working = true;
  WhisperEngine? engine;
  try {
    onStage?.call(RecipeTranscriptionStage.preparing);
    final samples = await _decode(path);
    if (samples.isEmpty) {
      throw const RecipeTranscriptionException(
        RecipeTranscriptionFailure.noSpeech,
      );
    }

    final vad = await _model(WhisperModelCatalog.sileroVad, onStage);
    final regions = await Isolate.run(() => _speechRegions(samples, vad));
    if (regions.isEmpty) {
      throw const RecipeTranscriptionException(
        RecipeTranscriptionFailure.noSpeech,
      );
    }

    final isSimulator =
        Platform.isIOS &&
        await _audioInput.invokeMethod<bool>('isSimulator') == true;
    // The simulated Metal device cannot map all of Whisper's model tensors.
    final config = WhisperConfig(
      backend: isSimulator ? WhisperBackend.cpu : WhisperBackend.automatic,
    );
    var useTelugu = language == RecipeSpeechLanguage.telugu;
    if (!useTelugu) {
      final model = await _model(_small, onStage);
      onStage?.call(RecipeTranscriptionStage.transcribing);
      engine = await WhisperEngine.load(model, config: config);
      if (language == RecipeSpeechLanguage.automatic) {
        final start = regions.first.$1;
        final probe = Float32List.sublistView(
          samples,
          start,
          math.min(regions.last.$2, start + 18 * _sampleRate),
        );
        final result = await engine
            .transcribe(
              probe,
              options: const TranscribeOptions(
                language: 'auto',
                detectLanguage: true,
                tokenTimestamps: false,
              ),
            )
            .result;
        useTelugu = result.language != 'en';
      }
    }

    final String text;
    if (useTelugu) {
      engine?.dispose();
      engine = null;
      final model = await _model(_telugu, onStage);
      onStage?.call(RecipeTranscriptionStage.transcribing);
      engine = await WhisperEngine.load(model, config: config);
      text = await _transcribeTelugu(engine, samples, regions);
    } else {
      final result = await engine!
          .transcribe(
            samples,
            options: TranscribeOptions(
              language: 'en',
              tokenTimestamps: false,
              suppressNonSpeechTokens: true,
              enableVad: true,
              vadModelPath: vad,
              vadSpeechPadMs: 150,
            ),
          )
          .result;
      text = result.text.trim();
    }
    if (text.isEmpty) {
      throw const RecipeTranscriptionException(
        RecipeTranscriptionFailure.noSpeech,
      );
    }
    return text;
  } on RecipeTranscriptionException {
    rethrow;
  } catch (_) {
    throw const RecipeTranscriptionException(RecipeTranscriptionFailure.failed);
  } finally {
    _working = false;
    engine?.dispose();
  }
}

Future<Float32List> _decode(String path) async {
  final input = File(path);
  if (!path.startsWith(Platform.pathSeparator) || !await input.exists()) {
    throw const RecipeTranscriptionException(
      RecipeTranscriptionFailure.invalidAudio,
    );
  }
  final directory = await (await getTemporaryDirectory()).createTemp(
    'recipe_pcm_',
  );
  try {
    final (durationMs, sampleRate, channels) = await _audioInfo(input.path);
    final decodedBytes = durationMs * sampleRate * channels * 2 / 1000;
    if (durationMs <= 0 ||
        durationMs > _maxDuration.inMilliseconds ||
        sampleRate <= 0 ||
        channels <= 0 ||
        decodedBytes > _maxDecodedBytes) {
      throw const RecipeTranscriptionException(
        RecipeTranscriptionFailure.invalidAudio,
      );
    }
    final wav = await AudioDecoder.convertToWav(
      input.path,
      '${directory.path}/speech.wav',
      sampleRate: _sampleRate,
      channels: 1,
      bitDepth: 16,
    );
    final decoded = File(wav);
    final maxWavBytes = _maxDuration.inSeconds * _sampleRate * 2 + 4096;
    if (await decoded.length() > maxWavBytes) {
      throw const RecipeTranscriptionException(
        RecipeTranscriptionFailure.invalidAudio,
      );
    }
    return await Isolate.run(() => WhisperAudio.readWav(decoded));
  } on MissingPluginException {
    throw const RecipeTranscriptionException(
      RecipeTranscriptionFailure.unavailable,
    );
  } on RecipeTranscriptionException {
    rethrow;
  } catch (_) {
    throw const RecipeTranscriptionException(
      RecipeTranscriptionFailure.invalidAudio,
    );
  } finally {
    try {
      await directory.delete(recursive: true);
    } on FileSystemException {
      // The operating system can clear its temporary directory independently.
    }
  }
}

Future<(num, num, num)> _audioInfo(String path) async {
  if (Platform.isIOS) {
    final info = await _audioInput.invokeMapMethod<String, num>('info', path);
    return (
      info?['durationMs'] ?? 0,
      info?['sampleRate'] ?? 0,
      info?['channels'] ?? 0,
    );
  }
  final info = await AudioDecoder.getAudioInfo(path);
  return (info.duration.inMilliseconds, info.sampleRate, info.channels);
}

// Use pauses to keep Telugu decoding windows within its token budget.
List<(int, int)> _speechRegions(Float32List samples, String vadPath) {
  final detector = WhisperVad.load(vadPath, useGpu: false);
  try {
    final regions = detector.segments(
      samples,
      threshold: 0.35,
      minSilenceMs: 180,
      maxSpeechSeconds: 8,
      speechPadMs: 130,
    );
    // The pinned bridge wraps whisper.cpp's centiseconds as seconds.
    const timestampScale = 100 * Duration.millisecondsPerSecond;
    return [
      for (final region in regions)
        (
          (region.start.inMilliseconds * _sampleRate ~/ timestampScale).clamp(
            0,
            samples.length,
          ),
          (region.end.inMilliseconds * _sampleRate ~/ timestampScale).clamp(
            0,
            samples.length,
          ),
        ),
    ];
  } finally {
    detector.dispose();
  }
}

Future<String> _transcribeTelugu(
  WhisperEngine engine,
  Float32List samples,
  List<(int, int)> regions,
) async {
  const window = 9 * _sampleRate;
  final excerpts = <String>[];
  var first = 0;
  while (first < regions.length) {
    var last = first;
    final start = regions[first].$1;
    while (last + 1 < regions.length &&
        regions[last + 1].$2 - start <= window) {
      last++;
    }
    final end = regions[last].$2;
    first = last + 1;
    if (end <= start) continue;
    final result = await engine
        .transcribe(
          Float32List.sublistView(samples, start, end),
          options: const TranscribeOptions(
            language: 'te',
            tokenTimestamps: false,
            noTimestamps: true,
            suppressNonSpeechTokens: true,
            temperatureIncrement: 0,
          ),
        )
        .result;
    final text = result.text.trim();
    if (text.isNotEmpty) excerpts.add(text);
  }
  return excerpts.join(' ');
}

Future<String> _model(
  WhisperModelDescriptor model,
  void Function(RecipeTranscriptionStage)? onStage,
) async {
  WhisperModelManager? manager;
  try {
    final cache = await getApplicationCacheDirectory();
    final directory = Directory('${cache.path}/recipe_speech_models');
    manager = WhisperModelManager(storageDirectory: directory);
    File? file;
    try {
      file = await manager.findCatalogModel(model);
    } on FormatException {
      await manager.delete(model.fileName);
    }
    if (file == null) {
      onStage?.call(RecipeTranscriptionStage.downloading);
      final partial = File('${directory.path}/${model.fileName}.part');
      // A complete partial file can be left behind if the process exits
      // before checksum verification. Its resume range would be past EOF.
      if (await partial.exists() &&
          await partial.length() >= model.approximateBytes) {
        await partial.delete();
      }
      await manager
          .downloadCatalogModel(model)
          .timeout(const Duration(seconds: 45))
          .drain<void>();
      file = await manager.find(model.fileName);
    }
    return file!.path;
  } catch (_) {
    throw const RecipeTranscriptionException(
      RecipeTranscriptionFailure.modelDownload,
    );
  } finally {
    manager?.close();
  }
}
