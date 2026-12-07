import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:tarataram/features/capture/recipe_audio.dart';

final class _AudioFile extends PlatformFile {
  _AudioFile(this.name, this.chunks, {this.reportedLength});

  @override
  final String name;
  final List<Uint8List> chunks;
  final int? reportedLength;

  @override
  Uri get uri => Uri.file('/fixture/$name');

  @override
  XFile get xFile => XFile(uri.toFilePath());

  @override
  int? lengthSync() => reportedLength;

  @override
  Future<int?> length() async => reportedLength;

  @override
  Future<Uint8List> readAsBytes() => throw UnimplementedError();

  @override
  Stream<Uint8List> readAsByteStream() => Stream.fromIterable(chunks);
}

void main() {
  test('keeps recording bytes, file name and playable MIME type', () async {
    final audio = await RecipeAudio.read(
      _AudioFile('Family Lemon Rice.M4A', [
        Uint8List.fromList([1, 2, 3]),
      ]),
    );
    expect(audio.memory.title, 'Family Lemon Rice.M4A');
    expect(audio.memory.mimeType, 'audio/mp4');
    expect(base64Decode(audio.memory.data), [1, 2, 3]);
  });

  test('rejects an oversized file even when its provider omits size', () async {
    final chunk = Uint8List(1024 * 1024);
    await expectLater(
      RecipeAudio.read(
        _AudioFile('Long recording.wav', List.filled(13, chunk)),
      ),
      throwsA(RecipeAudioFailure.tooLarge),
    );
  });

  test('rejects an oversized reported length before streaming', () async {
    await expectLater(
      RecipeAudio.read(
        _AudioFile('Large.wav', [], reportedLength: 12 * 1024 * 1024 + 1),
      ),
      throwsA(RecipeAudioFailure.tooLarge),
    );
  });

  test('rejects empty files and unknown file types', () async {
    await expectLater(
      RecipeAudio.read(_AudioFile('Empty.wav', [])),
      throwsA(RecipeAudioFailure.unsupported),
    );
    await expectLater(
      RecipeAudio.read(
        _AudioFile('Recipe.txt', [
          Uint8List.fromList([1]),
        ]),
      ),
      throwsA(RecipeAudioFailure.unsupported),
    );
  });
}
