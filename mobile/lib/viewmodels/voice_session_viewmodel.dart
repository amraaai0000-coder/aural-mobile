import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/turn_models.dart';
import '../models/voice_session_state.dart';
import '../services/stt_service.dart';
import '../services/tts_player.dart';
import '../services/voice_capture.dart';

/// Shared listen -> transcribe -> reply -> speak loop.
abstract class VoiceSessionViewModel extends ChangeNotifier {
  VoiceSessionViewModel({
    required VoiceCapture capture,
    required SttService stt,
    required TtsPlayer tts,
    required String Function() nativeLang,
    required String Function() targetLang,
    required this.voiceId,
    this.endingDuration = const Duration(milliseconds: 800),
  })  : _capture = capture,
        _stt = stt,
        _tts = tts,
        _nativeLang = nativeLang,
        _targetLang = targetLang;

  final VoiceCapture _capture;
  final SttService _stt;
  final TtsPlayer _tts;
  final String Function() _nativeLang;
  final String Function() _targetLang;
  final Duration endingDuration;

  String voiceId;
  String? sessionId;
  final List<ChatMessage> messages = [];
  OrbState orbState = OrbState.idle;
  bool active = false;
  bool muted = false;
  bool thinking = false;
  bool userSpeaking = false;
  bool micDenied = false;
  String? error;

  /// Separate from notifyListeners so that only the orb repaints.
  final ValueNotifier<double> level = ValueNotifier(0);

  int _epoch = 0;
  bool _busy = false;
  bool _paused = false;
  bool _held = false;
  bool _interrupted = false;
  bool _disposed = false;

  String get nativeLang => _nativeLang();
  String get targetLang => _targetLang();

  String get ttsPath;

  Future<TurnResult> sendTurn(String userText);

  @protected
  void onSessionCleared() {}

  Future<void> start() async {
    if (active || orbState == OrbState.ending) return;
    final epoch = _epoch;
    error = null;
    bool granted;
    try {
      granted = await _capture.hasPermission();
    } catch (_) {
      granted = false;
    }
    if (epoch != _epoch || _disposed || active) return;
    micDenied = !granted;
    if (!granted) {
      _notify();
      return;
    }
    active = true;
    muted = false;
    _paused = false;
    await _listen();
  }

  Future<void> toggleMic() async {
    if (!active) return start();
    muted = !muted;
    _paused = false;
    if (muted) {
      await _capture.stop();
      level.value = 0;
      if (!_busy) orbState = OrbState.idle;
      _notify();
    } else if (!_busy) {
      await _listen();
    } else {
      _notify();
    }
  }

  /// Tap on the orb: starts a session, or interrupts the spoken reply.
  Future<void> tapOrb() async {
    if (!active) return start();
    if (orbState == OrbState.speaking) {
      _interrupted = true;
      await _tts.stop();
    }
  }

  /// Mutes and silences, keeping the conversation (tab switch, background).
  Future<void> pause() async {
    if (!active) return;
    muted = true;
    _paused = true;
    level.value = 0;
    if (!_busy) orbState = OrbState.idle;
    _notify();
    await Future.wait([_capture.stop(), _tts.stop()]);
  }

  /// Temporarily closes the mic, for example while previewing voices.
  Future<void> holdCapture() async {
    _held = true;
    await _capture.stop();
    if (!_disposed) level.value = 0;
  }

  Future<void> releaseCapture() async {
    _held = false;
    if (active && !_busy) await _listen();
  }

  Future<void> end() async {
    if (!active || orbState == OrbState.ending) return;
    final epoch = ++_epoch;
    orbState = OrbState.ending;
    thinking = false;
    level.value = 0;
    _notify();
    await Future.wait([
      _capture.stop(),
      _tts.stop(),
      Future<void>.delayed(endingDuration),
    ]);
    if (epoch != _epoch) return;
    _clear();
    _notify();
  }

  /// Drops the conversation at once, without the ending animation.
  Future<void> reset() async {
    _epoch++;
    _clear();
    _notify();
    await Future.wait([_capture.stop(), _tts.stop()]);
  }

  /// Loads a saved conversation; the mic stays off until the user taps it.
  Future<void> restore(String id, List<ChatMessage> saved) async {
    await reset();
    sessionId = id;
    messages.addAll(saved);
    active = true;
    muted = true;
    _notify();
  }

  void setVoice(String id) {
    voiceId = id;
    _notify();
  }

  void _clear() {
    active = false;
    muted = false;
    thinking = false;
    userSpeaking = false;
    _busy = false;
    _paused = false;
    messages.clear();
    sessionId = null;
    error = null;
    orbState = OrbState.idle;
    level.value = 0;
    onSessionCleared();
  }

  Future<void> _listen() async {
    if (_disposed || !active) return;
    if (muted || _held) {
      orbState = OrbState.idle;
      level.value = 0;
      _notify();
      return;
    }
    final epoch = _epoch;
    orbState = OrbState.listening;
    _notify();
    try {
      await _capture.start(
        onUtterance: (wav) {
          if (epoch == _epoch) unawaited(handleUtterance(wav));
        },
        onSpeechStart: () {
          debugPrint('start_speech');
          userSpeaking = true;
        },
        onLevel: (value) {
          if (epoch == _epoch) level.value = value;
        },
        onError: (_) => _fail('The microphone stopped. Tap the mic again.'),
      );
    } catch (_) {
      _fail('Could not start the microphone. Tap the mic to retry.');
    }
  }

  void _fail(String message) {
    if (_disposed) return;
    error = message;
    muted = true;
    orbState = OrbState.idle;
    level.value = 0;
    _notify();
  }

  Future<void> handleUtterance(Uint8List wav) async {
    if (!active || _busy) return;
    final epoch = _epoch;
    _busy = true;
    userSpeaking = false;
    debugPrint('end_of_speech');
    orbState = OrbState.thinking;
    level.value = 0;
    error = null;
    _notify();
    try {
      await _capture.stop();
      final text =
          (await _stt.transcribe(wav, languageCode: nativeLang)).trim();
      if (epoch != _epoch || text.isEmpty) return;
      messages.add(ChatMessage(fromUser: true, text: text));
      thinking = true;
      _notify();

      final result = await sendTurn(text);
      if (epoch != _epoch) return;
      sessionId = result.sessionId ?? sessionId;
      thinking = false;
      if (result.replyText.isNotEmpty) {
        messages.add(ChatMessage(fromUser: false, text: result.replyText));
      }
      await _speak(result.audioCues, epoch);
    } on ApiException catch (e) {
      if (epoch == _epoch) error = e.message;
    } catch (_) {
      if (epoch == _epoch) error = 'Something went wrong. Please try again.';
    } finally {
      if (epoch == _epoch) {
        _busy = false;
        thinking = false;
        await _listen();
      }
    }
  }

  Future<void> _speak(List<AudioCue> cues, int epoch) async {
    if (cues.isEmpty || _paused) return;
    _interrupted = false;
    orbState = OrbState.speaking;
    _notify();
    for (final cue in cues) {
      if (epoch != _epoch || _interrupted || _paused) break;
      // The voice chosen on this device is always the one sent to TTS.
      await _tts.play(cue.withVoice(voiceId), endpoint: ttsPath);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    unawaited(_capture.dispose());
    unawaited(_tts.dispose());
    level.dispose();
    super.dispose();
  }
}
