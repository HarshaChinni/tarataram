import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';
import 'package:tarataram/features/capture/recipe_dictation.dart';
import 'package:tarataram/features/capture/recipe_transcription.dart';

void main() {
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late _FakeRecorder recorder;
  late Directory cache;

  setUp(() {
    final originalRecorder = RecordPlatform.instance;
    recorder = _FakeRecorder();
    RecordPlatform.instance = recorder;
    cache = Directory.systemTemp.createTempSync('recipe-dictation-test-');
    messenger.setMockMethodCallHandler(paths, (call) async {
      expect(call.method, 'getTemporaryDirectory');
      return cache.path;
    });
    addTearDown(() {
      RecordPlatform.instance = originalRecorder;
      messenger.setMockMethodCallHandler(paths, null);
      cache.deleteSync(recursive: true);
    });
  });

  testWidgets('stops and transcribes a recording in the selected language', (
    tester,
  ) async {
    final transcriber = _FakeTranscriber();
    final busyChanges = <bool>[];
    final transcripts = <String>[];
    final idle = Completer<void>.sync();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecipeDictation(
            language: RecipeSpeechLanguage.telugu,
            onTranscript: transcripts.add,
            onBusyChanged: (busy) {
              busyChanges.add(busy);
              if (!busy) idle.complete();
            },
            transcriber: transcriber,
          ),
        ),
      ),
    );

    await tester.runAsync(() async {
      await tester.tap(find.text('Start listening'));
      await recorder.started.future.timeout(const Duration(seconds: 5));
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump();
    expect(find.text('Listening…'), findsOneWidget);
    expect(busyChanges, [true]);
    expect(recorder.config?.encoder, AudioEncoder.wav);
    expect(recorder.config?.sampleRate, 16000);
    expect(recorder.config?.numChannels, 1);

    await tester.runAsync(() async {
      await tester.tap(find.text('Stop and transcribe'));
      await transcriber.started.future.timeout(const Duration(seconds: 5));
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump();
    expect(find.text('Turning speech into text…'), findsOneWidget);
    expect(transcriber.language, RecipeSpeechLanguage.telugu);
    expect(transcriber.path, recorder.path);
    expect(busyChanges, [true]);
    expect(transcripts, isEmpty);

    await tester.runAsync(() async {
      transcriber.result.complete('ఉప్పు కలపండి');
      await idle.future.timeout(const Duration(seconds: 5));
    });
    await tester.pump();
    expect(busyChanges, [true, false]);
    expect(transcripts, ['ఉప్పు కలపండి']);
    expect(find.text('Start listening'), findsOneWidget);
    expect(cache.listSync(), isEmpty);
  });

  testWidgets('permission denial releases the capture controls', (
    tester,
  ) async {
    recorder.allowed = false;
    final transcriber = _FakeTranscriber();
    final busyChanges = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecipeDictation(
            language: RecipeSpeechLanguage.automatic,
            onTranscript: (_) => fail('Permission-denied capture has no text'),
            onBusyChanged: busyChanges.add,
            transcriber: transcriber,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Start listening'));
    await tester.pump();
    expect(
      find.text('Allow microphone access for Tarataram in Settings.'),
      findsOneWidget,
    );
    expect(busyChanges, [true, false]);
    expect(recorder.started.isCompleted, isFalse);
    expect(transcriber.started.isCompleted, isFalse);
  });

  testWidgets('reports an unavailable audio input and releases controls', (
    tester,
  ) async {
    recorder.startError = PlatformException(
      code: 'record',
      message: 'Failed to start recording: No audio input is available.',
      details: 'No audio input is available.',
    );
    final busyChanges = <bool>[];
    final idle = Completer<void>.sync();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecipeDictation(
            language: RecipeSpeechLanguage.automatic,
            onTranscript: (_) => fail('An unavailable microphone has no text'),
            onBusyChanged: (busy) {
              busyChanges.add(busy);
              if (!busy) idle.complete();
            },
          ),
        ),
      ),
    );

    await tester.runAsync(() async {
      await tester.tap(find.text('Start listening'));
      await idle.future.timeout(const Duration(seconds: 5));
    });
    await tester.pump();
    expect(
      find.text(
        'No microphone is available. Check your audio input and try again.',
      ),
      findsOneWidget,
    );
    expect(busyChanges, [true, false]);
    expect(find.text('Start listening'), findsOneWidget);
    expect(cache.listSync(), isEmpty);
  });

  testWidgets('cancelling releases the microphone and deletes the recording', (
    tester,
  ) async {
    final transcriber = _FakeTranscriber();
    final idle = Completer<void>.sync();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecipeDictation(
            language: RecipeSpeechLanguage.automatic,
            onTranscript: (_) => fail('Cancelled capture has no text'),
            onBusyChanged: (busy) {
              if (!busy) idle.complete();
            },
            transcriber: transcriber,
          ),
        ),
      ),
    );

    await tester.runAsync(() async {
      await tester.tap(find.text('Start listening'));
      await recorder.started.future.timeout(const Duration(seconds: 5));
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text('Cancel recording'));
      await idle.future.timeout(const Duration(seconds: 5));
    });
    await tester.pump();
    expect(recorder.cancelled, isTrue);
    expect(transcriber.started.isCompleted, isFalse);
    expect(cache.listSync(), isEmpty);
    expect(find.text('Start listening'), findsOneWidget);
  });
}

class _FakeRecorder extends RecordPlatform {
  final started = Completer<void>.sync();
  bool allowed = true;
  bool cancelled = false;
  bool _recording = false;
  String? path;
  RecordConfig? config;
  PlatformException? startError;

  @override
  Future<void> create(String recorderId) async {}

  @override
  Future<bool> hasPermission(String recorderId, {bool request = true}) async =>
      allowed;

  @override
  Future<void> start(
    String recorderId,
    RecordConfig config, {
    required String path,
  }) async {
    if (startError case final error?) throw error;
    this.path = path;
    this.config = config;
    File(path).createSync();
    _recording = true;
    started.complete();
  }

  @override
  Stream<RecordState> onStateChanged(String recorderId) => const Stream.empty();

  @override
  Future<String?> stop(String recorderId) async {
    _recording = false;
    return path;
  }

  @override
  Future<void> cancel(String recorderId) async {
    _recording = false;
    cancelled = true;
  }

  @override
  Future<bool> isRecording(String recorderId) async => _recording;

  @override
  Future<void> dispose(String recorderId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTranscriber implements RecipeTranscriber {
  final started = Completer<void>.sync();
  final result = Completer<String>.sync();
  String? path;
  RecipeSpeechLanguage? language;

  @override
  Future<String> transcribe(
    String path, {
    required RecipeSpeechLanguage language,
    void Function(RecipeTranscriptionStage)? onStage,
  }) async {
    this.path = path;
    this.language = language;
    onStage?.call(RecipeTranscriptionStage.transcribing);
    started.complete();
    return result.future;
  }
}
