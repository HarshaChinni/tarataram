import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1 || arguments.single.isEmpty) {
    stderr.writeln('Pass one exact device ID from `flutter devices`.');
    exitCode = 2;
    return;
  }

  final deviceId = arguments.single;
  final discovery = await Process.run('flutter', ['devices', '--machine']);
  if (discovery.exitCode != 0) {
    stderr
      ..write(discovery.stdout)
      ..write(discovery.stderr);
    exitCode = discovery.exitCode;
    return;
  }

  final devices = (jsonDecode(discovery.stdout as String) as List)
      .cast<Map<String, dynamic>>();
  final matching = devices.where((device) => device['id'] == deviceId);
  if (matching.length != 1) {
    stderr.writeln(
      'Device "$deviceId" was not found. Use the exact ID from `flutter devices`.',
    );
    exitCode = 2;
    return;
  }

  final device = matching.single;
  final platform = (device['targetPlatform'] as String).split('-').first;
  if (device['isSupported'] != true ||
      (platform != 'android' && platform != 'ios')) {
    stderr.writeln(
      'Device "$deviceId" must be a supported Android or iOS target.',
    );
    exitCode = 2;
    return;
  }

  final tests = await Process.start('flutter', [
    'test',
    '--no-pub',
    '-d',
    deviceId,
    'integration_test/pr_regression_test.dart',
    'integration_test/device_smoke_test.dart',
    if (platform == 'android') 'integration_test/android_scroll_test.dart',
  ], mode: ProcessStartMode.inheritStdio);
  exitCode = await tests.exitCode;
}
