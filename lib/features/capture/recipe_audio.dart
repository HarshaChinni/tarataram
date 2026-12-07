import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:tarataram/core/ids.dart';
import 'package:tarataram/core/models.dart';

import 'recipe_transcription.dart';

const _maxAudioBytes = 12 * 1024 * 1024;

enum RecipeAudioFailure implements Exception { tooLarge, unsupported }

class RecipeAudio {
  const RecipeAudio._(this.memory, this._extension);

  final VoiceMemory memory;
  final String _extension;

  static Future<RecipeAudio?> pick() async {
    final file = await FilePicker.pickFile(type: FileType.audio);
    return file == null ? null : read(file);
  }

  static Future<RecipeAudio> read(PlatformFile file) async {
    final extension = file.extension?.toLowerCase();
    final mimeType = switch (extension) {
      'wav' => 'audio/wav',
      'm4a' || 'mp4' => 'audio/mp4',
      'aac' => 'audio/aac',
      'mp3' => 'audio/mpeg',
      'flac' => 'audio/flac',
      'ogg' || 'oga' || 'opus' => 'audio/ogg',
      _ => null,
    };
    if (mimeType == null) throw RecipeAudioFailure.unsupported;
    if ((file.lengthSync() ?? 0) > _maxAudioBytes) {
      throw RecipeAudioFailure.tooLarge;
    }

    final bytes = BytesBuilder(copy: false);
    await for (final chunk in file.readAsByteStream()) {
      if (bytes.length + chunk.length > _maxAudioBytes) {
        throw RecipeAudioFailure.tooLarge;
      }
      bytes.add(chunk);
    }
    if (bytes.isEmpty) throw RecipeAudioFailure.unsupported;

    return RecipeAudio._(
      VoiceMemory(
        id: newId(),
        title: file.name,
        data: base64Encode(bytes.takeBytes()),
        mimeType: mimeType,
        recordedAt: DateTime.now(),
      ),
      extension!,
    );
  }

  Future<String> transcribe({
    required RecipeSpeechLanguage language,
    required void Function(RecipeTranscriptionStage) onStage,
  }) async {
    final directory = await Directory.systemTemp.createTemp('recipe-audio-');
    try {
      final input = await File('${directory.path}/recording.$_extension')
          .writeAsBytes(base64Decode(memory.data));
      return await const RecipeTranscriber().transcribe(
        input.path,
        language: language,
        onStage: onStage,
      );
    } finally {
      try {
        await directory.delete(recursive: true);
      } on FileSystemException {
        // The OS may already have purged the temporary copy.
      }
    }
  }
}
