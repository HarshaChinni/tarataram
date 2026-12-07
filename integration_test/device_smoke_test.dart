import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Image, SizedBox, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/features/capture/recipe_photo_ocr.dart';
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
    try {
      final file = await _recipePhotoFixture(directory);
      final recognized = await recognizeRecipePhoto(file.path);
      expect(recognized.toLowerCase(), contains('garden tomato rice'));
      expect(recognized.toLowerCase(), contains('cook for 5 minutes'));
    } finally {
      await directory.delete(recursive: true);
    }
  });

  testWidgets('iOS photo capture saves recognized fields and keeps the image', (
    tester,
  ) async {
    final directory = await Directory.systemTemp.createTemp('tarataram-photo-');
    addTearDown(() => directory.delete(recursive: true));
    final file = await _recipePhotoFixture(directory);
    final store = await CookbookStore.open();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const pickerChannel =
        'dev.flutter.pigeon.image_picker_ios.ImagePickerApi.pickImage';
    // Return the fixture at the Photos picker boundary and run real Vision OCR.
    messenger.setMockMessageHandler(
      pickerChannel,
      (_) async => const StandardMessageCodec().encodeMessage([file.path]),
    );
    addTearDown(() => messenger.setMockMessageHandler(pickerChannel, null));

    await tester.pumpWidget(TarataramApp(store: store));
    await tester.pumpAndSettle();
    for (final label in ['Add recipe', 'Photo', 'Choose photo']) {
      await _tap(tester, label);
    }
    expect(find.text('Photo attached'), findsOneWidget);
    await _tap(tester, 'Review draft');
    expect(find.text('Garden Tomato Rice'), findsOneWidget);
    expect(find.text('rice'), findsWidgets);
    expect(find.text('Cook for 5 minutes.'), findsOneWidget);
    await _tap(tester, 'Save recipe');
    await _tap(tester, 'View recipe photo');
    expect(find.byType(Image), findsOneWidget);

    final reopened = await CookbookStore.open();
    final recipe = reopened.recipes.lastWhere(
      (recipe) => recipe.name == 'Garden Tomato Rice',
    );
    expect(recipe.servings, 3);
    expect(recipe.ingredients.first.amount, 2);
    expect(recipe.steps.last.seconds, 300);
    expect(recipe.photo?.readBytes(), await file.readAsBytes());
  }, skip: !Platform.isIOS);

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

Future<File> _recipePhotoFixture(Directory directory) async {
  final picture = ui.PictureRecorder();
  final canvas = ui.Canvas(picture);
  canvas.drawColor(const Color(0xffffffff), ui.BlendMode.src);
  final text = TextPainter(
    text: const TextSpan(
      text: 'Garden Tomato Rice\nServings: 3\nIngredients:\n2 cups of rice\n3 tomatoes\nSteps:\n1. Chop the tomatoes.\n2. Cook for 5 minutes.',
      style: TextStyle(color: Color(0xff000000), fontSize: 44, height: 1.5),
    ),
    textDirection: ui.TextDirection.ltr,
  )..layout(maxWidth: 900);
  text.paint(canvas, const Offset(40, 35));
  text.dispose();
  final recording = picture.endRecording();
  final rendered = await recording.toImage(1000, 620);
  recording.dispose();
  final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
  rendered.dispose();
  return File('${directory.path}/recipe.png')
      .writeAsBytes(bytes!.buffer.asUint8List());
}

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}
