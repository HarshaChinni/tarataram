import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

/// A plain-text adapter for the native bridge in whisper_cpp_flutter_plus 0.5.1.
final class RecipeWhisperEngine {
  const RecipeWhisperEngine._(this._contextAddress);

  final int _contextAddress;

  static Future<RecipeWhisperEngine> load(
    String path, {
    required bool cpuOnly,
  }) async {
    final address = await Isolate.run(() {
      final nativePath = path.toNativeUtf8();
      try {
        final context = _WhisperBindings.instance.contextCreate(
          nativePath,
          cpuOnly ? 2 : 0,
          1,
          0,
          0,
          0,
        );
        if (context == nullptr) throw StateError('Cannot load speech model');
        return context.address;
      } finally {
        malloc.free(nativePath);
      }
    });
    return RecipeWhisperEngine._(address);
  }

  Future<({String language, String text})> transcribe(
    Float32List samples, {
    required String language,
    bool detectLanguage = false,
    bool noTimestamps = false,
    String? vadModelPath,
  }) {
    final address = _contextAddress;
    return Isolate.run(() {
      final bindings = _WhisperBindings.instance;
      final context = Pointer<Void>.fromAddress(address);
      final job = bindings.jobCreate(0);
      if (job == nullptr) throw StateError('Cannot create speech job');
      try {
        return _run(
          bindings,
          context,
          job,
          samples,
          language: language,
          detectLanguage: detectLanguage,
          noTimestamps: noTimestamps,
          vadModelPath: vadModelPath,
        );
      } finally {
        bindings.jobFree(job);
      }
    });
  }

  void dispose() {
    _WhisperBindings.instance.contextFree(
      Pointer<Void>.fromAddress(_contextAddress),
    );
  }
}

({String language, String text}) _run(
  _WhisperBindings bindings,
  Pointer<Void> context,
  Pointer<Void> job,
  Float32List samples, {
  required String language,
  required bool detectLanguage,
  required bool noTimestamps,
  required String? vadModelPath,
}) => using((arena) {
  final pcm = arena<Float>(samples.length);
  pcm.asTypedList(samples.length).setAll(0, samples);
  void setInt(String key, int value) {
    bindings.setInt(job, key.toNativeUtf8(allocator: arena), value);
  }

  void setString(String key, String value) {
    bindings.setString(
      job,
      key.toNativeUtf8(allocator: arena),
      value.toNativeUtf8(allocator: arena),
    );
  }

  setInt('threads', 4);
  setInt('no_context', 1);
  setInt('token_timestamps', 0);
  setInt('detect_language', detectLanguage ? 1 : 0);
  setInt('no_timestamps', noTimestamps ? 1 : 0);
  setInt('suppress_nst', detectLanguage ? 0 : 1);
  setString('language', language);
  if (language == 'te') {
    bindings.setDouble(
      job,
      'temperature_inc'.toNativeUtf8(allocator: arena),
      0,
    );
  }
  if (vadModelPath != null) {
    setInt('vad', 1);
    setInt('vad_speech_pad_ms', 150);
    setString('vad_model_path', vadModelPath);
  }

  final output = bindings.run(context, job, pcm, samples.length);
  if (output == nullptr) throw StateError('Speech inference failed');
  try {
    // A token can contain only part of a Telugu UTF-8 character. The bridge
    // places raw tokens in its JSON even though the joined transcript is valid.
    final data = jsonDecode(
      utf8.decode(
        output.cast<Uint8>().asTypedList(output.length),
        allowMalformed: true,
      ),
    ) as Map<String, dynamic>;
    return (language: data['language'] as String, text: data['text'] as String);
  } finally {
    bindings.stringFree(output);
  }
});

final class _WhisperBindings {
  _WhisperBindings();

  static final instance = _WhisperBindings();

  final _library = Platform.isAndroid
      ? DynamicLibrary.open('libwhisper_flutter.so')
      : DynamicLibrary.process();

  late final contextCreate = _library
      .lookupFunction<
        Pointer<Void> Function(
          Pointer<Utf8>,
          Int32,
          Int32,
          Int32,
          Int32,
          Int32,
        ),
        Pointer<Void> Function(Pointer<Utf8>, int, int, int, int, int)
      >('wf_context_create');
  late final contextFree = _library
      .lookupFunction<
        Void Function(Pointer<Void>),
        void Function(Pointer<Void>)
      >('wf_context_free');
  late final jobCreate = _library
      .lookupFunction<
        Pointer<Void> Function(Int32),
        Pointer<Void> Function(int)
      >('wf_job_create');
  late final jobFree = _library
      .lookupFunction<
        Void Function(Pointer<Void>),
        void Function(Pointer<Void>)
      >('wf_job_free');
  late final setInt = _library
      .lookupFunction<
        Void Function(Pointer<Void>, Pointer<Utf8>, Int64),
        void Function(Pointer<Void>, Pointer<Utf8>, int)
      >('wf_job_set_int');
  late final setDouble = _library
      .lookupFunction<
        Void Function(Pointer<Void>, Pointer<Utf8>, Double),
        void Function(Pointer<Void>, Pointer<Utf8>, double)
      >('wf_job_set_double');
  late final setString = _library
      .lookupFunction<
        Void Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>),
        void Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>)
      >('wf_job_set_string');
  late final run = _library
      .lookupFunction<
        Pointer<Utf8> Function(
          Pointer<Void>,
          Pointer<Void>,
          Pointer<Float>,
          Int32,
        ),
        Pointer<Utf8> Function(
          Pointer<Void>,
          Pointer<Void>,
          Pointer<Float>,
          int,
        )
      >('wf_run');
  late final stringFree = _library
      .lookupFunction<
        Void Function(Pointer<Utf8>),
        void Function(Pointer<Utf8>)
      >('wf_string_free');
}
