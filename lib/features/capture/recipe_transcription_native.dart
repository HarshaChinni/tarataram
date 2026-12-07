import 'dart:io';
import 'dart:isolate';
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

    final (model, vad) = await _models(onStage);
    onStage?.call(RecipeTranscriptionStage.transcribing);
    final isSimulator =
        Platform.isIOS &&
        await _audioInput.invokeMethod<bool>('isSimulator') == true;
    // The simulated Metal device cannot map all of Whisper's model tensors.
    engine = await WhisperEngine.load(
      model,
      config: WhisperConfig(
        backend: isSimulator ? WhisperBackend.cpu : WhisperBackend.automatic,
      ),
    );
    final result = await engine
        .transcribe(
          samples,
          options: TranscribeOptions(
            language: switch (language) {
              RecipeSpeechLanguage.automatic => 'auto',
              RecipeSpeechLanguage.english => 'en',
              RecipeSpeechLanguage.telugu => 'te',
            },
            tokenTimestamps: false,
            suppressNonSpeechTokens: true,
            enableVad: true,
            vadModelPath: vad,
            vadSpeechPadMs: 150,
          ),
        )
        .result;
    final text = result.text.trim();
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

Future<(String, String)> _models(
  void Function(RecipeTranscriptionStage)? onStage,
) async {
  WhisperModelManager? manager;
  try {
    final cache = await getApplicationCacheDirectory();
    final directory = Directory('${cache.path}/recipe_speech_models');
    manager = WhisperModelManager(storageDirectory: directory);
    final models = [_small, WhisperModelCatalog.sileroVad];
    final paths = <String>[];
    var downloading = false;
    for (final model in models) {
      File? file;
      try {
        file = await manager.findCatalogModel(model);
      } on FormatException {
        await manager.delete(model.fileName);
      }
      if (file == null) {
        if (!downloading) {
          downloading = true;
          onStage?.call(RecipeTranscriptionStage.downloading);
        }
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
      if (file == null) {
        throw const RecipeTranscriptionException(
          RecipeTranscriptionFailure.modelDownload,
        );
      }
      paths.add(file.path);
    }
    return (paths.first, paths.last);
  } catch (_) {
    throw const RecipeTranscriptionException(
      RecipeTranscriptionFailure.modelDownload,
    );
  } finally {
    manager?.close();
  }
}
