import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:offline_dictation/offline_dictation.dart';
import 'package:tarataram/core/ui.dart';

/// Inserts the transcript at the current selection and preserves other text.
class DictationButton extends StatefulWidget {
  const DictationButton({super.key, required this.controller});

  final TextEditingController controller;

  @override
  State<DictationButton> createState() => _DictationButtonState();
}

class _DictationButtonState extends State<DictationButton>
    with WidgetsBindingObserver {
  static int _nextSession = 0;
  static _DictationButtonState? _owner;
  int? _session;
  StreamSubscription<({int id, String? text, bool done, String? error})>?
  _events;
  Timer? _timeout;
  String _prefix = '';
  String _suffix = '';
  String _expectedText = '';
  bool _stopping = false;
  bool _recognizedSpeech = false;

  OfflineDictation get _dictation => OfflineDictation.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _cancel();
    }
  }

  @override
  void didUpdateWidget(DictationButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) _cancel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final session = _forgetSession();
    if (session != null) unawaited(_releaseNative(session));
    super.dispose();
  }

  void _message(String code) {
    if (!mounted || code == 'cancelled') return;
    final message = switch (code) {
      'permission' => tr(
        context,
        'Allow microphone and speech access to dictate.',
        'మాట్లాడి రాయడానికి మైక్రోఫోన్, మాట గుర్తింపు అనుమతులు ఇవ్వండి.',
      ),
      'busy' => tr(
        context,
        'Finish the current dictation first.',
        'ముందు ప్రస్తుతం చేస్తున్న మాటల నమోదును ముగించండి.',
      ),
      'noSpeech' => tr(
        context,
        'No speech was recognized. Tap the microphone to try again.',
        'మాటలు గుర్తించలేదు. మళ్లీ ప్రయత్నించడానికి మైక్రోఫోన్ నొక్కండి.',
      ),
      _ => tr(
        context,
        'Offline dictation is unavailable for this device or language.',
        'ఈ పరికరంలో లేదా భాషలో ఆఫ్‌లైన్ మాటల నమోదు అందుబాటులో లేదు.',
      ),
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  int? _forgetSession() {
    final session = _session;
    _session = null;
    _stopping = false;
    _timeout?.cancel();
    unawaited(_events?.cancel());
    _events = null;
    if (_owner == this) _owner = null;
    return session;
  }

  Future<void> _releaseNative(int session) async {
    try {
      await _dictation.cancel(session);
    } on PlatformException {
      // The session may already have ended.
    } on MissingPluginException {
      // App shutdown may detach the plugin before this widget.
    }
  }

  void _cancel() {
    final session = _forgetSession();
    if (session == null) return;
    unawaited(_releaseNative(session));
    if (mounted) setState(() {});
  }

  void _finish(String? error) {
    _forgetSession();
    if (!mounted) return;
    setState(() {});
    if (error != null && !(error == 'unavailable' && _recognizedSpeech)) {
      _message(error);
    }
  }

  Future<void> _toggle() async {
    final current = _session;
    if (current != null) {
      setState(() => _stopping = true);
      _timeout?.cancel();
      _timeout = Timer(const Duration(seconds: 3), _cancel);
      try {
        await _dictation.stop(current);
      } on PlatformException {
        _cancel();
      }
      return;
    }
    if (kIsWeb ||
        !{
          TargetPlatform.iOS,
          TargetPlatform.android,
        }.contains(defaultTargetPlatform)) {
      _message('unavailable');
      return;
    }
    if (_owner != null) {
      _message('busy');
      return;
    }

    final value = widget.controller.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : value.text.length;
    _prefix = value.text.substring(0, start);
    _suffix = value.text.substring(end);
    _expectedText = value.text;
    _recognizedSpeech = false;
    if (start == end &&
        _prefix.isNotEmpty &&
        !RegExp(r'\s$').hasMatch(_prefix)) {
      _prefix += ' ';
    }
    if (_suffix.isNotEmpty && !RegExp(r'^[\s.,;!?]').hasMatch(_suffix)) {
      _suffix = ' $_suffix';
    }

    final session = ++_nextSession;
    _owner = this;
    setState(() => _session = session);
    _events = _dictation.events.listen((event) {
      if (_session != event.id || !mounted) return;
      final transcript = event.text?.trim();
      if (transcript != null && transcript.isNotEmpty) {
        if (widget.controller.text != _expectedText) {
          _cancel();
          return;
        }
        _recognizedSpeech = true;
        _expectedText = '$_prefix$transcript$_suffix';
        widget.controller.value = TextEditingValue(
          text: _expectedText,
          selection: TextSelection.collapsed(
            offset: _prefix.length + transcript.length,
          ),
        );
      }
      if (event.done) _finish(event.error);
    });

    final locale = Localizations.localeOf(context);
    final languageTag = locale.countryCode == null
        ? '${locale.languageCode}-IN'
        : locale.toLanguageTag();
    try {
      await _dictation.start(session, languageTag);
      if (_session == session && !_stopping) {
        _timeout = Timer(const Duration(seconds: 60), _toggle);
      }
    } on PlatformException catch (error) {
      if (_session == session) _finish(error.code);
    } on MissingPluginException {
      if (_session == session) _finish('unavailable');
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: _stopping ? null : _toggle,
    tooltip: _session == null
        ? tr(context, 'Dictate', 'మాట్లాడి రాయండి')
        : tr(context, 'Stop dictation', 'మాటల నమోదు ఆపండి'),
    icon: Icon(_session == null ? Icons.mic_none_rounded : Icons.stop_circle),
  );
}
