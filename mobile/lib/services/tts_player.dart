import '../models/turn_models.dart';

abstract class TtsPlayer {
  /// Completes when playback ends or [stop] is called.
  Future<void> play(AudioCue cue, {required String endpoint});

  Future<void> stop();

  Future<void> dispose();
}
