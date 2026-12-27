import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

import '../core/app_config.dart';
import 'voice_activity_detector.dart';
import 'voice_capture.dart';

class AudioRecorderService implements VoiceCapture {
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _subscription;
  final VoiceActivityDetector _vad = VoiceActivityDetector();
  int _generation = 0;
  Future<void> _queue = Future<void>.value();

  AudioRecorder get _device => _recorder ??= AudioRecorder();

  /// Runs device calls one at a time, so a quick mute/unmute cannot overlap.
  Future<void> _serial(Future<void> Function() action) {
    final next = _queue.then((_) => action());
    _queue = next.catchError((Object _) {});
    return next;
  }

  @override
  Future<bool> hasPermission() => _device.hasPermission();

  @override
  Future<void> start({
    required void Function(Uint8List wav) onUtterance,
    void Function()? onSpeechStart,
    void Function(double level)? onLevel,
    void Function(Object error)? onError,
  }) {
    final generation = ++_generation;
    return _serial(() async {
      await _release();
      if (generation != _generation) return;
      _vad.reset();

      // 16 kHz mono PCM, streamed in chunks.
      final stream = await _device.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: AppConfig.audioSampleRateHz,
          numChannels: AppConfig.audioNumChannels,
          echoCancel: true,
          noiseSuppress: true,
        ),
      );
      if (generation != _generation) {
        await _device.stop();
        return;
      }
      _subscription = stream.listen(
        (chunk) {
          if (generation != _generation) return;
          for (final event in _vad.addChunk(chunk)) {
            if (event.type == VadEventType.startSpeech) {
              onSpeechStart?.call();
            } else {
              onUtterance(pcm16ToWav(event.pcm!));
            }
          }
          onLevel?.call(_vad.level);
        },
        onError: (Object error) => onError?.call(error),
      );
    });
  }

  Future<void> _release() async {
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
    await _recorder?.stop();
  }

  @override
  Future<void> stop() {
    _generation++;
    return _serial(_release);
  }

  @override
  Future<void> dispose() {
    _generation++;
    return _serial(() async {
      await _release();
      await _recorder?.dispose();
      _recorder = null;
    });
  }
}
