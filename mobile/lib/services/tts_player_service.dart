// ignore_for_file: experimental_member_use
import 'dart:async';
import 'dart:math' as math;

import 'package:just_audio/just_audio.dart';

import '../core/api_client.dart';
import '../models/turn_models.dart';
import 'tts_player.dart';

/// Plays MP3 while the response is still arriving, and can pause and replay it.
class TtsPlayerService implements TtsPlayer {
  TtsPlayerService(this._api);

  final ApiClient _api;
  AudioPlayer? _player;
  int _generation = 0;

  _Clip? _clip;
  int? _loadedId;
  bool _sourceSet = false;
  bool _pauseRequested = false;

  @override
  int? get loadedMessageId => _loadedId;

  @override
  Future<void> play(AudioCue cue, {required String endpoint}) =>
      _open(null, () => _api.postStream(endpoint, cue.toTtsJson()));

  @override
  Future<void> playMessage(int messageId, {required String voiceId}) => _open(
        messageId,
        () => _api.postStream('/api/audio/$messageId', {'voice_id': voiceId}),
      );

  Future<void> _open(
    int? id,
    Future<Stream<List<int>>> Function() fetch,
  ) async {
    final generation = ++_generation;
    _pauseRequested = false;
    await _player?.stop();
    var clip = _clip;
    if (id == null || id != _loadedId || clip == null || clip.failed) {
      _clip = null;
      _loadedId = id;
      _sourceSet = false;
      // The clip reads the whole response even if playback is paused or
      // stopped, so the server always finishes and saves the audio.
      clip = _Clip(await fetch());
      if (generation != _generation) return;
      _clip = clip;
    }
    _sourceSet = false;
    await _guard(generation, () async {
      await (_player ??= AudioPlayer())
          .setAudioSource(_StreamingMp3Source(clip!));
      if (generation != _generation) return;
      _sourceSet = true;
      await _run(generation);
    });
  }

  @override
  Future<void> playUrl(String url) async {
    final generation = ++_generation;
    _pauseRequested = false;
    _clip = null;
    _loadedId = null;
    await _player?.stop();
    await _guard(generation, () async {
      await (_player ??= AudioPlayer()).setUrl(url);
      if (generation != _generation) return;
      await _run(generation);
    });
  }

  @override
  Future<void> pause() async {
    _pauseRequested = true;
    await _player?.pause();
  }

  @override
  Future<void> resume() async {
    final player = _player;
    final clip = _clip;
    if (player == null || clip == null) return;
    final generation = ++_generation;
    _pauseRequested = false;
    await _guard(generation, () async {
      // Start over after the end or a stop; otherwise keep the position.
      if (!_sourceSet ||
          player.processingState == ProcessingState.completed ||
          player.processingState == ProcessingState.idle) {
        await player.setAudioSource(_StreamingMp3Source(clip));
        if (generation != _generation) return;
        _sourceSet = true;
      }
      await _run(generation);
    });
  }

  Future<void> _run(int generation) async {
    final player = _player;
    if (player == null || _pauseRequested) return;
    await player.play();
    if (generation == _generation &&
        player.processingState == ProcessingState.completed) {
      await player.pause();
    }
  }

  Future<void> _guard(int generation, Future<void> Function() action) async {
    try {
      await action();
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

class _Clip {
  _Clip(Stream<List<int>> source) {
    source.listen(
      (data) {
        buffer.addAll(data);
        updates.add(null);
      },
      // A dropped connection ends the clip where it stopped, so the player's
      // proxy can close the response instead of waiting for ever.
      onError: (Object _) {
        failed = true;
        _finish();
      },
      onDone: _finish,
    );
  }

  final List<int> buffer = [];
  final StreamController<void> updates = StreamController<void>.broadcast();
  bool done = false;
  bool failed = false;

  void _finish() {
    done = true;
    updates.add(null);
  }
}

class _StreamingMp3Source extends StreamAudioSource {
  _StreamingMp3Source(this._clip);

  final _Clip _clip;

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    // While downloading, the length is unknown: ignore any range and answer
    // from the first byte with a plain 200 (offset must then be null).
    if (!_clip.done) {
      return StreamAudioResponse(
        rangeRequestsSupported: false,
        sourceLength: null,
        contentLength: null,
        offset: null,
        stream: _read(0, null),
        contentType: 'audio/mpeg',
      );
    }
    final to = math.min(end ?? _clip.buffer.length, _clip.buffer.length);
    final from = math.min(start ?? 0, to);
    return StreamAudioResponse(
      rangeRequestsSupported: false,
      sourceLength: _clip.buffer.length,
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
          end == null ? _clip.buffer.length : math.min(end, _clip.buffer.length);
      if (position < limit) {
        final part = _clip.buffer.sublist(position, limit);
        position = limit;
        yield part;
        continue;
      }
      if (_clip.done || (end != null && position >= end)) return;
      await _clip.updates.stream.first;
    }
  }
}
