import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a title can be entered and recorded audio saved and played', (
    tester,
  ) async {
    final store = CookbookStore.memory();
    await tester.pumpWidget(TarataramApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('recipe-seed-rice')));
    await tester.pumpAndSettle();
    final record = find.text('Record');
    await tester.ensureVisible(record);
    await tester.tap(record);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Family story');
    expect(find.text('Family story'), findsOneWidget);
    await tester.tap(find.text('Start recording'));
    await tester.pump(const Duration(milliseconds: 300));
    await Future<void>.delayed(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('Stop'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Recording ready to save.'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final memory = store.recipeById('seed-rice')!.memories.single;
    expect(memory.title, 'Family story');
    final bytes = base64Decode(memory.data);
    expect(ascii.decode(bytes.take(4).toList()), 'RIFF');
    expect(bytes.length, greaterThan(3244));
    await tester.ensureVisible(find.byTooltip('Play'));
    await tester.tap(find.byTooltip('Play'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byTooltip('Pause'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }, skip: !Platform.isAndroid);
}
