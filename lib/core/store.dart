import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'ids.dart';
import 'models.dart';
import 'persistence.dart';
import 'seeds.dart';

enum ImportDecision { keep, replace, duplicate }

class RecipeImport {
  const RecipeImport(
    this.recipe,
    this.decision, {
    this.existingId,
    this.sessions = const [],
    this.activity = const [],
  });

  final Recipe recipe;
  final ImportDecision decision;
  final String? existingId;
  final List<CookSession> sessions;
  final List<RecipeActivity> activity;
}

class _Vault {
  _Vault({
    required this.recipes,
    required this.family,
    required this.meals,
    required this.sessions,
    required this.activities,
    this.activeCookId,
    this.childMode = false,
    this.locale = 'en',
  });

  factory _Vault.initial() => _Vault(
    recipes: seedRecipes.toList(),
    family: [
      const FamilyMember(id: 'harsha', name: 'Harsha'),
      const FamilyMember(id: 'sravi', name: 'Sravi'),
    ],
    activeCookId: 'harsha',
    meals: [],
    sessions: [],
    activities: [],
  );

  factory _Vault.fromJson(Json json) {
    if (json['version'] != 1) {
      throw const FormatException('Unknown vault version');
    }
    List<T> rows<T>(String key, T Function(Json) read) =>
        (json[key] as List? ?? const [])
            .map((row) => read(row as Json))
            .toList();
    return _Vault(
      recipes: rows('recipes', Recipe.fromJson),
      family: rows('family', FamilyMember.fromJson),
      meals: rows('meals', MealPlanEntry.fromJson),
      sessions: rows('sessions', CookSession.fromJson),
      activities: rows('activities', RecipeActivity.fromJson),
      activeCookId: json['activeCookId'] as String?,
      childMode: json['childMode'] as bool? ?? false,
      locale: json['locale'] == 'te' ? 'te' : 'en',
    );
  }

  final List<Recipe> recipes;
  final List<FamilyMember> family;
  final List<MealPlanEntry> meals;
  final List<CookSession> sessions;
  final List<RecipeActivity> activities;
  String? activeCookId;
  bool childMode;
  String locale;

  FamilyMember? get activeCook =>
      family.where((member) => member.id == activeCookId).firstOrNull;

  _Vault copy() => _Vault(
    recipes: recipes.toList(),
    family: family.toList(),
    meals: meals.toList(),
    sessions: sessions.toList(),
    activities: activities.toList(),
    activeCookId: activeCookId,
    childMode: childMode,
    locale: locale,
  );

  Json toJson() => {
    'version': 1,
    'recipes': recipes.map((value) => value.toJson()).toList(),
    'family': family.map((value) => value.toJson()).toList(),
    'meals': meals.map((value) => value.toJson()).toList(),
    'sessions': sessions.map((value) => value.toJson()).toList(),
    'activities': activities.map((value) => value.toJson()).toList(),
    'activeCookId': activeCookId,
    'childMode': childMode,
    'locale': locale,
  };
}

class CookbookStore extends ChangeNotifier {
  CookbookStore._(this._vault, this._persist);

  factory CookbookStore.memory() => CookbookStore._(_Vault.initial(), null);

  static Future<CookbookStore> open() async {
    final stored = await readVault();
    final vault = stored == null
        ? _Vault.initial()
        : _Vault.fromJson(jsonDecode(stored) as Json);
    if (stored == null) await writeVault(jsonEncode(vault.toJson()));
    return CookbookStore._(vault, writeVault);
  }

  _Vault _vault;
  final Future<void> Function(String)? _persist;
  Future<void> _pending = Future.value();
  bool _disposed = false;

  List<Recipe> get recipes => List.unmodifiable(_vault.recipes);
  List<FamilyMember> get family => List.unmodifiable(_vault.family);
  List<MealPlanEntry> get meals => List.unmodifiable(_vault.meals);
  FamilyMember? get activeCook => _vault.activeCook;
  bool get childMode => _vault.childMode;
  String get locale => _vault.locale;

  Recipe? recipeById(String id) => _findRecipe(_vault, id);
  List<CookSession> sessionsFor(String id) =>
      _vault.sessions.where((item) => item.recipeId == id).toList()
        ..sort((a, b) => b.cookedAt.compareTo(a.cookedAt));
  List<RecipeActivity> activityFor(String id) =>
      _vault.activities.where((item) => item.recipeId == id).toList()
        ..sort((a, b) => b.at.compareTo(a.at));
  List<String> remindersFor(String id) =>
      sessionsFor(id)
          .where((session) => session.reminders.isNotEmpty)
          .firstOrNull
          ?.reminders ??
      const [];

  static Recipe? _findRecipe(_Vault vault, String id) =>
      vault.recipes.where((recipe) => recipe.id == id).firstOrNull;

  Future<T> _change<T>(T Function(_Vault) operation, {bool adultOnly = true}) {
    final result = _pending.then((_) async {
      if (adultOnly && _vault.childMode) {
        throw StateError('The family cookbook is in read-only mode.');
      }
      final next = _vault.copy();
      final value = operation(next);
      final persist = _persist;
      if (persist != null) await persist(jsonEncode(next.toJson()));
      _vault = next;
      if (!_disposed) notifyListeners();
      return value;
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  static String _fingerprint(Recipe recipe) =>
      jsonEncode(recipe.toJson()..remove('id'));

  static void _log(_Vault vault, String recipeId, String action) {
    vault.activities.add(
      RecipeActivity(
        recipeId: recipeId,
        action: action,
        cookName: vault.activeCook?.name,
        at: DateTime.now(),
      ),
    );
  }

  static void _validateRecipe(Recipe recipe) {
    if (recipe.id.trim().isEmpty ||
        (recipe.name.trim().isEmpty && recipe.teluguName.trim().isEmpty) ||
        recipe.servings < 1 ||
        recipe.ingredients.isEmpty ||
        recipe.steps.isEmpty ||
        recipe.ingredients.any(
          (item) => item.name.trim().isEmpty && item.teluguName.trim().isEmpty,
        ) ||
        recipe.ingredients.any(
          (item) =>
              item.amount != null &&
              (!item.amount!.isFinite || item.amount! < 0),
        ) ||
        recipe.steps.any(
          (item) => item.text.trim().isEmpty && item.teluguText.trim().isEmpty,
        ) ||
        recipe.steps.any(
          (item) => (item.seconds ?? 1) < 1 || (item.whistles ?? 1) < 1,
        )) {
      throw const FormatException(
        'Enter a recipe name, serving count, ingredients and steps.',
      );
    }
  }

  Future<Recipe> saveRecipe(Recipe recipe) => _change((vault) {
    _validateRecipe(recipe);
    final fingerprint = _fingerprint(recipe);
    final previous = _findRecipe(vault, recipe.id);
    if (previous == null) {
      final matching = vault.recipes
          .where((item) => _fingerprint(item) == fingerprint)
          .firstOrNull;
      if (matching != null) return matching;
    } else if (_fingerprint(previous) == fingerprint) {
      return previous;
    }
    final saved = recipe.copyWith();
    final index = vault.recipes.indexWhere((item) => item.id == saved.id);
    if (index == -1) {
      vault.recipes.add(saved);
    } else {
      vault.recipes[index] = saved;
    }
    _log(vault, saved.id, index == -1 ? 'created' : 'edited');
    return saved;
  });

  Future<void> deleteRecipe(String id) => _change((vault) {
    vault.recipes.removeWhere((recipe) => recipe.id == id);
    vault.meals.removeWhere((meal) => meal.recipeId == id);
    vault.sessions.removeWhere((session) => session.recipeId == id);
    vault.activities.removeWhere((activity) => activity.recipeId == id);
  });

  Future<void> finishCook(
    String recipeId, {
    int? rating,
    Mood? mood,
    String note = '',
    List<String> reminders = const [],
  }) => _change((vault) {
    if (_findRecipe(vault, recipeId) == null) {
      throw StateError('Recipe missing.');
    }
    if (rating != null || mood != null || note.trim().isNotEmpty) {
      _writeReflection(
        vault,
        recipeId,
        rating: rating,
        mood: mood,
        note: note,
        reminders: reminders,
      );
    }
    _log(vault, recipeId, 'cooked');
  });

  /// Adds or updates an entry in the recipe’s reflection history.
  Future<void> saveReflection(
    String recipeId, {
    String? sessionId,
    int? rating,
    Mood? mood,
    String note = '',
    List<String> reminders = const [],
  }) => _change((vault) {
    if (_findRecipe(vault, recipeId) == null) {
      throw StateError('Recipe missing.');
    }
    _writeReflection(
      vault,
      recipeId,
      sessionId: sessionId,
      rating: rating,
      mood: mood,
      note: note,
      reminders: reminders,
    );
  });

  static void _writeReflection(
    _Vault vault,
    String recipeId, {
    String? sessionId,
    required int? rating,
    required Mood? mood,
    required String note,
    required List<String> reminders,
  }) {
    if (rating != null && (rating < 1 || rating > 5)) {
      throw RangeError.range(rating, 1, 5, 'rating');
    }
    final text = note.trim();
    if (rating == null && mood == null && text.isEmpty) {
      throw const FormatException('Enter a reflection.');
    }
    final index = sessionId == null
        ? -1
        : vault.sessions.indexWhere(
            (item) => item.recipeId == recipeId && item.id == sessionId,
          );
    if (sessionId != null && index == -1) {
      throw StateError('Reflection missing.');
    }
    final previous = index == -1 ? null : vault.sessions[index];
    final session = CookSession(
      id: previous?.id ?? newId(),
      recipeId: recipeId,
      cookName: previous == null ? vault.activeCook?.name : previous.cookName,
      cookedAt: previous?.cookedAt ?? DateTime.now(),
      rating: rating,
      mood: mood,
      note: text,
      reminders: text.isEmpty
          ? const []
          : List.unmodifiable(
              reminders
                  .map((line) => line.trim())
                  .where((line) => line.isNotEmpty)
                  .toSet()
                  .take(4),
            ),
    );
    if (previous == null) {
      vault.sessions.add(session);
    } else {
      vault.sessions[index] = session;
    }
  }

  Future<void> scheduleMeal(String recipeId, DateTime day, MealSlot slot) =>
      _change((vault) {
        if (_findRecipe(vault, recipeId) == null) {
          throw StateError('Recipe missing.');
        }
        final date = calendarDay(day);
        if (vault.meals.any(
          (entry) =>
              entry.day == date &&
              entry.slot == slot &&
              entry.recipeId == recipeId,
        )) {
          return;
        }
        vault.meals.add(
          MealPlanEntry(id: newId(), recipeId: recipeId, day: date, slot: slot),
        );
      });

  Future<void> moveMeal(String id, DateTime day, MealSlot slot) =>
      _change((vault) {
        final index = vault.meals.indexWhere((entry) => entry.id == id);
        if (index == -1) return;
        final old = vault.meals[index];
        final date = calendarDay(day);
        if (vault.meals.any(
          (entry) =>
              entry.id != id &&
              entry.day == date &&
              entry.slot == slot &&
              entry.recipeId == old.recipeId,
        )) {
          vault.meals.removeAt(index);
          return;
        }
        vault.meals[index] = MealPlanEntry(
          id: id,
          recipeId: old.recipeId,
          day: date,
          slot: slot,
        );
      });

  Future<void> removeMeal(String id) =>
      _change((vault) => vault.meals.removeWhere((entry) => entry.id == id));

  Future<void> setLocale(String code) => _change(
    (vault) => vault.locale = code == 'te' ? 'te' : 'en',
    adultOnly: false,
  );

  Future<void> setChildMode(bool enabled) =>
      _change((vault) => vault.childMode = enabled, adultOnly: false);

  Future<void> selectCook(String? id) => _change((vault) {
    if (id != null && !vault.family.any((member) => member.id == id)) {
      throw StateError('Unknown family member.');
    }
    vault.activeCookId = id;
  });

  Future<void> saveFamilyMember(String name, {String? id}) => _change((vault) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const FormatException('Enter a name.');
    final index = vault.family.indexWhere((member) => member.id == id);
    if (vault.family.any(
      (member) =>
          member.id != id && member.name.toLowerCase() == trimmed.toLowerCase(),
    )) {
      throw const FormatException('This name is already in the family.');
    }
    final member = FamilyMember(id: id ?? newId(), name: trimmed);
    if (index == -1) {
      vault.family.add(member);
    } else {
      final old = vault.family[index];
      vault.family[index] = member;
      for (var i = 0; i < vault.recipes.length; i++) {
        final recipe = vault.recipes[i];
        if (recipe.lovedBy.contains(old.name)) {
          vault.recipes[i] = recipe.copyWith(
            lovedBy: recipe.lovedBy
                .map((value) => value == old.name ? trimmed : value)
                .toSet()
                .toList(),
          );
        }
      }
    }
  });

  Future<void> removeFamilyMember(String id) => _change((vault) {
    vault.family.removeWhere((member) => member.id == id);
    if (vault.activeCookId == id) vault.activeCookId = null;
  });

  Recipe? conflictFor(Recipe incoming) {
    String key(String value) =>
        value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return recipeById(incoming.id) ??
        recipes
            .where(
              (recipe) =>
                  incoming.name.trim().isNotEmpty &&
                      key(recipe.name) == key(incoming.name) ||
                  incoming.teluguName.trim().isNotEmpty &&
                      key(recipe.teluguName) == key(incoming.teluguName),
            )
            .firstOrNull;
  }

  Future<int> importRecipes(List<RecipeImport> choices) => _change((vault) {
    var imported = 0;
    for (final choice in choices) {
      final recipe = choice.recipe;
      _validateRecipe(recipe);
      final index = vault.recipes.indexWhere(
        (item) => item.id == (choice.existingId ?? recipe.id),
      );
      if (choice.existingId != null && index == -1) {
        throw StateError('A recipe changed during import.');
      }
      if (index != -1 && choice.decision == ImportDecision.keep) continue;
      final String id;
      if (index != -1 && choice.decision == ImportDecision.replace) {
        id = vault.recipes[index].id;
        vault.recipes[index] = recipe.copyWith(id: id);
      } else {
        id =
            _findRecipe(vault, recipe.id) == null &&
                choice.decision != ImportDecision.duplicate
            ? recipe.id
            : newId();
        vault.recipes.add(recipe.copyWith(id: id));
      }
      final existingSessions = vault.sessions
          .where((item) => item.recipeId == id)
          .map((item) => item.id)
          .toSet();
      for (final session in choice.sessions.reversed) {
        if (!existingSessions.add(session.id)) continue;
        vault.sessions.add(
          CookSession(
            id: session.id,
            recipeId: id,
            cookedAt: session.cookedAt,
            cookName: session.cookName,
            rating: session.rating,
            mood: session.mood,
            note: session.note,
            reminders: List.unmodifiable(session.reminders),
          ),
        );
      }
      final existingActivities = vault.activities
          .where((item) => item.recipeId == id)
          .map((item) => (item.action, item.cookName, item.at))
          .toSet();
      for (final activity in choice.activity.reversed) {
        if (!existingActivities.add((
          activity.action,
          activity.cookName,
          activity.at,
        ))) {
          continue;
        }
        vault.activities.add(
          RecipeActivity(
            recipeId: id,
            action: activity.action,
            at: activity.at,
            cookName: activity.cookName,
          ),
        );
      }
      _log(vault, id, 'imported');
      imported++;
    }
    return imported;
  });

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
