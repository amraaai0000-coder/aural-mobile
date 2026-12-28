import 'package:flutter/material.dart';

import '../models/turn_models.dart';
import '../theme/app_theme.dart';
import 'aural_orb.dart';
import 'conversation_text.dart';
import 'session_control_bar.dart';

/// Scrollable transcript with a soft fade at the top edge.
class TranscriptList extends StatelessWidget {
  const TranscriptList({
    super.key,
    required this.messages,
    this.pending = false,
    this.onPlay,
    this.playingId,
    this.spokenOf,
  });

  /// Characters of a message to show while it plays; null shows all.
  final int? Function(ChatMessage)? spokenOf;

  final List<ChatMessage> messages;
  final bool pending;
  final ValueChanged<ChatMessage>? onPlay;
  final int? playingId;

  @override
  Widget build(BuildContext context) {
    // Index where the latest exchange starts; older turns are dimmed.
    final latest = messages.lastIndexWhere((m) => m.fromUser);
    final count = messages.length + (pending ? 1 : 0);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black],
        stops: [0.0, 0.14],
      ).createShader(bounds),
      child: ListView.builder(
        reverse: true,
        padding: const EdgeInsets.fromLTRB(28, 48, 28, 16),
        itemCount: count,
        itemBuilder: (context, reversed) {
          final i = count - 1 - reversed;
          if (i == messages.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(child: PendingReply()),
            );
          }
          final message = messages[i];
          return Column(
            children: [
              if (message.fromUser && i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Divider(height: 1, color: context.palette.border),
                )
              else
                const SizedBox(height: 14),
              TurnText(
                message: message,
                spoken: spokenOf?.call(message),
                dimmed: i < latest,
                textAlign: TextAlign.center,
                playing: message.id != null && message.id == playingId,
                onPlay: onPlay == null || message.fromUser || message.id == null
                    ? null
                    : () => onPlay!(message),
              ),
            ],
          );
        },
      ),
    );
  }
}

class TranscriptOverlay extends StatelessWidget {
  const TranscriptOverlay({
    super.key,
    required this.messages,
    required this.pending,
    required this.muted,
    required this.voiceName,
    required this.onMic,
    required this.onClose,
    required this.onVoice,
    this.onPlay,
    this.playingId,
    this.spokenOf,
  });

  final int? Function(ChatMessage)? spokenOf;
  final ValueChanged<ChatMessage>? onPlay;
  final int? playingId;
  final List<ChatMessage> messages;
  final bool pending;
  final bool muted;
  final String voiceName;
  final VoidCallback onMic;
  final VoidCallback onClose;
  final VoidCallback onVoice;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ColoredBox(
      color: p.background,
      child: Column(
        children: [
          Expanded(
            child: TranscriptList(
              messages: messages,
              pending: pending,
              onPlay: onPlay,
              playingId: playingId,
              spokenOf: spokenOf,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            // A plain row, so the orb can never cover the voice pill.
            child: Row(
              children: [
                IconButton(
                  tooltip: muted ? 'Unmute' : 'Mic',
                  onPressed: onMic,
                  icon: Icon(
                    muted ? Icons.mic_off_outlined : Icons.mic_none_rounded,
                    size: kSessionIconSize,
                    color: p.textSecondary,
                  ),
                ),
                IconButton(
                  tooltip: 'Transcript',
                  onPressed: onClose,
                  icon: Icon(
                    Icons.chat_outlined,
                    size: kSessionIconSize,
                    color: p.textSecondary,
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: 'Close transcript',
                      child: GestureDetector(
                        onTap: onClose,
                        child: SizedBox.square(
                          dimension: 60,
                          child: Stack(
                            children: [
                              const Center(child: AuralOrb(size: 56)),
                              Positioned(
                                top: 0,
                                right: 0,
                                child: CircleAvatar(
                                  radius: 9,
                                  backgroundColor: p.surfaceElevated,
                                  child: Icon(
                                    Icons.close,
                                    size: 12,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: VoicePill(name: voiceName, onTap: onVoice),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
