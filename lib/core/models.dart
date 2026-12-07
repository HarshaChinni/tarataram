import 'dart:convert';
import 'dart:typed_data';

enum IngredientRole { tempering, masalaBase, main, finish, garnish }

enum MealSlot { breakfast, lunch, dinner, snack }

enum Mood { makeAgain, tweakFirst, skip }

typedef Json = Map<String, dynamic>;

String _string(Json json, String key) => json[key] as String? ?? '';
List<String> _strings(Json json, String key) =>
    (json[key] as List? ?? const []).cast<String>().toList();
List<T> _items<T>(Json json, String key, T Function(Json) decode) =>
    (json[key] as List? ?? const []).map((row) => decode(row as Json)).toList();

class Ingredient {
  const Ingredient({
    required this.name,
    this.teluguName = '',
    this.amount,
    this.unit = '',
    this.role = IngredientRole.main,
  });

  factory Ingredient.fromJson(Json json) => Ingredient(
    name: json['name'] as String,
    teluguName: _string(json, 'teluguName'),
    amount: (json['amount'] as num?)?.toDouble(),
    unit: _string(json, 'unit'),
    role: IngredientRole.values.byName(json['role'] as String? ?? 'main'),
  );

  final String name;
  final String teluguName;
  final double? amount;
  final String unit;
  final IngredientRole role;

  Json toJson() => {
    'name': name,
    'teluguName': teluguName,
    'amount': amount,
    'unit': unit,
    'role': role.name,
  };
}

class RecipeStep {
  const RecipeStep({
    required this.text,
    this.teluguText = '',
    this.vessel = '',
    this.seconds,
    this.whistles,
  });

  factory RecipeStep.fromJson(Json json) => RecipeStep(
    text: json['text'] as String,
    teluguText: _string(json, 'teluguText'),
    vessel: _string(json, 'vessel'),
    seconds: json['seconds'] as int?,
    whistles: json['whistles'] as int?,
  );

  final String text;
  final String teluguText;
  final String vessel;
  final int? seconds;
  final int? whistles;

  Json toJson() => {
    'text': text,
    'teluguText': teluguText,
    'vessel': vessel,
    'seconds': seconds,
    'whistles': whistles,
  };
}

class VoiceMemory {
  const VoiceMemory({
    required this.id,
    required this.title,
    required this.data,
    required this.mimeType,
    required this.recordedAt,
  });

  factory VoiceMemory.fromJson(Json json) => VoiceMemory(
    id: json['id'] as String,
    title: json['title'] as String,
    data: json['data'] as String,
    mimeType: json['mimeType'] as String,
    recordedAt: DateTime.parse(json['recordedAt'] as String),
  );

  final String id;
  final String title;
  final String data;
  final String mimeType;
  final DateTime recordedAt;

  Json toJson() => {
    'id': id,
    'title': title,
    'data': data,
    'mimeType': mimeType,
    'recordedAt': recordedAt.toIso8601String(),
  };
}

class RecipePhoto {
  RecipePhoto.fromBytes(Uint8List bytes) : data = base64Encode(bytes) {
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw const FormatException('Invalid recipe photo size.');
    }
  }

  RecipePhoto.fromJson(Json json) : data = json['data'] as String {
    if (data.isEmpty || data.length > ((maxBytes + 2) ~/ 3) * 4) {
      throw const FormatException('Invalid recipe photo size.');
    }
    if (base64Decode(data).length > maxBytes) {
      throw const FormatException('Invalid recipe photo size.');
    }
  }

  static const maxBytes = 4 * 1024 * 1024;

  final String data;
  Uint8List readBytes() => base64Decode(data);

  Json toJson() => {'data': data};
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    this.teluguName = '',
    this.category = '',
    this.servings = 4,
    this.tags = const [],
    this.story = '',
    this.notes = '',
    this.lovedBy = const [],
    this.ingredients = const [],
    this.steps = const [],
    this.memories = const [],
    this.photo,
  });

  factory Recipe.fromJson(Json json) => Recipe(
    id: json['id'] as String,
    name: json['name'] as String,
    teluguName: _string(json, 'teluguName'),
    category: _string(json, 'category'),
    servings: json['servings'] as int? ?? 4,
    tags: List.unmodifiable(_strings(json, 'tags')),
    story: _string(json, 'story'),
    notes: _string(json, 'notes'),
    lovedBy: List.unmodifiable(_strings(json, 'lovedBy')),
    ingredients: List.unmodifiable(
      _items(json, 'ingredients', Ingredient.fromJson),
    ),
    steps: List.unmodifiable(_items(json, 'steps', RecipeStep.fromJson)),
    memories: List.unmodifiable(_items(json, 'memories', VoiceMemory.fromJson)),
    photo: switch (json['photo']) {
      null => null,
      final Json value => RecipePhoto.fromJson(value),
      _ => throw const FormatException('Invalid recipe photo.'),
    },
  );

  final String id;
  final String name;
  final String teluguName;
  final String category;
  final int servings;
  final List<String> tags;
  final String story;
  final String notes;
  final List<String> lovedBy;
  final List<Ingredient> ingredients;
  final List<RecipeStep> steps;
  final List<VoiceMemory> memories;
  final RecipePhoto? photo;

  Recipe copyWith({
    String? id,
    String? name,
    String? teluguName,
    String? category,
    int? servings,
    List<String>? tags,
    String? story,
    String? notes,
    List<String>? lovedBy,
    List<Ingredient>? ingredients,
    List<RecipeStep>? steps,
    List<VoiceMemory>? memories,
    RecipePhoto? photo,
  }) => Recipe(
    id: id ?? this.id,
    name: name ?? this.name,
    teluguName: teluguName ?? this.teluguName,
    category: category ?? this.category,
    servings: servings ?? this.servings,
    tags: List.unmodifiable(tags ?? this.tags),
    story: story ?? this.story,
    notes: notes ?? this.notes,
    lovedBy: List.unmodifiable(lovedBy ?? this.lovedBy),
    ingredients: List.unmodifiable(ingredients ?? this.ingredients),
    steps: List.unmodifiable(steps ?? this.steps),
    memories: List.unmodifiable(memories ?? this.memories),
    photo: photo ?? this.photo,
  );

  Json toJson({bool includePhoto = true}) => {
    'id': id,
    'name': name,
    'teluguName': teluguName,
    'category': category,
    'servings': servings,
    'tags': tags,
    'story': story,
    'notes': notes,
    'lovedBy': lovedBy,
    'ingredients': ingredients.map((item) => item.toJson()).toList(),
    'steps': steps.map((item) => item.toJson()).toList(),
    'memories': memories.map((item) => item.toJson()).toList(),
    if (includePhoto && photo != null) 'photo': photo!.toJson(),
  };
}

class FamilyMember {
  const FamilyMember({required this.id, required this.name});

  factory FamilyMember.fromJson(Json json) =>
      FamilyMember(id: json['id'] as String, name: json['name'] as String);

  final String id;
  final String name;

  Json toJson() => {'id': id, 'name': name};
}

DateTime calendarDay(DateTime day) => DateTime(day.year, day.month, day.day);

class MealPlanEntry {
  const MealPlanEntry({
    required this.id,
    required this.recipeId,
    required this.day,
    required this.slot,
  });

  factory MealPlanEntry.fromJson(Json json) => MealPlanEntry(
    id: json['id'] as String,
    recipeId: json['recipeId'] as String,
    day: calendarDay(DateTime.parse(json['day'] as String)),
    slot: MealSlot.values.byName(json['slot'] as String),
  );

  final String id;
  final String recipeId;
  final DateTime day;
  final MealSlot slot;

  Json toJson() => {
    'id': id,
    'recipeId': recipeId,
    'day': calendarDay(day).toIso8601String().split('T').first,
    'slot': slot.name,
  };
}

class CookSession {
  const CookSession({
    required this.id,
    required this.recipeId,
    this.cookName,
    required this.cookedAt,
    this.rating,
    this.mood,
    this.note = '',
    this.reminders = const [],
  });

  factory CookSession.fromJson(Json json) => CookSession(
    id: json['id'] as String,
    recipeId: json['recipeId'] as String,
    cookName: json['cookName'] as String?,
    cookedAt: DateTime.parse(json['cookedAt'] as String),
    rating: json['rating'] as int?,
    mood: json['mood'] == null
        ? null
        : Mood.values.byName(json['mood'] as String),
    note: _string(json, 'note'),
    reminders: List.unmodifiable(_strings(json, 'reminders')),
  );

  final String id;
  final String recipeId;
  final String? cookName;
  final DateTime cookedAt;
  final int? rating;
  final Mood? mood;
  final String note;
  final List<String> reminders;

  Json toJson() => {
    'id': id,
    'recipeId': recipeId,
    'cookName': cookName,
    'cookedAt': cookedAt.toIso8601String(),
    'rating': rating,
    'mood': mood?.name,
    'note': note,
    'reminders': reminders,
  };
}

class RecipeActivity {
  const RecipeActivity({
    required this.recipeId,
    required this.action,
    this.cookName,
    required this.at,
  });

  factory RecipeActivity.fromJson(Json json) => RecipeActivity(
    recipeId: json['recipeId'] as String,
    action: json['action'] as String,
    cookName: json['cookName'] as String?,
    at: DateTime.parse(json['at'] as String),
  );

  final String recipeId;
  final String action;
  final String? cookName;
  final DateTime at;

  Json toJson() => {
    'recipeId': recipeId,
    'action': action,
    'cookName': cookName,
    'at': at.toIso8601String(),
  };
}
