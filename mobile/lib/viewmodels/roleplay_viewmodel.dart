import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../models/role_model.dart';
import '../models/turn_models.dart';
import '../repositories/catalog_repository.dart';
import '../services/roleplay_service.dart';
import 'voice_session_viewmodel.dart';

class RoleListViewModel extends ChangeNotifier {
  RoleListViewModel(this._catalog);

  final CatalogRepository _catalog;
  List<RoleModel> roles = AppConstants.fallbackRoles;
  String? selectedId;
  bool _disposed = false;

  Future<void> load() async {
    final result = await Future.wait([_catalog.roles(), _catalog.voices()]);
    if (_disposed) return;
    roles = result.first as List<RoleModel>;
    notifyListeners();
  }

  void select(String id) {
    selectedId = id;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class RoleplayViewModel extends VoiceSessionViewModel {
  RoleplayViewModel({
    required this.role,
    required RoleplayService service,
    required super.capture,
    required super.stt,
    required super.tts,
    required super.nativeLang,
    required super.targetLang,
    super.endingDuration,
  })  : _service = service,
        super(voiceId: role.defaultVoiceId);

  final RoleModel role;
  final RoleplayService _service;

  @override
  String get ttsPath => RoleplayService.ttsPath;

  @override
  Future<TurnResult> sendTurn(String userText) async {
    final response = await _service.turn(
      RoleplayTurnRequest(
        roleId: role.id,
        userText: userText,
        nativeLang: nativeLang,
        targetLang: targetLang,
        voiceId: voiceId,
        sessionId: sessionId,
      ),
    );
    return TurnResult(
      sessionId: response.sessionId,
      replyText: stripSoundTags(response.replyText),
      audioCues: response.audioCues,
    );
  }
}
