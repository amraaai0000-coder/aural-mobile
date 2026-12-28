import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/turn_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../viewmodels/settings_viewmodel.dart';

/// One plain "You:" or "Aural:" line, never a bubble.
class TurnText extends StatelessWidget {
  const TurnText({
    super.key,
    required this.message,
    this.dimmed = false,
    this.textAlign = TextAlign.start,
    this.onPlay,
    this.playing = false,
    this.spoken,
  });

  /// Characters heard so far; later words are not shown. Null shows all.
  final int? spoken;

  /// Shows a play button beside an AI message.
  final VoidCallback? onPlay;
  final bool playing;

  final ChatMessage message;
  final bool dimmed;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final blue = p.isDark ? AppColors.auralBlue : const Color(0xFF2B6CA3);
    final labelColor = message.fromUser ? p.textMuted : blue;
    final bodyColor = dimmed
        ? (message.fromUser ? p.textSecondary : blue)
        : p.textPrimary;
    final font = context.select<SettingsViewModel, String?>(
      (settings) => settings.chatFontFamily,
    );
    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: message.fromUser ? 'You: ' : 'Aural: ',
            style: TextStyle(color: labelColor),
          ),
          if (spoken == null)
            TextSpan(text: message.text, style: TextStyle(color: bodyColor))
          else
            for (final word in RegExp(r'\s+|\S+').allMatches(message.text))
              if (word.start < spoken!)
                TextSpan(text: word[0], style: TextStyle(color: bodyColor)),
          if (spoken == null && message.extra.isNotEmpty)
            TextSpan(
              text: '\n\n${message.extra}',
              style: TextStyle(color: p.textSecondary),
            ),
        ],
      ),
      textAlign: textAlign,
      style: TextStyle(fontSize: 16, height: 1.45, fontFamily: font),
    );
    if (onPlay == null) return text;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          tooltip: playing ? 'Pause' : 'Play',
          onPressed: onPlay,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 40, height: 32),
          style: IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: Icon(
            playing ? Icons.pause_circle_outline : Icons.play_circle_outline,
            size: 24,
            color: blue,
          ),
        ),
        Flexible(child: text),
      ],
    );
  }
}

/// "Aural:" followed by three animated dots.
class PendingReply extends StatefulWidget {
  const PendingReply({super.key});

  @override
  State<PendingReply> createState() => _PendingReplyState();
}

class _PendingReplyState extends State<PendingReply>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Aural: ',
          style: TextStyle(
            color: AppColors.auralBlue,
            fontSize: 16,
            fontFamily: context.select<SettingsViewModel, String?>(
              (settings) => settings.chatFontFamily,
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Row(
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.textPrimary.withValues(
                      alpha: 0.25 +
                          0.75 *
                              (1 -
                                  ((_controller.value * 3 - i) % 3)
                                      .clamp(0.0, 1.0)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
