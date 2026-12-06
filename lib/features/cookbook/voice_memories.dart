import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';
import 'package:tarataram/core/models.dart';
import 'package:tarataram/core/store.dart';
import 'package:tarataram/core/ui.dart';

const _sampleRate = 16000;
const _maximumDuration = Duration(minutes: 5);
const _maximumFileBytes = 12 * 1024 * 1024;

class VoiceMemories extends StatefulWidget {
  const VoiceMemories({super.key, required this.store, required this.recipe});

  final CookbookStore store;
  final Recipe recipe;

  @override
  State<VoiceMemories> createState() => _VoiceMemoriesState();
}

class _VoiceMemoriesState extends State<VoiceMemories> {
  AudioPlayer? _player;
  StreamSubscription<void>? _completion;
  String? _playing;
  bool _busy = false;

  @override
  void dispose() {
    unawaited(_completion?.cancel());
    unawaited(_player?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memories = widget.recipe.memories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (memories.isEmpty)
          Text(
            tr(context, 'No voice memories yet.', 'ఇంకా స్వర జ్ఞాపకాలు లేవు.'),
          ),
        for (final memory in memories)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: IconButton.filledTonal(
              tooltip: _playing == memory.id
                  ? tr(context, 'Pause', 'ఆపండి')
                  : tr(context, 'Play', 'వినండి'),
              onPressed: _busy ? null : () => _togglePlayback(memory),
              icon: Icon(
                _playing == memory.id
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
              ),
            ),
            title: Text(memory.title),
            subtitle: Text(
              MaterialLocalizations.of(context)
                  .formatMediumDate(memory.recordedAt.toLocal()),
            ),
            trailing: widget.store.childMode
                ? null
                : IconButton(
                    tooltip: tr(
                      context,
                      'Delete recording',
                      'రికార్డింగ్ తీసివేయండి',
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: _busy ? null : () => _delete(memory),
                  ),
          ),
        if (!widget.store.childMode) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : _record,
                icon: const Icon(Icons.mic_none_rounded),
                label: Text(tr(context, 'Record', 'రికార్డ్ చేయండి')),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _attach,
                icon: const Icon(Icons.attach_file_rounded),
                label: Text(tr(context, 'Attach audio', 'ఆడియో జోడించండి')),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _togglePlayback(VoiceMemory memory) => _perform(() async {
    final player = _player ??= AudioPlayer();
    _completion ??= player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = null);
    });

    if (_playing == memory.id) {
      await player.pause();
      if (mounted) setState(() => _playing = null);
    } else if (player.state == PlayerState.paused &&
        _pausedMemory == memory.id) {
      await player.resume();
      if (mounted) setState(() => _playing = memory.id);
    } else {
      await player.stop();
      await player.play(
        BytesSource(base64Decode(memory.data), mimeType: memory.mimeType),
      );
      if (mounted) setState(() => _playing = memory.id);
    }
    _pausedMemory = memory.id;
  });

  String? _pausedMemory;

  Future<void> _record() => _perform(() async {
    await _player?.stop();
    if (!mounted || widget.store.childMode) return;
    setState(() => _playing = null);
    final memory = await showDialog<VoiceMemory>(
      barrierDismissible: false,
      context: context,
      builder: (_) => const _RecorderDialog(),
    );
    if (memory != null && mounted) await _add(memory);
  });

  Future<void> _attach() => _perform(() async {
    final file = await FilePicker.pickFile(type: FileType.audio);
    if (!mounted || file == null) return;
    final length = await file.length();
    if (!mounted) return;
    if (length != null && length > _maximumFileBytes) {
      _showMessage(
        tr(
          context,
          'Choose an audio file under 12 MB.',
          '12 MB లోపు ఆడియో ఫైల్ ఎంచుకోండి.',
        ),
      );
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final mime = switch (file.extension?.toLowerCase()) {
      'wav' => 'audio/wav',
      'm4a' || 'mp4' => 'audio/mp4',
      'aac' => 'audio/aac',
      'mp3' => 'audio/mpeg',
      'ogg' || 'oga' || 'opus' => 'audio/ogg',
      'webm' => 'audio/webm',
      'flac' => 'audio/flac',
      _ => null,
    };
    if (bytes.isEmpty || mime == null) {
      _showMessage(
        tr(
          context,
          'Choose a playable audio file.',
          'వినగల ఆడియో ఫైల్ ఎంచుకోండి.',
        ),
      );
      return;
    }
    if (bytes.length > _maximumFileBytes) {
      _showMessage(
        tr(
          context,
          'Choose an audio file under 12 MB.',
          '12 MB లోపు ఆడియో ఫైల్ ఎంచుకోండి.',
        ),
      );
      return;
    }
    await _add(
      VoiceMemory(
        id: newId(),
        title: file.name,
        data: base64Encode(bytes),
        mimeType: mime,
        recordedAt: DateTime.now(),
      ),
    );
  });

  Future<void> _add(VoiceMemory memory) async {
    final latest = widget.store.recipeById(widget.recipe.id);
    if (widget.store.childMode || latest == null) return;
    await widget.store.saveRecipe(
      latest.copyWith(memories: [...latest.memories, memory]),
    );
  }

  Future<void> _delete(VoiceMemory memory) => _perform(() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          tr(context, 'Delete this recording?', 'ఈ రికార్డింగ్ తీసివేయాలా?'),
        ),
        content: Text(memory.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'Cancel', 'రద్దు చేయండి')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'Delete', 'తీసివేయండి')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || widget.store.childMode) return;
    final latest = widget.store.recipeById(widget.recipe.id);
    if (latest == null) return;
    if (_pausedMemory == memory.id) {
      await _player?.stop();
      if (mounted) setState(() => _playing = null);
      _pausedMemory = null;
    }
    await widget.store.saveRecipe(
      latest.copyWith(
        memories: latest.memories
            .where((item) => item.id != memory.id)
            .toList(),
      ),
    );
  });

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        _showMessage(
          tr(
            context,
            'Could not finish the audio action.',
            'ఆడియో చర్యను పూర్తి చేయలేకపోయాం.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _RecorderDialog extends StatefulWidget {
  const _RecorderDialog();

  @override
  State<_RecorderDialog> createState() => _RecorderDialogState();
}

class _RecorderDialogState extends State<_RecorderDialog> {
  final _recorder = AudioRecorder();
  final _title = TextEditingController();
  final _bytes = BytesBuilder(copy: false);
  final _clock = Stopwatch();
  StreamSubscription<Uint8List>? _recording;
  Completer<void>? _done;
  Timer? _limit;
  double _level = 0;
  Duration _lastAudible = Duration.zero;
  Uint8List? _clip;
  String? _error;
  bool _working = false;

  @override
  void dispose() {
    _limit?.cancel();
    unawaited(_recording?.cancel());
    unawaited(_recorder.dispose());
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recording = _clock.isRunning;
    final quiet =
        recording && _clock.elapsed - _lastAudible > const Duration(seconds: 3);
    return AlertDialog(
      scrollable: true,
      title: Text(
        tr(context, 'Record a voice memory', 'స్వర జ్ఞాపకం రికార్డ్ చేయండి'),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _title,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: tr(context, 'Recording title', 'రికార్డింగ్ పేరు'),
            ),
            maxLength: 100,
          ),
          if (recording) ...[
            LinearProgressIndicator(
              value: _level,
              semanticsLabel: tr(
                context,
                'Microphone level',
                'మైక్రోఫోన్ స్థాయి',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              quiet
                  ? tr(
                      context,
                      'Very quiet. Speak closer to the microphone.',
                      'శబ్దం చాలా తక్కువగా ఉంది. మైక్రోఫోన్ దగ్గర మాట్లాడండి.',
                    )
                  : tr(context, 'Recording…', 'రికార్డింగ్ జరుగుతోంది…'),
              semanticsLabel: quiet
                  ? tr(
                      context,
                      'Microphone is very quiet.',
                      'మైక్రోఫోన్ శబ్దం చాలా తక్కువగా ఉంది.',
                    )
                  : null,
            ),
          ] else if (_clip != null)
            Text(
              tr(
                context,
                'Recording ready to save.',
                'రికార్డింగ్ భద్రపరచడానికి సిద్ధంగా ఉంది.',
              ),
            )
          else
            Text(
              tr(
                context,
                'Record up to five minutes.',
                'ఐదు నిమిషాల వరకు రికార్డ్ చేయండి.',
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _working ? null : () => Navigator.pop(context),
          child: Text(tr(context, 'Cancel', 'రద్దు చేయండి')),
        ),
        if (_clip != null)
          FilledButton(
            onPressed: _working ? null : _save,
            child: Text(tr(context, 'Save', 'భద్రపరచండి')),
          )
        else
          FilledButton.icon(
            onPressed: _working ? null : (recording ? _stop : _start),
            icon: Icon(recording ? Icons.stop_rounded : Icons.mic_rounded),
            label: Text(
              recording
                  ? tr(context, 'Stop', 'ఆపండి')
                  : tr(context, 'Start recording', 'రికార్డింగ్ మొదలుపెట్టండి'),
            ),
          ),
      ],
    );
  }

  Future<void> _start() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) {
          _error = tr(
            context,
            'Allow microphone access to make a recording.',
            'రికార్డింగ్ చేయడానికి మైక్రోఫోన్ అనుమతి ఇవ్వండి.',
          );
        }
        return;
      }
      if (!mounted) return;
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _sampleRate,
          numChannels: 1,
        ),
      );
      if (!mounted) return;
      _bytes.clear();
      _clock
        ..reset()
        ..start();
      _lastAudible = Duration.zero;
      _level = 0;
      _done = Completer<void>();
      _recording = stream.listen(
        _onAudio,
        onDone: () {
          _done?.complete();
          if (mounted) unawaited(_stop());
        },
        onError: (Object _) {
          if (mounted) unawaited(_stop());
        },
      );
      _limit = Timer(_maximumDuration, () => unawaited(_stop()));
    } catch (_) {
      if (mounted) {
        _error = tr(
          context,
          'Could not start recording.',
          'రికార్డింగ్ మొదలుపెట్టలేకపోయాం.',
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _onAudio(Uint8List chunk) {
    _bytes.add(chunk);
    final data = ByteData.sublistView(chunk);
    var peak = 0;
    for (var offset = 0; offset + 1 < data.lengthInBytes; offset += 2) {
      peak = math.max(peak, data.getInt16(offset, Endian.little).abs());
    }
    final level = peak / 32768;
    if (level > .025) _lastAudible = _clock.elapsed;
    if (mounted) setState(() => _level = level);
  }

  Future<void> _stop() async {
    if (_working || !_clock.isRunning) return;
    setState(() => _working = true);
    _limit?.cancel();
    try {
      await _recorder.stop();
      await _done?.future.timeout(const Duration(seconds: 1), onTimeout: () {});
      final pcm = _bytes.takeBytes();
      if (!mounted) return;
      if (pcm.length < _sampleRate ~/ 5) {
        _error = tr(
          context,
          'Record a little more before saving.',
          'భద్రపరచే ముందు ఇంకొంచెం రికార్డ్ చేయండి.',
        );
      } else {
        _clip = pcm16ToWav(pcm, sampleRate: _sampleRate);
      }
    } catch (_) {
      if (mounted) {
        _error = tr(
          context,
          'Could not save this recording.',
          'రికార్డింగ్ భద్రపరచలేకపోయాం.',
        );
      }
    } finally {
      await _recording?.cancel();
      _recording = null;
      _clock.stop();
      if (mounted) setState(() => _working = false);
    }
  }

  void _save() {
    final title = _title.text.trim();
    Navigator.pop(
      context,
      VoiceMemory(
        id: newId(),
        title: title.isEmpty
            ? tr(context, 'Voice memory', 'స్వర జ్ఞాపకం')
            : title,
        data: base64Encode(_clip!),
        mimeType: 'audio/wav',
        recordedAt: DateTime.now(),
      ),
    );
  }
}

Uint8List pcm16ToWav(Uint8List pcm, {required int sampleRate}) {
  final pcmLength = pcm.length - pcm.length % 2;
  final wave = Uint8List(44 + pcmLength);
  final header = ByteData.sublistView(wave);
  wave.setAll(0, ascii.encode('RIFF'));
  header.setUint32(4, 36 + pcmLength, Endian.little);
  wave.setAll(8, ascii.encode('WAVEfmt '));
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, sampleRate * 2, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  wave.setAll(36, ascii.encode('data'));
  header.setUint32(40, pcmLength, Endian.little);
  wave.setRange(44, wave.length, pcm);
  return wave;
}
