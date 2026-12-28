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
    final most = data.languages.fold<int>(0, (m, l) => math.max(m, l.turns));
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
                      most: most,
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
    required this.most,
  });

  final String name;
  final LanguageProgress language;
  final int most;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final mastery = language.mastery;
    final level = language.level;
    // Without a score, turns are shown relatively and never as a full bar.
    final fill = mastery != null
        ? (mastery / 100).clamp(0.0, 1.0)
        : (most == 0 ? 0.0 : 0.85 * language.turns / most);
    final detail = [
      if (level != null && level.isNotEmpty)
        '${level[0].toUpperCase()}${level.substring(1)}',
      mastery != null ? '$mastery%' : '${language.turns} turns',
    ].join(' · ');
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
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
            height: 5,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(3),
            ),
            child: FractionallySizedBox(
              widthFactor: fill,
              heightFactor: 1,
              child: const _PulsingBar(),
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingBar extends StatefulWidget {
  const _PulsingBar();

  @override
  State<_PulsingBar> createState() => _PulsingBarState();
}

class _PulsingBarState extends State<_PulsingBar>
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
          gradient: AppColors.accentGradient,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}
