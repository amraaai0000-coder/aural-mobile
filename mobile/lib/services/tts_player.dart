import '../models/turn_models.dart';

abstract class TtsPlayer {
  /// The play methods complete when playback ends, pauses or is stopped.
  Future<void> play(AudioCue cue, {required String endpoint});

  /// Plays the saved audio of one AI message.
  Future<void> playMessage(int messageId, {required String voiceId});

  Future<void> playUrl(String url);

  Future<void> pause();

  /// Continues a paused clip from where it stopped.
  Future<void> resume();

  /// The message whose audio is currently loaded.
  int? get loadedMessageId;

  Future<void> stop();

  Future<void> dispose();
}
