import 'session_model.dart';

class LanguageProgress {
  const LanguageProgress({
    required this.code,
    required this.turns,
    this.accuracy,
  });

  final String code;
  final int turns;

  /// 0..1, only when the backend sends enough data to compute it.
  final double? accuracy;
}

class ProgressData {
  const ProgressData({
    this.totalTurns = 0,
    this.totalSessions = 0,
    this.streakDays = 0,
    this.languages = const [],
  });

  final int totalTurns;
  final int totalSessions;
  final int streakDays;
  final List<LanguageProgress> languages;

  static int _int(Object? v) =>
      v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

  factory ProgressData.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> map(Object? v) =>
        v is Map<String, dynamic> ? v : const {};
    // practice_turns: turns per target language (practice and roleplay).
    // per_language: number of sessions per target language.
    final turns = map(json['practice_turns']);
    final codes = <String>{...turns.keys, ...map(json['per_language']).keys};
    final languages = [
      for (final code in codes)
        LanguageProgress(code: code, turns: _int(turns[code])),
    ]..sort((a, b) => b.turns.compareTo(a.turns));

    return ProgressData(
      totalTurns: _int(json['total_turns']),
      totalSessions: _int(json['total_sessions']),
      streakDays: _int(json['streak_days']),
      languages: languages,
    );
  }
}

/// Activity for the current Monday..Sunday week, from session timestamps.
List<int> weeklyActivity(List<SessionSummary> sessions, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final monday = DateTime.utc(today.year, today.month, today.day)
      .subtract(Duration(days: today.weekday - 1));
  final days = List<int>.filled(7, 0);
  for (final session in sessions) {
    final t = session.updatedAt;
    if (t == null) continue;
    final index = DateTime.utc(t.year, t.month, t.day).difference(monday).inDays;
    if (index >= 0 && index < 7) days[index] += session.turnCount ?? 1;
  }
  return days;
}
