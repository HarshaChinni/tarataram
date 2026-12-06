import 'recipe_url_stub.dart'
    if (dart.library.io) 'recipe_url_io.dart'
    as platform;

class RecipeImportException implements Exception {
  const RecipeImportException(this.reason);

  final RecipeImportFailure reason;
}

enum RecipeImportFailure {
  invalidAddress,
  privateAddress,
  unreachable,
  unavailable,
  invalidPage,
}

/// Fetches web recipe source only where destination addresses can be validated.
Future<String> loadRecipePage(String address) {
  final link = Uri.tryParse(address.trim());
  if (link == null) {
    throw const RecipeImportException(RecipeImportFailure.invalidAddress);
  }
  return platform.loadRecipePage(link);
}
