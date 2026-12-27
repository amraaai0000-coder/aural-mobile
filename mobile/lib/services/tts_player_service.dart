// ignore_for_file: experimental_member_use
import 'dart:async';
import 'dart:math' as math;

import 'package:just_audio/just_audio.dart';

import '../core/api_client.dart';
import '../models/turn_models.dart';
import 'tts_player.dart';

/// Plays MP3 from the TTS endpoints while the response is still arriving.
class TtsPlayerService implements TtsPlayer {
  TtsPlayerService(this._api);

  final ApiClient _api;
  AudioPlayer? _player;
  int _generation = 0;

  @override
  Future<void> play(AudioCue cue, {required String endpoint}) async {
    final generation = ++_generation;
    await _player?.stop();
    final bytes = await _api.postStream(endpoint, cue.toTtsJson());
    if (generation != _generation) {
      await bytes.listen((_) {}).cancel();
      return;
    }
    final player = _player ??= AudioPlayer();
    try {
      await player.setAudioSource(_StreamingMp3Source(bytes));
      if (generation != _generation) return;
      await player.play();
      if (generation == _generation) await player.stop();
    } on PlayerInterruptedException {
      return;
    } on PlayerException catch (error) {
      if (generation != _generation) return;
      throw ApiException(message: error.message ?? 'Audio playback failed.');
    }
  }

  @override
  Future<void> stop() async {
    _generation++;
    await _player?.stop();
  }

  @override
  Future<void> dispose() async {
    _generation++;
    await _player?.dispose();
    _player = null;
  }
}

class _StreamingMp3Source extends StreamAudioSource {
  _StreamingMp3Source(Stream<List<int>> source) {
    source.listen(
      (data) {
        _buffer.addAll(data);
        _updates.add(null);
      },
      // A dropped connection ends the clip where it stopped, so the player's
      // proxy can close the response instead of waiting for ever.
      onError: (Object _) => _finish(),
      onDone: _finish,
    );
  }

  final List<int> _buffer = [];
  final StreamController<void> _updates = StreamController<void>.broadcast();
  bool _done = false;

  void _finish() {
    _done = true;
    _updates.add(null);
  }

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    // While downloading, the length is unknown: ignore any range and answer
    // from the first byte with a plain 200 (offset must then be null).
    if (!_done) {
      return StreamAudioResponse(
        rangeRequestsSupported: false,
        sourceLength: null,
        contentLength: null,
        offset: null,
        stream: _read(0, null),
        contentType: 'audio/mpeg',
      );
    }
    final to = math.min(end ?? _buffer.length, _buffer.length);
    final from = math.min(start ?? 0, to);
    return StreamAudioResponse(
      rangeRequestsSupported: false,
      sourceLength: _buffer.length,
      contentLength: to - from,
      offset: from,
      stream: _read(from, to),
      contentType: 'audio/mpeg',
    );
  }

  Stream<List<int>> _read(int from, int? end) async* {
    var position = from;
    while (true) {
      final limit =
          end == null ? _buffer.length : math.min(end, _buffer.length);
      if (position < limit) {
        final part = _buffer.sublist(position, limit);
        position = limit;
        yield part;
        continue;
      }
      if (_done || (end != null && position >= end)) return;
      await _updates.stream.first;
    }
  }
}
