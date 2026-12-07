import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/features/capture/recipe_url.dart';
import 'package:tarataram/features/capture/recipe_url_io.dart' as native;

void main() {
  test(
    'allows a public HTTPS URL and rejects disallowed destinations',
    () async {
      native.validateRecipeUri(Uri.parse('https://www.example.com/recipe'));
      for (final url in [
        'http://www.example.com',
        'https://localhost',
        'https://device.local',
        'https://127.0.0.1',
        'https://192.168.1.10',
        'https://[::1]',
        'https://[fe80::1]',
        'https://username@www.example.com',
        'https://www.example.com:0',
      ]) {
        await expectLater(
          loadRecipePage(url),
          throwsA(isA<RecipeImportException>()),
        );
      }
    },
  );

  test('recognizes address families that cannot be recipe destinations', () {
    for (final address in [
      '0.0.0.0',
      '100.64.12.4',
      '169.254.169.254',
      '172.31.0.1',
      '198.18.0.2',
      '224.0.0.1',
      'fc00::1',
      'ff00::1',
      '::ffff:192.168.1.10',
      '2001:db8::5',
    ]) {
      expect(
        native.isPublicRecipeAddress(InternetAddress(address)),
        isFalse,
        reason: address,
      );
    }
    expect(native.isPublicRecipeAddress(InternetAddress('8.8.8.8')), isTrue);
    expect(
      native.isPublicRecipeAddress(InternetAddress('2606:4700:4700::1111')),
      isTrue,
    );
  });
}
