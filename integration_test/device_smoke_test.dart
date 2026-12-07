import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show SizedBox, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/features/cookbook/voice_memories.dart';
import 'package:tarataram/main.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'device opens the Telugu cookbook and keeps the screen on for cooking',
    (tester) async {
      final store = CookbookStore.memory();
      await store.setLocale('te');
      await tester.pumpWidget(TarataramApp(store: store));
      await tester.pumpAndSettle();
      expect(find.text('తరతరం'), findsOneWidget);
      final rice = find.byKey(const ValueKey('recipe-seed-rice'));
      await tester.ensureVisible(rice);
      await tester.tap(rice);
      await tester.pumpAndSettle();
      for (var stage = 0; stage < 2; stage++) {
        final cook = find.text('వంట మొదలుపెట్టండి');
        await tester.ensureVisible(cook);
        await tester.tap(cook);
        await tester.pumpAndSettle();
      }
      expect(await WakelockPlus.enabled, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(await WakelockPlus.enabled, isFalse);
    },
  );

  testWidgets('native OCR recognizes a local recipe image on the device', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp('tarataram-ocr-');
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final picture = ui.PictureRecorder();
      final canvas = ui.Canvas(picture);
      canvas.drawColor(const Color(0xffffffff), ui.BlendMode.src);
      final title = TextPainter(
        text: const TextSpan(
          text: 'Tomato Rice\nIngredients\n2 cups of rice\n3 tomatoes\nCook for 5 minutes',
          style: TextStyle(color: Color(0xff000000), fontSize: 44, height: 1.5),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout(maxWidth: 900);
      title.paint(canvas, const Offset(40, 35));
      title.dispose();
      final recording = picture.endRecording();
      final rendered = await recording.toImage(1000, 470);
      recording.dispose();
      final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
      rendered.dispose();
      final file = await File('${directory.path}/recipe.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      final recognized = await recognizer.processImage(
        InputImage.fromFilePath(file.path),
      );
      expect(recognized.text.toLowerCase(), contains('tomato rice'));
      expect(recognized.text.toLowerCase(), contains('cook for 5 minutes'));
    } finally {
      await recognizer.close();
      await directory.delete(recursive: true);
    }
  });

  testWidgets('native player can play an attached WAV voice memory', (
    tester,
  ) async {
    const sampleRate = 16000;
    final clip = pcm16ToWav(Uint8List(sampleRate), sampleRate: sampleRate);
    final player = AudioPlayer();
    try {
      final completed = player.onPlayerComplete.first.timeout(
        const Duration(seconds: 8),
      );
      await player.play(BytesSource(clip, mimeType: 'audio/wav'));
      await completed;
      expect(player.state, PlayerState.completed);
    } finally {
      await player.dispose();
    }
  });
}
