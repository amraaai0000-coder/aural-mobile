import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../models/voice_session_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../viewmodels/voice_session_viewmodel.dart';
import 'aural_orb.dart';
import 'conversation_text.dart';
import 'session_control_bar.dart';
import 'transcript_overlay.dart';

/// Orb, live text and controls, shared by Practice and Roleplay.
class VoiceSessionBody extends StatefulWidget {
  const VoiceSessionBody({
    super.key,
    required this.viewModel,
    required this.onPickVoice,
    this.showStartLabel = false,
    this.showEndButton = false,
  });

  final VoiceSessionViewModel viewModel;
  final VoidCallback onPickVoice;
  final bool showStartLabel;
  final bool showEndButton;

  @override
  State<VoiceSessionBody> createState() => _VoiceSessionBodyState();
}

class _VoiceSessionBodyState extends State<VoiceSessionBody> {
  bool _transcript = false;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final catalog = context.read<AppServices>().catalog;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final voice = catalog.voiceName(vm.voiceId);
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _transcript
              ? TranscriptOverlay(
                  key: const ValueKey('transcript'),
                  messages: vm.messages,
                  pending: vm.thinking,
                  muted: vm.muted,
                  voiceName: voice,
                  onMic: vm.toggleMic,
                  onClose: () => setState(() => _transcript = false),
                  onVoice: widget.onPickVoice,
                  onPlay: vm.playReply,
                  playingId: vm.playingId,
                )
              : _main(context, vm, voice),
        );
      },
    );
  }

  Widget _main(
    BuildContext context,
    VoiceSessionViewModel vm,
    String voice,
  ) {
    final p = context.palette;
    final ending = vm.orbState == OrbState.ending;
    final lastUser = vm.messages.lastIndexWhere((m) => m.fromUser);
    final recent =
        lastUser < 0 ? vm.messages : vm.messages.sublist(lastUser);
    final hasText = !ending && (recent.isNotEmpty || vm.thinking);
    final notice = vm.micDenied
        ? 'Microphone access is off. Allow it in your phone’s app settings, '
            'then tap the mic again.'
        : vm.error;

    return Column(
      key: const ValueKey('orb'),
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final size = math.min(
                220.0,
                math.min(box.maxWidth * 0.62, box.maxHeight * 0.45),
              );
              return Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    height: box.maxHeight * (hasText ? 0.52 : 1),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Semantics(
                          button: true,
                          label: vm.active ? 'Voice orb' : 'Start session',
                          child: GestureDetector(
                            onTap: vm.tapOrb,
                            child: AuralOrb(
                              size: size,
                              state: vm.orbState,
                              level: vm.level,
                              label: widget.showStartLabel &&
                                      !vm.active &&
                                      vm.orbState == OrbState.idle
                                  ? 'Tap to start'
                                  : null,
                            ),
                          ),
                        ),
                        if (ending)
                          Padding(
                            padding: const EdgeInsets.only(top: 20),
                            child: Text(
                              'Ending session...',
                              style: TextStyle(color: p.textSecondary),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: hasText
                        ? SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 8,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final m in recent)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: TurnText(message: m),
                                  ),
                                if (vm.thinking)
                                  const Align(
                                    alignment: Alignment.centerLeft,
                                    child: PendingReply(),
                                  ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              );
            },
          ),
        ),
        if (notice != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
            child: Text(
              notice,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ),
        SessionControlBar(
          muted: vm.muted,
          ending: ending,
          voiceName: voice,
          onEnd: widget.showEndButton && vm.active ? vm.end : null,
          onMic: vm.toggleMic,
          onChat: () => setState(() => _transcript = true),
          onVoice: widget.onPickVoice,
          playState: switch (vm.orbState) {
            OrbState.thinking => PlayState.loading,
            OrbState.speaking => PlayState.pause,
            _ when vm.thinking => PlayState.loading,
            _ => PlayState.play,
          },
          onPlay: !ending && (vm.orbState == OrbState.speaking || vm.canReplay)
              ? vm.togglePlay
              : null,
        ),
      ],
    );
  }
}
