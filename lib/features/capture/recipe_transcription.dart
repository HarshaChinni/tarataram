import 'package:flutter/foundation.dart';

import 'recipe_transcription_stub.dart'
    if (dart.library.io) 'recipe_transcription_native.dart'
    as platform;

enum RecipeSpeechLanguage { automatic, english, telugu }

enum RecipeTranscriptionStage { preparing, downloading, transcribing }

enum RecipeTranscriptionFailure {
  unavailable,
  busy,
  modelDownload,
  invalidAudio,
  noSpeech,
  failed,
}

class RecipeTranscriptionException implements Exception {
  const RecipeTranscriptionException(this.failure);

  final RecipeTranscriptionFailure failure;
}

/// Transcribes a local audio file on the phone. Only model weights are fetched.
class RecipeTranscriber {
  const RecipeTranscriber();

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  Future<String> transcribe(
    String path, {
    required RecipeSpeechLanguage language,
    void Function(RecipeTranscriptionStage)? onStage,
  }) async {
    if (!supported) {
      throw const RecipeTranscriptionException(
        RecipeTranscriptionFailure.unavailable,
      );
    }
    return platform.transcribe(path, language: language, onStage: onStage);
  }
}
