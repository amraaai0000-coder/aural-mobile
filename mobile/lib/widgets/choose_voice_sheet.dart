import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/app_state.dart';
import '../models/turn_models.dart';
import '../models/voice_model.dart';
import '../services/tts_player.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../viewmodels/voice_session_viewmodel.dart';
import 'aural_orb.dart';

/// Opens the sheet for [session] and applies the choice on "Done".
/// [voiceIds] limits the list to a role; null shows the whole catalog.
Future<void> pickVoice(
  BuildContext context, {
  required VoiceSessionViewModel session,
  required String defaultVoiceId,
  List<String>? voiceIds,
}) async {
  final services = context.read<AppServices>();
  await session.holdCapture();
  final catalog = await services.catalog.voices();
  if (!context.mounted) return session.releaseCapture();

  final byId = {for (final v in catalog) v.id: v};
  final ids = voiceIds ??
      [
        if (byId.containsKey(defaultVoiceId)) defaultVoiceId,
        ...byId.keys.where((id) => id != defaultVoiceId),
      ];
  final voices = [
    for (final id in ids)
      byId[id] ??
          VoiceModel(
            id: id,
            name: voiceDisplayNameFromId(id),
            gender: '',
            language: '',
            style: '',
          ),
  ];

  final chosen = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor:
        context.palette.isDark ? AppColors.sheetDark : Colors.white,
    builder: (_) => ChooseVoiceSheet(
      voices: voices,
      selectedId: session.voiceId,
      defaultId: defaultVoiceId,
      ttsPath: session.ttsPath,
      previewLang: session.targetLang,
      createPlayer: services.createTtsPlayer,
    ),
  );
  if (chosen != null) session.setVoice(chosen);
  await session.releaseCapture();
}

class ChooseVoiceSheet extends StatefulWidget {
  const ChooseVoiceSheet({
    super.key,
    required this.voices,
    required this.selectedId,
    required this.defaultId,
    required this.ttsPath,
    required this.previewLang,
    required this.createPlayer,
  });

  final List<VoiceModel> voices;
  final String selectedId;
  final String defaultId;
  final String ttsPath;
  final String previewLang;
  final TtsPlayer Function() createPlayer;

  @override
  State<ChooseVoiceSheet> createState() => _ChooseVoiceSheetState();
}

class _ChooseVoiceSheetState extends State<ChooseVoiceSheet> {
  late final TtsPlayer _player = widget.createPlayer();
  late String _selected = widget.selectedId;
  String? _playing;
  String? _error;

  Future<void> _preview(String voiceId) async {
    final stop = _playing == voiceId;
    setState(() {
      _playing = stop ? null : voiceId;
      _error = null;
    });
    if (stop) return _player.stop();
    final hindi = widget.previewLang == 'hi-IN';
    try {
      await _player.play(
        AudioCue(
          text: hindi
              ? 'नमस्ते! आपसे बात करके अच्छा लगेगा।'
              : 'Hello! It is nice to talk with you.',
          lang: hindi ? 'hi-IN' : 'en-IN',
          voiceId: voiceId,
        ),
        endpoint: widget.ttsPath,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not play this voice.');
    }
    if (mounted && _playing == voiceId) setState(() => _playing = null);
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final names = <String, int>{};
    for (final v in widget.voices) {
      names[v.displayName] = (names[v.displayName] ?? 0) + 1;
    }
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Choose Voice',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.voices.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _row(
                    widget.voices[i],
                    kVoiceOrbColors[i % kVoiceOrbColors.length],
                    // Style tells apart voices that share a name.
                    names[widget.voices[i].displayName]! > 1,
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style:
                        const TextStyle(color: AppColors.error, fontSize: 13),
                  ),
                ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(_selected),
                style: FilledButton.styleFrom(
                  backgroundColor: p.actionBackground,
                  foregroundColor: p.actionForeground,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(VoiceModel voice, OrbColors colors, bool showStyle) {
    final p = context.palette;
    final selected = voice.id == _selected;
    return Material(
      color: selected ? p.surfaceElevated : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? AppColors.cyan : p.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _selected = voice.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
          child: Row(
            children: [
              AuralOrb(size: 34, animate: false, colors: colors),
              const SizedBox(width: 12),
              Text(voice.displayName, style: TextStyle(color: p.textPrimary)),
              if (showStyle) ...[
                const SizedBox(width: 6),
                Text(
                  voice.style.replaceAll('_', ' '),
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
              ],
              if (voice.id == widget.defaultId)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.borderStrong),
                  ),
                  child: Text(
                    'Default',
                    style: TextStyle(color: p.textSecondary, fontSize: 11),
                  ),
                ),
              const Spacer(),
              IconButton(
                tooltip: 'Preview ${voice.displayName}',
                onPressed: () => _preview(voice.id),
                icon: Icon(
                  _playing == voice.id
                      ? Icons.stop_circle_outlined
                      : Icons.play_circle_outline,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
