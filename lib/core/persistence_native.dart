import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _vaultFile() async {
  final directory = await getApplicationSupportDirectory();
  await directory.create(recursive: true);
  return File('${directory.path}${Platform.pathSeparator}tarataram.json');
}

Future<String?> readVault() async {
  final file = await _vaultFile();
  return await file.exists() ? file.readAsString() : null;
}

Future<void> writeVault(String contents) async {
  final file = await _vaultFile();
  final temporary = File('${file.path}.tmp');
  await temporary.writeAsString(contents, flush: true);
  await temporary.rename(file.path);
}
