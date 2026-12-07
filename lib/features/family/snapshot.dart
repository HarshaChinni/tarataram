import 'dart:convert';
import 'dart:typed_data';

import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';

const snapshotMimeType = 'application/vnd.tarataram.snapshot';
const maxSnapshotBytes = 24 * 1024 * 1024;

class SnapshotRecipe {
  const SnapshotRecipe(
    this.recipe, {
    this.sessions = const [],
    this.activity = const [],
  });

  final Recipe recipe;
  final List<CookSession> sessions;
  final List<RecipeActivity> activity;

  Json toJson({bool includePhoto = true}) => {
    'recipe': recipe.toJson(includePhoto: includePhoto),
    if (sessions.isNotEmpty)
      'reflections': sessions.map((item) => item.toJson()).toList(),
    if (activity.isNotEmpty)
      'activity': activity.map((item) => item.toJson()).toList(),
  };
}

Uint8List encodeSnapshot(
  CookbookStore store,
  Iterable<Recipe> recipes, {
  bool includeNames = false,
  bool includeMemories = false,
  bool includeHistory = false,
}) {
  final entries = recipes.map((recipe) {
    final sections = recipe.copyWith(
      lovedBy: includeNames ? recipe.lovedBy : const [],
      memories: includeMemories ? recipe.memories : const [],
    );
    return SnapshotRecipe(
      sections,
      sessions: includeHistory
          ? store
                .sessionsFor(recipe.id)
                .map(
                  (session) => CookSession(
                    id: session.id,
                    recipeId: session.recipeId,
                    cookedAt: session.cookedAt,
                    cookName: includeNames ? session.cookName : null,
                    rating: session.rating,
                    mood: session.mood,
                    note: session.note,
                    reminders: session.reminders,
                  ),
                )
                .toList()
          : const [],
      activity: includeHistory
          ? store
                .activityFor(recipe.id)
                .map(
                  (entry) => RecipeActivity(
                    recipeId: entry.recipeId,
                    action: entry.action,
                    at: entry.at,
                    cookName: includeNames ? entry.cookName : null,
                  ),
                )
                .toList()
          : const [],
    );
  }).toList();
  final bytes = Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'format': 'tarataram',
        'version': 1,
        'recipes': entries
            .map((entry) => entry.toJson(includePhoto: includeMemories))
            .toList(),
      }),
    ),
  );
  if (bytes.lengthInBytes > maxSnapshotBytes) {
    throw const FormatException('Snapshot exceeds the size limit.');
  }
  return bytes;
}

List<SnapshotRecipe> decodeSnapshot(Uint8List bytes) {
  const invalid = FormatException('Invalid or unsupported tarataram snapshot.');
  if (bytes.isEmpty || bytes.lengthInBytes > maxSnapshotBytes) throw invalid;
  final Object? document = jsonDecode(utf8.decode(bytes));
  if (document is! Json ||
      document['format'] != 'tarataram' ||
      document['version'] != 1 ||
      document['recipes'] is! List) {
    throw invalid;
  }
  final rows = document['recipes'] as List;
  if (rows.isEmpty || rows.length > 1000) throw invalid;
  final seen = <String>{};
  try {
    return rows.map((row) {
      final entry = row as Json;
      final recipe = Recipe.fromJson(entry['recipe'] as Json);
      final sessions = (entry['reflections'] as List? ?? []).map((item) {
        final session = CookSession.fromJson(item as Json);
        if (session.recipeId != recipe.id ||
            (session.rating != null &&
                (session.rating! < 1 || session.rating! > 5)) ||
            session.reminders.length > 4) {
          throw invalid;
        }
        return session;
      }).toList();
      final activity = (entry['activity'] as List? ?? []).map((item) {
        final record = RecipeActivity.fromJson(item as Json);
        if (record.recipeId != recipe.id ||
            !const {
              'created',
              'edited',
              'cooked',
              'imported',
            }.contains(record.action)) {
          throw invalid;
        }
        return record;
      }).toList();
      if (!seen.add(recipe.id)) throw invalid;
      for (final item in recipe.memories) {
        if (!item.mimeType.startsWith('audio/') ||
            base64Decode(item.data).isEmpty) {
          throw invalid;
        }
      }
      return SnapshotRecipe(recipe, sessions: sessions, activity: activity);
    }).toList();
  } on TypeError {
    throw invalid;
  } on ArgumentError {
    throw invalid;
  }
}
