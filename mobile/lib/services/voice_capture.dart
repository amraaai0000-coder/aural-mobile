import 'dart:typed_data';

/// Microphone capture that reports one WAV buffer per spoken utterance.
abstract class VoiceCapture {
  Future<bool> hasPermission();

  Future<void> start({
    required void Function(Uint8List wav) onUtterance,
    void Function()? onSpeechStart,
    void Function(double level)? onLevel,
    void Function(Object error)? onError,
  });

  Future<void> stop();

  Future<void> dispose();
}
