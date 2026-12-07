import 'recipe_transcription.dart';

Future<String> transcribe(
  String path, {
  required RecipeSpeechLanguage language,
  void Function(RecipeTranscriptionStage)? onStage,
}) async => throw const RecipeTranscriptionException(
  RecipeTranscriptionFailure.unavailable,
);
