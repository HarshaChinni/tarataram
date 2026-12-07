import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

const _channel = MethodChannel('tarataram/recipe_photo');

bool get supportsRecipePhotoOcr =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android);

Future<String> recognizeRecipePhoto(String path) async {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return await _channel.invokeMethod<String>('recognize', path) ?? '';
  }

  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final result = await recognizer.processImage(InputImage.fromFilePath(path));
    return result.text;
  } finally {
    await recognizer.close();
  }
}
