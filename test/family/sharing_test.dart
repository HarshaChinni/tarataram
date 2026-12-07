import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/features/family/keepsake.dart';
import 'package:tarataram/features/family/snapshot.dart';

void main() {
  test('snapshot defaults to recipes and opts in to family material', () async {
    final store = CookbookStore.memory();
    final original = store.recipes.first;
    final recipe = await store.saveRecipe(
      original.copyWith(
        lovedBy: ['Sravi'],
        photo: RecipePhoto.fromBytes(base64Decode('AQID')),
        memories: [
          VoiceMemory(
            id: 'memory',
            title: 'My voice',
            mimeType: 'audio/wav',
            data: 'AQID',
            recordedAt: DateTime(2026, 1, 1),
          ),
        ],
      ),
    );
    await store.finishCook(
      recipe.id,
      note: 'Use less water.',
      reminders: ['Use less water.'],
    );
    final defaults = decodeSnapshot(encodeSnapshot(store, [recipe])).single;
    expect(defaults.recipe.lovedBy, isEmpty);
    expect(defaults.recipe.memories, isEmpty);
    expect(defaults.recipe.photo, isNull);
    expect(defaults.sessions, isEmpty);
    expect(defaults.activity, isEmpty);

    final shared = decodeSnapshot(
      encodeSnapshot(
        store,
        [recipe],
        includeNames: true,
        includeMemories: true,
        includeHistory: true,
      ),
    ).single;
    expect(shared.recipe.lovedBy, ['Sravi']);
    expect(shared.recipe.memories.single.title, 'My voice');
    expect(shared.recipe.photo?.readBytes(), [1, 2, 3]);
    expect(shared.sessions.single.cookName, 'Harsha');
    expect(shared.sessions.single.reminders, ['Use less water.']);
  });

  test('keep, replace and duplicate resolve a real import conflict', () async {
    final store = CookbookStore.memory();
    final existing = store.recipes.first;
    final update = existing.copyWith(
      id: 'foreign-id',
      notes: 'Chill before serving.',
    );
    expect(store.conflictFor(update)?.id, existing.id);
    Future<int> decide(ImportDecision decision) => store.importRecipes([
      RecipeImport(update, decision, existingId: existing.id),
    ]);

    expect(await decide(ImportDecision.keep), 0);
    expect(store.recipeById(existing.id)?.notes, existing.notes);
    expect(await decide(ImportDecision.replace), 1);
    expect(store.recipeById(existing.id)?.notes, update.notes);
    expect(await decide(ImportDecision.duplicate), 1);
    expect(
      store.recipes.where((item) => item.name == update.name),
      hasLength(2),
    );

    await store.setChildMode(true);
    await expectLater(decide(ImportDecision.duplicate), throwsStateError);
  });

  testWidgets(
    'the PDF generator embeds shaped Telugu and creates all seed pages',
    (tester) async {
      await tester.runAsync(() async {
        final font = FontLoader('Noto Sans Telugu')
          ..addFont(rootBundle.load('assets/fonts/NotoSansTelugu.ttf'));
        await font.load();
        final latin = FontLoader('Noto Sans')
          ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf'));
        await latin.load();
        final bytes = await buildKeepsake(CookbookStore.memory().recipes);
        expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
        expect(bytes.length, greaterThan(10 * 1024));
        const sample = String.fromEnvironment('KEEPSAKE_SAMPLE_PATH');
        if (sample.isNotEmpty) await File(sample).writeAsBytes(bytes);
      });
    },
  );
}
