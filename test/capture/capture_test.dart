// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/features/capture/capture.dart';

void main() {
  const sourceKey = Key('capture-text');
  const urlKey = Key('capture-url');

  testWidgets(
    'samples are explicit and entered text survives a failed import',
    (tester) async {
      final drafts = <Recipe>[];
      await tester.pumpWidget(
        MaterialApp(
          home: CapturePage(
            onDraft: (draft) async {
              drafts.add(draft);
              return null;
            },
          ),
        ),
      );

      final source = find.byKey(sourceKey);
      final initial = tester.widget<TextField>(source).controller!;
      expect(initial.text, isEmpty);
      await tester.enterText(source, 'Family rice');
      await tester.tap(find.text('Load sample'));
      await tester.pumpAndSettle();
      expect(find.text('Replace the entered text?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(initial.text, 'Family rice');

      await tester.tap(find.text('Web link'));
      await tester.pumpAndSettle();
      final url = find.byKey(urlKey);
      await tester.enterText(url, 'https://localhost');
      await tester.pump();
      await tester.tap(find.text('Import and review'));
      await tester.pumpAndSettle();
      expect(find.textContaining('local or private network'), findsOneWidget);
      expect(
        tester.widget<TextField>(url).controller!.text,
        'https://localhost',
      );
      expect(drafts, isEmpty);

      await tester.tap(find.text('Type or paste'));
      await tester.pumpAndSettle();
      expect(initial.text, 'Family rice');
      await tester.tap(find.text('Review draft'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('ingredients, steps'), findsOneWidget);
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      expect(drafts.single.name, 'Family rice');
    },
  );

  testWidgets('an unchanged draft uses the same ID when reopened', (
    tester,
  ) async {
    final drafts = <Recipe>[];
    await tester.pumpWidget(
      MaterialApp(
        home: CapturePage(
          onDraft: (draft) async {
            drafts.add(draft);
            return null;
          },
        ),
      ),
    );
    await tester.tap(find.text('Load sample'));
    await tester.pumpAndSettle();
    for (var attempt = 0; attempt < 2; attempt++) {
      await tester.tap(find.text('Review draft'));
      await tester.pumpAndSettle();
    }
    expect(drafts, hasLength(2));
    expect(drafts.first.id, isNotEmpty);
    expect(drafts.first.id, drafts.last.id);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byKey(sourceKey)).controller!.text,
      isEmpty,
    );
  });
}
