import 'dart:async';

import 'package:flutter/services.dart';

/// Android and iOS speech recognition that never falls back to a remote service.
class OfflineDictation {
  OfflineDictation._() {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'speech') return;
      final data = Map<Object?, Object?>.from(call.arguments as Map);
      _events.add((
        id: data['id'] as int,
        text: data['text'] as String?,
        done: data['done'] == true,
        error: data['error'] as String?,
      ));
    });
  }

  static final instance = OfflineDictation._();
  final _channel = const MethodChannel('com.tarataram/offline_dictation');
  final _events =
      StreamController<
        ({int id, String? text, bool done, String? error})
      >.broadcast();

  Stream<({int id, String? text, bool done, String? error})> get events =>
      _events.stream;

  Future<void> start(int id, String locale) =>
      _channel.invokeMethod('start', {'id': id, 'locale': locale});

  Future<void> stop(int id) => _channel.invokeMethod('stop', {'id': id});

  Future<void> cancel(int id) => _channel.invokeMethod('cancel', {'id': id});
}
