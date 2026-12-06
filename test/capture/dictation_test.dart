import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/features/capture/dictation.dart';

void main() {
  const channel = MethodChannel('com.tarataram/offline_dictation');
  const codec = StandardMethodCodec();
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  testWidgets('dictation replaces a selection and preserves other words', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(channel, null);
    });

    final controller = TextEditingController(text: 'salt and pepper to taste');
    addTearDown(controller.dispose);
    controller.selection = const TextSelection(baseOffset: 9, extentOffset: 15);
    int? id;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'start') id = call.arguments['id'] as int;
      return null;
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DictationButton(controller: controller)),
      ),
    );
    await tester.tap(find.byTooltip('Dictate'));
    await tester.pump();
    expect(id, isNotNull);

    Future<void> speech(String text, {bool done = false}) async {
      await messenger.handlePlatformMessage(
        channel.name,
        codec.encodeMethodCall(
          MethodCall('speech', {'id': id, 'text': text, 'done': done}),
        ),
        (_) {},
      );
      await tester.pump();
    }

    await speech('chili');
    expect(controller.text, 'salt and chili to taste');
    await speech('chili powder', done: true);
    expect(controller.text, 'salt and chili powder to taste');
    expect(find.byTooltip('Dictate'), findsOneWidget);
  });

  testWidgets('a manual edit ends the active transcript without losing text', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(channel, null);
    });
    final controller = TextEditingController(text: 'rice');
    addTearDown(controller.dispose);
    int? id;
    var cancelled = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'start') id = call.arguments['id'] as int;
      if (call.method == 'cancel') cancelled = true;
      return null;
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DictationButton(controller: controller)),
      ),
    );
    await tester.tap(find.byTooltip('Dictate'));
    await tester.pump();
    controller.text = 'rice and water';
    await messenger.handlePlatformMessage(
      channel.name,
      codec.encodeMethodCall(
        MethodCall('speech', {'id': id, 'text': 'pepper', 'done': false}),
      ),
      (_) {},
    );
    await tester.pump();

    expect(cancelled, isTrue);
    expect(controller.text, 'rice and water');
    expect(find.byTooltip('Dictate'), findsOneWidget);
  });
}
