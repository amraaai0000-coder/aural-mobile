import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/progress_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../viewmodels/progress_viewmodel.dart';
import '../../viewmodels/settings_viewmodel.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/glass_card.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final vm = context.watch<ProgressViewModel>();
    final settings = context.watch<SettingsViewModel>();
    final data = vm.data;
    TextStyle heading() => TextStyle(
          color: p.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        );

    return Column(
      children: [
        const AppTopBar(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: vm.load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (vm.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      '${vm.error} Pull down to try again.',
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                GlassCard(
                  accent: true,
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const Text('🔥', style: TextStyle(fontSize: 52)),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                text: '${data.streakDays} Day ',
                                children: const [
                                  TextSpan(
                                    text: 'Streak',
                                    style: TextStyle(
                                      color: AppColors.streakOrange,
                                    ),
                                  ),
                                ],
                              ),
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Keep speaking daily',
                              style: TextStyle(color: p.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _Kpi(
                        icon: Icons.headset_mic_outlined,
                        value: data.totalSessions,
                        label: 'Sessions',
                        color: AppColors.cyan,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Kpi(
                        icon: Icons.forum_outlined,
                        value: data.totalTurns,
                        label: 'Turns',
                        color: AppColors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GlassCard(
                  accent: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('This Week', style: heading()),
                      const SizedBox(height: 14),
                      _WeekChart(vm.week),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Languages', style: heading()),
                const SizedBox(height: 10),
                if (data.languages.isEmpty)
                  Text(
                    'Finish a session to see your languages here.',
                    style: TextStyle(color: p.textMuted),
                  ),
                for (final language in data.languages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _LanguageCard(
                      name: settings.languageNameFor(language.code),
                      language: language,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: context.palette.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart(this.values);

  final List<int> values;

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final most = values.fold<int>(1, math.max);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        for (var i = 0; i < 7; i++)
          Semantics(
            label: '${_days[i]}: ${values[i]}',
            child: Column(
              children: [
                Container(
                  width: 11,
                  height: 90,
                  alignment: Alignment.bottomCenter,
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: FractionallySizedBox(
                    heightFactor: values[i] / most,
                    widthFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [AppColors.cyan, AppColors.orange],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _days[i],
                  style: TextStyle(color: p.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.name,
    required this.language,
  });

  final String name;
  final LanguageProgress language;

  /// (level, its first point, its place on the bar from 0 to 1).
  static const _levels = [
    ('Beginner', 0, 0.0),
    ('Intermediate', 2000, 0.38),
    ('Advanced', 5000, 0.62),
    ('Fluent', 10000, 1.0),
  ];

  /// The bar is not linear: it runs evenly from one tick to the next.
  static double _fill(double points) {
    for (var i = 1; i < _levels.length; i++) {
      final (_, from, start) = _levels[i - 1];
      final (_, to, end) = _levels[i];
      if (points < to) {
        return start + (end - start) * math.max(0, points - from) / (to - from);
      }
    }
    return 1;
  }

  /// "50", "0.5" or "12.25", without trailing zeros.
  static String _number(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');

  static String _status(double points) {
    final now = _number(points);
    for (final (name, from, _) in _levels) {
      if (points < from) {
        return '($now) — Current points: $now, '
            'reach $from points to become $name';
      }
    }
    return '($now) — Current points: $now';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final level = language.level;
    final detail = [
      if (level != null && level.isNotEmpty)
        '${level[0].toUpperCase()}${level.substring(1)}',
      '${language.turns} turns',
    ].join(' · ');
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name, style: TextStyle(color: p.textPrimary)),
              ),
              Text(
                detail,
                style: const TextStyle(color: AppColors.orange, fontSize: 13),
              ),
              if (language.trend != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(
                    language.trend == 'up'
                        ? Icons.arrow_upward
                        : Icons.arrow_downward,
                    size: 14,
                    color: language.trend == 'up'
                        ? AppColors.cyan
                        : AppColors.error,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            height: 5,
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(3),
            ),
            child: Stack(
              children: [
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: _fill(language.points),
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppColors.accentGradient,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(width: 14, height: 5, child: _PulsingSpark()),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _status(language.points),
            style: TextStyle(color: p.textSecondary, fontSize: 11),
          ),
          const SizedBox(height: 8),
          const _LevelTicks(_levels),
        ],
      ),
    );
  }
}

/// Upright marks along the foot of the box, in line with the bar above.
class _LevelTicks extends StatelessWidget {
  const _LevelTicks(this.levels);

  final List<(String, int, double)> levels;

  static const _labelWidth = 64.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ink = p.isDark ? Colors.white : p.textPrimary;
    return LayoutBuilder(
      builder: (context, box) => SizedBox(
        height: 36,
        child: Stack(
          children: [
            for (final (name, points, at) in levels) ...[
              Positioned(
                left: at * (box.maxWidth - 1.5),
                child: Container(width: 1.5, height: 8, color: ink),
              ),
              Positioned(
                top: 10,
                left: _labelLeft(at, box.maxWidth),
                width: _labelWidth,
                height: 26,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment(at * 2 - 1, -1),
                  child: Text(
                    points == 0 ? name : '$name\n(${_grouped(points)}+)',
                    textAlign: at == 0
                        ? TextAlign.left
                        : (at == 1 ? TextAlign.right : TextAlign.center),
                    style: TextStyle(color: ink, fontSize: 9, height: 1.3),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Centred under its mark, but never past either end of the box.
  static double _labelLeft(double at, double width) {
    final double last = math.max(0.0, width - _labelWidth);
    return (at * width - _labelWidth / 2).clamp(0.0, last).toDouble();
  }

  static String _grouped(int points) =>
      points < 10000 ? '$points' : '${points ~/ 1000},000';
}

/// The small loading animation at the start of the bar.
class _PulsingSpark extends StatefulWidget {
  const _PulsingSpark();

  @override
  State<_PulsingSpark> createState() => _PulsingSparkState();
}

class _PulsingSparkState extends State<_PulsingSpark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    lowerBound: 0.55,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _pulse,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.orange,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}
