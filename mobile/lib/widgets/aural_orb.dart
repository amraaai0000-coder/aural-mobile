import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/voice_session_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class OrbColors {
  const OrbColors(this.a, this.b);

  final Color a;
  final Color b;
}

/// Distinct pairs for the voice list, picked by index.
const List<OrbColors> kVoiceOrbColors = [
  OrbColors(AppColors.orbCyan, AppColors.orbAmber),
  OrbColors(Color(0xFFF2B44B), Color(0xFF2FBFA8)),
  OrbColors(Color(0xFF9B6BF2), Color(0xFFF2779B)),
  OrbColors(Color(0xFF3FD493), Color(0xFF45C4E8)),
  OrbColors(Color(0xFFF26B6B), Color(0xFFF2C14B)),
  OrbColors(Color(0xFF5B8DF2), Color(0xFF9FE3F2)),
  OrbColors(Color(0xFFE76FD0), Color(0xFF6E8BFF)),
  OrbColors(Color(0xFFB7D957), Color(0xFF2E9E8F)),
];

class _Look {
  const _Look(
    this.a,
    this.b, {
    required this.speed,
    required this.breathe,
    required this.wave,
    required this.glow,
    this.opacity = 1,
    this.levelGain = 0,
    this.rhythm = 0,
  });

  final Color a;
  final Color b;
  final double speed, breathe, wave, glow, opacity, levelGain, rhythm;

  static _Look of(OrbState state) => switch (state) {
        OrbState.idle => const _Look(
            AppColors.orbCyan,
            AppColors.orbAmber,
            speed: 0.35,
            breathe: 0.018,
            wave: 0.22,
            glow: 0.6,
          ),
        OrbState.listening => const _Look(
            AppColors.orbCyan,
            AppColors.orbDeepBlue,
            speed: 0.85,
            breathe: 0.010,
            wave: 0.30,
            glow: 0.75,
            levelGain: 0.12,
          ),
        OrbState.thinking => const _Look(
            AppColors.orbIndigo,
            Color(0xFFD9A06B),
            speed: 1.25,
            breathe: 0.008,
            wave: 0.42,
            glow: 0.55,
          ),
        OrbState.speaking => const _Look(
            AppColors.orbAmber,
            AppColors.orbCyan,
            speed: 1.7,
            breathe: 0.012,
            wave: 0.48,
            glow: 0.85,
            rhythm: 0.028,
          ),
        OrbState.ending => const _Look(
            AppColors.orbCyan,
            AppColors.orbAmber,
            speed: 0.18,
            breathe: 0.004,
            wave: 0.10,
            glow: 0.25,
            opacity: 0.6,
          ),
      };

  static _Look lerp(_Look x, _Look y, double t) {
    double d(double a, double b) => a + (b - a) * t;
    return _Look(
      Color.lerp(x.a, y.a, t)!,
      Color.lerp(x.b, y.b, t)!,
      speed: d(x.speed, y.speed),
      breathe: d(x.breathe, y.breathe),
      wave: d(x.wave, y.wave),
      glow: d(x.glow, y.glow),
      opacity: d(x.opacity, y.opacity),
      levelGain: d(x.levelGain, y.levelGain),
      rhythm: d(x.rhythm, y.rhythm),
    );
  }
}

class _Motion extends ChangeNotifier {
  _Motion(this.look);

  _Look look;
  double phase = 0.8;
  double clock = 0;
  double level = 0;

  void tick(double dt, _Look target, double targetLevel) {
    final k = 1 - math.exp(-dt * 5);
    look = _Look.lerp(look, target, k);
    level += (targetLevel - level) * (1 - math.exp(-dt * 14));
    // Integrating the phase keeps speed changes free of jumps.
    phase += dt * look.speed;
    clock += dt;
    notifyListeners();
  }
}

/// Minimal 3D glass sphere used across the app.
class AuralOrb extends StatefulWidget {
  const AuralOrb({
    super.key,
    this.size = 180,
    this.state = OrbState.idle,
    this.level,
    this.animate = true,
    this.colors,
    this.label,
  });

  final double size;
  final OrbState state;
  final ValueNotifier<double>? level;
  final bool animate;
  final OrbColors? colors;
  final String? label;

  @override
  State<AuralOrb> createState() => _AuralOrbState();
}

class _AuralOrbState extends State<AuralOrb>
    with SingleTickerProviderStateMixin {
  late final _Motion _motion = _Motion(_target());
  Ticker? _ticker;
  Duration _last = Duration.zero;

  _Look _target() {
    final look = _Look.of(widget.state);
    final colors = widget.colors;
    if (colors == null) return look;
    return _Look(
      colors.a,
      colors.b,
      speed: look.speed,
      breathe: look.breathe,
      wave: look.wave,
      glow: look.glow,
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _ticker = createTicker((elapsed) {
        final dt = (elapsed - _last).inMicroseconds / 1e6;
        _last = elapsed;
        _motion.tick(
          dt.clamp(0.0, 0.05),
          _target(),
          widget.level?.value ?? 0,
        );
      })
        ..start();
    }
  }

  @override
  void didUpdateWidget(AuralOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animate) _motion.look = _target();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: _OrbPainter(_motion, context.palette.isDark),
          child: label == null
              ? null
              : Center(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(color: Color(0x99000000), blurRadius: 8)],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter(this.motion, this.isDark) : super(repaint: motion);

  final _Motion motion;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final look = motion.look;
    final t = motion.phase;
    final rhythm = look.rhythm *
        (0.6 * math.sin(motion.clock * 7) +
            0.4 * math.sin(motion.clock * 11.3));
    final scale = 1 +
        look.breathe * math.sin(motion.clock * 1.6) +
        motion.level * look.levelGain +
        rhythm;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.80 * scale;
    final circle = Rect.fromCircle(center: c, radius: r);
    final alpha = look.opacity;

    void glow(Color color, Offset shift) {
      canvas.drawCircle(
        c + shift * r,
        r * 0.96,
        Paint()
          ..color = color.withValues(alpha: 0.30 * look.glow * alpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.20),
      );
    }

    glow(look.a, const Offset(-0.09, -0.09));
    glow(look.b, const Offset(0.11, 0.13));

    canvas.save();
    canvas.clipPath(Path()..addOval(circle));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.35),
          radius: 1.0,
          colors: isDark
              ? [
                  const Color(0xFF213039),
                  const Color(0xFF12171E),
                  Color.lerp(const Color(0xFF12171E), look.a, 0.45)!,
                ]
              : [
                  const Color(0xFF39505E),
                  const Color(0xFF1C2630),
                  Color.lerp(const Color(0xFF1C2630), look.a, 0.55)!,
                ],
          stops: const [0.0, 0.62, 1.0],
        ).createShader(circle),
    );

    // Folded glass ribbons that drift inside the sphere.
    Offset polar(double angle, double radius) =>
        c + Offset(math.cos(angle), math.sin(angle)) * radius;
    for (var i = 0; i < 4; i++) {
      final direction = i.isEven ? 1.0 : -1.0;
      final angle = t * (0.45 + 0.14 * i) * direction + i * 1.65;
      final sway = math.sin(t * 1.3 + i * 2.1) * look.wave;
      final p0 = polar(angle, r * 0.97);
      final p1 = polar(angle + math.pi * 0.92, r * 0.97);
      final c1 = polar(angle + 0.9, r * (0.55 + sway));
      final c2 = polar(angle + 2.2, r * (0.20 + sway));
      final c3 = polar(angle + 2.0, r * (0.85 - sway * 0.5));
      final c4 = polar(angle + 0.8, r * (0.05 + sway));
      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p1.dx, p1.dy)
        ..cubicTo(c3.dx, c3.dy, c4.dx, c4.dy, p0.dx, p0.dy);
      final color = i.isEven ? look.a : look.b;
      canvas.drawPath(
        path,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = LinearGradient(
            colors: [
              color.withValues(alpha: 0.34 * alpha),
              color.withValues(alpha: 0.03),
            ],
          ).createShader(Rect.fromPoints(p0, p1).inflate(r * 0.2)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.6, r * 0.012)
          ..blendMode = BlendMode.plus
          ..color = color.withValues(alpha: 0.38 * alpha),
      );
    }

    final rimShader = SweepGradient(
      colors: [look.b, look.b, look.a, look.a, look.b],
      stops: const [0.0, 0.25, 0.55, 0.78, 1.0],
    ).createShader(circle);
    canvas.drawCircle(
      c,
      r * 0.94,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.14
        ..shader = rimShader
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.09),
    );

    // Specular highlights.
    canvas.save();
    canvas.translate(c.dx - r * 0.38, c.dy - r * 0.52);
    canvas.rotate(-0.65);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 0.46, height: r * 0.20),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.50 * alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.06),
    );
    canvas.restore();
    canvas.restore();

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, r * 0.015)
        ..shader = SweepGradient(
          colors: [
            look.b.withValues(alpha: 0.85 * alpha),
            Colors.white.withValues(alpha: 0.25 * alpha),
            look.a.withValues(alpha: 0.85 * alpha),
            Colors.white.withValues(alpha: 0.65 * alpha),
            look.b.withValues(alpha: 0.85 * alpha),
          ],
        ).createShader(circle),
    );
  }

  @override
  bool shouldRepaint(_OrbPainter oldDelegate) => true;
}
