import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// One size for every icon on the Practice and Roleplay screens.
const double kSessionIconSize = 24;

enum PlayState { play, loading, pause }

/// Play or pause in a circle; a cyan ring turns while loading.
class PlayButton extends StatefulWidget {
  const PlayButton({
    super.key,
    required this.state,
    this.onPressed,
    this.processing = false,
  });

  /// Turns the ring while the reply is prepared, whatever the button shows.
  final bool processing;

  final PlayState state;
  final VoidCallback? onPressed;

  @override
  State<PlayButton> createState() => _PlayButtonState();
}

class _PlayButtonState extends State<PlayButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(PlayButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.state != PlayState.loading && !widget.processing) {
      _spin.stop();
    } else if (!_spin.isAnimating) {
      _spin.repeat();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final loading = widget.state == PlayState.loading;
    final pause = widget.state == PlayState.pause;
    final enabled = widget.onPressed != null && !loading;
    return IconButton(
      tooltip: loading ? 'Loading reply' : (pause ? 'Pause' : 'Play'),
      onPressed: enabled ? widget.onPressed : null,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      icon: SizedBox.square(
        dimension: 40,
        child: AnimatedBuilder(
          animation: _spin,
          builder: (context, child) => CustomPaint(
            painter: _RingPainter(
              track: pause ? AppColors.orbCyan : p.borderStrong,
              turn: loading || widget.processing ? _spin.value : null,
            ),
            child: child,
          ),
          child: Icon(
            pause ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: kSessionIconSize,
            color: pause
                ? AppColors.orbCyan
                : (enabled ? p.textSecondary : p.textMuted),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.track, this.turn});

  final Color track;
  final double? turn;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1.5);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = track;
    canvas.drawOval(rect, ring);
    final t = turn;
    if (t == null) return;
    ring
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [
          AppColors.orbCyan.withValues(alpha: 0),
          AppColors.orbCyan,
          AppColors.orbCyan,
          AppColors.orbCyan.withValues(alpha: 0),
        ],
        transform: GradientRotation(t * 2 * math.pi),
      ).createShader(rect);
    canvas.drawArc(rect, 0, 2 * math.pi, false, ring);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.turn != turn || old.track != track;
}

class VoicePill extends StatelessWidget {
  const VoicePill({super.key, required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.isDark ? AppColors.pillDark : p.surfaceElevated,
      shape: StadiumBorder(side: BorderSide(color: p.borderStrong)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 9, 10, 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.textPrimary, fontSize: 14),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, size: 18, color: p.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sits directly on the page: no divider above and no strip behind.
class SessionControlBar extends StatelessWidget {
  const SessionControlBar({
    super.key,
    required this.muted,
    required this.voiceName,
    required this.onMic,
    required this.onChat,
    required this.onVoice,
    this.onEnd,
    this.ending = false,
    this.playState = PlayState.play,
    this.onPlay,
    this.processing = false,
  });

  final bool processing;
  final PlayState playState;

  /// Null while there is nothing to play.
  final VoidCallback? onPlay;

  final bool muted;
  final bool ending;
  final String voiceName;

  /// When set, the red end-call button is shown left of the mic.
  final VoidCallback? onEnd;
  final VoidCallback onMic;
  final VoidCallback onChat;
  final VoidCallback onVoice;

  @override
  Widget build(BuildContext context) {
    final color = context.palette.textSecondary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Row(
        children: [
          if (ending)
            const SizedBox.square(
              dimension: 48,
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (onEnd != null)
            IconButton(
              tooltip: 'End session',
              onPressed: onEnd,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.dangerIcon.withValues(alpha: 0.14),
                side: const BorderSide(color: AppColors.dangerBorder),
              ),
              icon: const Icon(
                Icons.call_end_outlined,
                size: kSessionIconSize,
                color: AppColors.dangerIcon,
              ),
            ),
          IconButton(
            tooltip: muted ? 'Unmute' : 'Mic',
            onPressed: ending ? null : onMic,
            icon: Icon(
              muted ? Icons.mic_off_outlined : Icons.mic_none_rounded,
              size: kSessionIconSize,
              color: color,
            ),
          ),
          IconButton(
            tooltip: 'Transcript',
            onPressed: onChat,
            icon: Icon(
              Icons.chat_outlined,
              size: kSessionIconSize,
              color: color,
            ),
          ),
          PlayButton(
            state: playState,
            onPressed: onPlay,
            processing: processing,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: VoicePill(name: voiceName, onTap: onVoice),
            ),
          ),
        ],
      ),
    );
  }
}
