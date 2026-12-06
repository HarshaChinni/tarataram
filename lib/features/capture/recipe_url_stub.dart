import 'recipe_url.dart';

Future<String> loadRecipePage(Uri link) async {
  throw const RecipeImportException(RecipeImportFailure.unavailable);
}
