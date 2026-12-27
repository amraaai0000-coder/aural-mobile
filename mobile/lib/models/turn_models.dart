class ChatMessage {
  const ChatMessage({required this.fromUser, required this.text, this.id});

  /// Server id of an AI message; its audio is replayed by this id.
  final int? id;

  final bool fromUser;
  final String text;
}

class AudioCue {
  const AudioCue({
    required this.text,
    required this.lang,
    required this.voiceId,
    this.pace = 1.0,
    this.chunk = 0,
  });

  final int chunk;
  final String text;
  final String lang;
  final String voiceId;
  final double pace;

  AudioCue withVoice(String id) => AudioCue(
        chunk: chunk,
        text: text,
        lang: lang,
        voiceId: id,
        pace: pace,
      );

  Map<String, dynamic> toTtsJson() =>
      {'text': text, 'lang': lang, 'voice_id': voiceId, 'pace': pace};

  static List<AudioCue> listFrom(
    Object? raw, {
    required String fallbackVoiceId,
    required String fallbackLang,
  }) {
    if (raw is! List) return const [];
    final cues = <AudioCue>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final text = (item['text'] ?? '').toString().trim();
      if (text.isEmpty) continue;
      final voice = (item['voice_id'] ?? '').toString();
      final lang = (item['lang'] ?? '').toString();
      final pace = item['pace'];
      final chunk = item['chunk'];
      cues.add(
        AudioCue(
          chunk: chunk is num ? chunk.toInt() : cues.length,
          text: text,
          lang: lang.isEmpty ? fallbackLang : lang,
          voiceId: voice.isEmpty ? fallbackVoiceId : voice,
          pace: pace is num ? pace.toDouble() : 1.0,
        ),
      );
    }
    return cues;
  }
}

class TurnResult {
  const TurnResult({
    required this.sessionId,
    required this.replyText,
    required this.audioCues,
    this.messageId,
  });

  final String? sessionId;
  final String replyText;
  final List<AudioCue> audioCues;
  final int? messageId;
}

int? _intOrNull(Object? value) => value is num ? value.toInt() : null;

class PracticeTurnRequest {
  const PracticeTurnRequest({
    required this.userText,
    required this.expectedPhrase,
    required this.nativeLang,
    required this.targetLang,
    required this.voiceId,
    this.sessionId,
    this.turnId,
  });

  final String? turnId;
  final String userText;
  final String expectedPhrase;
  final String nativeLang;
  final String targetLang;
  final String voiceId;
  final String? sessionId;

  Map<String, dynamic> toJson() => {
        'user_text': userText,
        'expected_phrase': expectedPhrase,
        'native_lang': nativeLang,
        'target_lang': targetLang,
        'session_id': sessionId,
        'voice_id': voiceId,
        if (turnId != null) 'turn_id': turnId,
      };
}

class PracticeTurnResponse {
  const PracticeTurnResponse({
    required this.sessionId,
    required this.verdict,
    required this.confidence,
    required this.narration,
    required this.targetPhraseEn,
    required this.targetText,
    required this.audioCues,
    this.messageId,
  });

  final int? messageId;
  final String? sessionId;
  final String verdict;
  final double confidence;
  final String narration;
  final String targetPhraseEn;
  final String targetText;
  final List<AudioCue> audioCues;

  String get displayText {
    if (narration.isEmpty) return targetText;
    final phrase = targetText.isNotEmpty ? targetText : targetPhraseEn;
    if (phrase.isEmpty || narration.contains(phrase)) return narration;
    return '$narration\n$phrase';
  }

  factory PracticeTurnResponse.fromJson(
    Map<String, dynamic> json, {
    String fallbackVoiceId = '',
    String fallbackLang = 'en-IN',
  }) {
    final confidence = json['confidence'];
    final sessionId = json['session_id']?.toString();
    return PracticeTurnResponse(
      messageId: _intOrNull(json['message_id']),
      sessionId: sessionId == null || sessionId.isEmpty ? null : sessionId,
      verdict: (json['verdict'] ?? '').toString(),
      confidence: confidence is num
          ? confidence.toDouble()
          : double.tryParse('$confidence') ?? 0,
      narration: (json['narration'] ?? '').toString().trim(),
      targetPhraseEn: (json['target_phrase_en'] ?? '').toString().trim(),
      targetText: (json['target_text'] ?? '').toString().trim(),
      audioCues: AudioCue.listFrom(
        json['audio_cues'],
        fallbackVoiceId: fallbackVoiceId,
        fallbackLang: fallbackLang,
      ),
    );
  }
}

class RoleplayTurnRequest {
  const RoleplayTurnRequest({
    required this.roleId,
    required this.userText,
    required this.nativeLang,
    required this.targetLang,
    required this.voiceId,
    this.sessionId,
  });

  final String roleId;
  final String userText;
  final String nativeLang;
  final String targetLang;
  final String voiceId;
  final String? sessionId;

  Map<String, dynamic> toJson() => {
        'role_id': roleId,
        'user_text': userText,
        'native_lang': nativeLang,
        'target_lang': targetLang,
        'voice_id': voiceId,
        'session_id': sessionId,
      };
}

/// Removes emotion/sound tags such as [laughs] from on-screen text.
String stripSoundTags(String text) => text
    .replaceAll(
      RegExp(r'\[[a-z_ ]{2,24}\]|<\/?[a-z_ ]{2,24}\/?>', caseSensitive: false),
      '',
    )
    .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
    .trim();

class RoleplayTurnResponse {
  const RoleplayTurnResponse({
    required this.sessionId,
    required this.roleId,
    required this.voiceId,
    required this.replyText,
    required this.audioCues,
    this.messageId,
    this.sessionLang,
  });

  final int? messageId;

  /// Null until the learner has chosen the language for this session.
  final String? sessionLang;
  final String? sessionId;
  final String roleId;
  final String voiceId;
  final String replyText;
  final List<AudioCue> audioCues;

  factory RoleplayTurnResponse.fromJson(
    Map<String, dynamic> json, {
    String fallbackVoiceId = '',
    String fallbackLang = 'en-IN',
  }) {
    final sessionId = json['session_id']?.toString();
    return RoleplayTurnResponse(
      messageId: _intOrNull(json['message_id']),
      sessionLang: json['session_lang']?.toString(),
      sessionId: sessionId == null || sessionId.isEmpty ? null : sessionId,
      roleId: (json['role_id'] ?? '').toString(),
      voiceId: (json['voice_id'] ?? fallbackVoiceId).toString(),
      replyText: (json['reply_text'] ?? '').toString().trim(),
      audioCues: AudioCue.listFrom(
        json['audio_cues'],
        fallbackVoiceId: fallbackVoiceId,
        fallbackLang: fallbackLang,
      ),
    );
  }
}
