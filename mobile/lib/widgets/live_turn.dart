import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../models/turn_models.dart';
import '../models/voice_session_state.dart';
import '../services/tts_player.dart';
import '../viewmodels/voice_session_viewmodel.dart';
import 'conversation_text.dart';

/// Characters of [message] to show while its audio plays, or null to show all.
/// There are no word timestamps, so this follows the audio position.
int? revealedChars(
  VoiceSessionViewModel vm,
  ChatMessage message,
  SpeechProgress? heard,
) {
  if (message.fromUser ||
      vm.orbState != OrbState.speaking ||
      !vm.reportsProgress) {
    return null;
  }
  final speaking = vm.playingId != null
      ? message.id == vm.playingId
      : identical(message, vm.messages.lastWhere((m) => !m.fromUser));
  if (!speaking) return null;
  if (heard == null) return 0;
  final shown = spokenTextLength(message.text);
  final total = math.max(vm.spokenLength, shown);
  return revealIndex(message.text, (heard.fraction(total) * shown).ceil());
}

/// The one line under the orb: the learner's words until Aural is heard, then
/// Aural's reply, word by word as it is spoken.
class LiveTurn extends StatefulWidget {
  const LiveTurn({
    super.key,
    required this.viewModel,
    required this.processing,
    this.heard,
  });

  final VoiceSessionViewModel viewModel;

  /// Speech has ended and Aural's first word has not been heard yet.
  final bool processing;
  final SpeechProgress? heard;

  @override
  State<LiveTurn> createState() => _LiveTurnState();
}

class _LiveTurnState extends State<LiveTurn> {
  /// Scrolls so that the newest spoken words stay in view.
  void _follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 150),
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  });

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final last = vm.messages.isEmpty ? null : vm.messages.last;
    final live = vm.partial.isNotEmpty;
    // While the reply's audio loads, the learner's line is still shown.
    final loadingAfterUser =
        widget.processing &&
        !vm.thinking &&
        vm.orbState == OrbState.speaking &&
        vm.messages.length > 1 &&
        vm.messages[vm.messages.length - 2].fromUser;
    final Widget line;
    // After a tap the question stays, so the chosen button is seen with it.
    final tapped = vm.selectedOption != null;
    final question = tapped
        ? vm.messages.where((m) => !m.fromUser).lastOrNull
        : null;
    if (question != null) {
      line = KeyedSubtree(
        key: ValueKey('question-${question.id}'),
        child: TurnText(message: question),
      );
    } else if (live || (last != null && last.fromUser) || loadingAfterUser) {
      final message = live
          ? ChatMessage(fromUser: true, text: vm.partial)
          : vm.messages.lastWhere((m) => m.fromUser);
      line = _Dimmable(
        key: const ValueKey('you'),
        dim: widget.processing,
        child: TurnText(message: message),
      );
    } else if (last != null) {
      final spoken = revealedChars(vm, last, widget.heard);
      if (spoken != null) _follow();
      line = KeyedSubtree(
        key: ValueKey('aural-${vm.messages.length}'),
        child: TurnText(message: last, spoken: spoken),
      );
    } else {
      line = const SizedBox.shrink(key: ValueKey('none'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, if (current != null) current],
          ),
          // The old line leaves upwards; the new one rises from below.
          transitionBuilder: (child, animation) {
            final incoming = child.key == line.key;
            return AnimatedBuilder(
              animation: animation,
              child: child,
              builder: (context, child) => Opacity(
                opacity: animation.value,
                child: Transform.translate(
                  offset: Offset(
                    0,
                    (incoming ? 8 : -8) * (1 - animation.value),
                  ),
                  child: child,
                ),
              ),
            );
          },
          child: SizedBox(key: line.key, width: double.infinity, child: line),
        ),
        if (vm.thinking)
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Align(
              alignment: Alignment.centerLeft,
              child: PendingReply(),
            ),
          ),
      ],
    );
  }
}

/// Fades to 0.45 with a soft blur over 200 ms.
class _Dimmable extends StatelessWidget {
  const _Dimmable({super.key, required this.dim, required this.child});

  final bool dim;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: dim ? 1 : 0),
      duration: const Duration(milliseconds: 200),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: 1 - 0.55 * t,
        child: ImageFiltered(
          enabled: t > 0,
          imageFilter: ImageFilter.blur(sigmaX: 0.8 * t, sigmaY: 0.8 * t),
          child: child,
        ),
      ),
    );
  }
}
